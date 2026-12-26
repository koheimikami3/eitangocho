#!/usr/bin/env python3
"""作った音声を全件調べ、聞き直すべきものを挙げる(macOS の afconvert を使う)。

使い方(tool/pronunciation で):
    python3 check.py [--words sample-words.txt]

欠落・読めないファイル・ほぼ無音・声の途中で終わる音声は誤りとし、1 件でもあれば終了コード 1 で終わる。
文字数の割に長すぎる・短すぎる音声は、読みの誤り(略語読みなど)の手がかりとして一覧に出すだけにする。
"""

import argparse
import array
import statistics
import subprocess
import sys
import tempfile
import wave
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from common import VOICES, audio_path, headwords, read_word_list

# 声とみなす振幅(16 bit)
VOICED = 500
MIN_SECONDS = 0.12
# 声の終わりから末尾までの間がこれより短ければ、途中で切れたとみなす
MIN_TAIL_SECONDS = 0.02
# 同じ文字数の語の中央値に対する長さの比
OUTLIER_RATIO = (0.5, 1.9)


def measure(job):
    voice, word = job
    path = audio_path(voice, word)
    if not path.exists():
        return job, None, "欠落"
    with tempfile.TemporaryDirectory() as directory:
        decoded = Path(directory) / "a.wav"
        command = ["afconvert", "-f", "WAVE", "-d", "LEI16", str(path), str(decoded)]
        if subprocess.run(command, capture_output=True).returncode != 0:
            return job, None, "読めない"
        with wave.open(str(decoded)) as file:
            rate = file.getframerate() * file.getnchannels()
            samples = array.array("h", file.readframes(file.getnframes()))
    first = next((i for i, value in enumerate(samples) if abs(value) > VOICED), None)
    if first is None:
        return job, None, "無音"
    last = next(i for i in range(len(samples) - 1, -1, -1) if abs(samples[i]) > VOICED)
    seconds = (last - first) / rate
    if seconds < MIN_SECONDS:
        return job, seconds, "短すぎる"
    if (len(samples) - last) / rate < MIN_TAIL_SECONDS:
        return job, seconds, "途中で終わる"
    return job, seconds, None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--words")
    arguments = parser.parse_args()
    words = read_word_list(arguments.words) if arguments.words else headwords()
    jobs = [(voice, word) for voice in VOICES for word in words]
    with ThreadPoolExecutor(8) as executor:
        results = list(executor.map(measure, jobs))

    errors = [(job, reason) for job, _, reason in results if reason]
    lengths = {}
    for (voice, word), seconds, reason in results:
        if not reason:
            lengths.setdefault((voice, len(word)), []).append(seconds)
    # 比べる語が少ない文字数では中央値が当てにならないので見ない
    medians = {key: statistics.median(values) for key, values in lengths.items() if len(values) >= 20}
    outliers = []
    for (voice, word), seconds, reason in results:
        median = medians.get((voice, len(word)))
        if not reason and median and not OUTLIER_RATIO[0] <= seconds / median <= OUTLIER_RATIO[1]:
            outliers.append((seconds / median, voice, word, seconds))

    print(f"{len(results)} 件: 誤り {len(errors)}、長さの外れ {len(outliers)}")
    for (voice, word), reason in errors[:50]:
        print(f"  誤り {voice} {word}: {reason}")
    for ratio, voice, word, seconds in sorted(outliers):
        print(f"  外れ {voice} {word}: {seconds:.2f} 秒(中央値の {ratio:.1f} 倍)")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()

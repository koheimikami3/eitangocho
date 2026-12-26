#!/usr/bin/env python3
"""同梱の辞書の見出しを Google Cloud Text-to-Speech で読ませ、配信する MP3 を作る。

使い方(tool/pronunciation で。gcloud でログインしておく):
    python3 generate.py --words sample-words.txt   # 一部の語だけ
    python3 generate.py                            # 辞書の全語

- 作成済みの語は飛ばすので、止まっても同じコマンドで続きから進む。作り直す語はファイルを消す
- 無料枠(Neural2 は月 100 万文字)を超えると自動で課金されるので、送った文字数を out/usage.json に月ごとに
  記録し、MONTHLY_LIMIT で止まる。ほかの道具で送った分は数えない
- 読みが割れる語(heteronyms.json)は、辞書の先頭の意味の読みを IPA で指定する。辞書の IPA と違う読みに
  なったら、辞書の側(tool/dictgen/phrase_ipa.py の HEADWORD_IPA)も揃える。ほかの語は綴りのまま読ませる
"""

import argparse
import base64
import json
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from html import escape
from zoneinfo import ZoneInfo

from common import OUT, ROOT, VOICES, audio_path, headwords, read_word_list

PROJECT = "eitangocho-8d6dd"
ENDPOINT = "https://texttospeech.googleapis.com/v1/text:synthesize"
MONTHLY_LIMIT = 950_000
# 1 分あたりの上限に当たらないよう間を空ける
REQUESTS_PER_MINUTE = 800
WORKERS = 12
MAX_ATTEMPTS = 6
MAX_FAILURES = 50
USAGE = OUT / "usage.json"


class LimitReached(Exception):
    pass


class Client:
    def __init__(self):
        self.lock = threading.Lock()
        self.next_at = 0.0
        self.usage = json.loads(USAGE.read_text()) if USAGE.exists() else {}
        self.token = None

    def access_token(self):
        with self.lock:
            if self.token is None:
                command = ["gcloud", "auth", "print-access-token"]
                self.token = subprocess.check_output(command, text=True).strip()
            return self.token

    def discard_token(self, expired):
        """切れたトークンを捨てる。gcloud は残り時間の短いトークンも返すので、時間ではなく 401 で判断する。"""
        with self.lock:
            # ほかのスレッドが取り直した後なら、新しい方を捨てない
            if self.token == expired:
                self.token = None

    def reserve(self, characters):
        """文字数を数えて間を空ける。失敗した送信も数える(少なく数えて課金されるより安全なため)。"""
        with self.lock:
            # 無料枠の月の区切りは米国太平洋時間
            month = datetime.now(ZoneInfo("America/Los_Angeles")).strftime("%Y-%m")
            used = self.usage.get(month, 0) + characters
            if used > MONTHLY_LIMIT:
                raise LimitReached(f"{month} は {self.usage.get(month, 0):,} 文字を送信済み")
            self.usage[month] = used
            USAGE.write_text(json.dumps(self.usage))
            now = time.monotonic()
            start = max(now, self.next_at)
            self.next_at = start + 60 / REQUESTS_PER_MINUTE
        time.sleep(max(0, start - now))

    def synthesize(self, source, voice):
        body = {
            "input": source,
            "voice": {"languageCode": "en-US", "name": VOICES[voice]},
            "audioConfig": {"audioEncoding": "MP3"},
        }
        for attempt in range(MAX_ATTEMPTS):
            self.reserve(len(next(iter(source.values()))))
            token = self.access_token()
            request = urllib.request.Request(
                ENDPOINT,
                json.dumps(body).encode(),
                {
                    "Authorization": f"Bearer {token}",
                    "x-goog-user-project": PROJECT,
                    "Content-Type": "application/json",
                },
            )
            try:
                with urllib.request.urlopen(request, timeout=30) as response:
                    return base64.b64decode(json.load(response)["audioContent"])
            except urllib.error.HTTPError as error:
                if error.code == 401:
                    self.discard_token(token)
                if error.code not in (401, 429, 500, 502, 503, 504) or attempt == MAX_ATTEMPTS - 1:
                    raise RuntimeError(f"HTTP {error.code}: {error.read().decode()[:300]}") from error
            except OSError:
                if attempt == MAX_ATTEMPTS - 1:
                    raise
            time.sleep(2**attempt)


def source_of(headword, heteronyms):
    ipa = heteronyms.get(headword)
    if ipa is None:
        return {"text": headword}
    return {"ssml": f'<speak><phoneme alphabet="ipa" ph="{escape(ipa)}">{escape(headword)}</phoneme></speak>'}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--words", help="1 行 1 語の一覧(無ければ辞書の全語)")
    arguments = parser.parse_args()

    known = headwords()
    words = read_word_list(arguments.words) if arguments.words else known
    heteronyms = json.loads((ROOT / "heteronyms.json").read_text())
    unknown = sorted((set(words) | set(heteronyms)) - set(known))
    if unknown:
        sys.exit(f"辞書に無い語: {unknown}")

    OUT.mkdir(exist_ok=True)
    for voice in VOICES:
        audio_path(voice, "").parent.mkdir(parents=True, exist_ok=True)
    jobs = [(word, voice) for voice in VOICES for word in words if not audio_path(voice, word).exists()]
    print(f"{len(words)} 語 × {len(VOICES)} 声のうち {len(jobs)} 件を作る", flush=True)
    client, failures, done = Client(), [], 0
    stop = threading.Event()

    def run(job):
        word, voice = job
        if stop.is_set():
            return None
        try:
            audio = client.synthesize(source_of(word, heteronyms), voice)
        except LimitReached as error:
            stop.set()
            return str(error)
        except Exception as error:
            return f"{voice} {word}: {error}"
        # 途中で止まっても欠けたファイルを作成済みと数えないよう、書き終えてから名前を付ける
        path = audio_path(voice, word)
        temporary = path.with_suffix(".tmp")
        temporary.write_bytes(audio)
        temporary.rename(path)
        return None

    with ThreadPoolExecutor(WORKERS) as executor:
        for failure in executor.map(run, jobs):
            done += 1
            if failure:
                failures.append(failure)
                if len(failures) <= 5:
                    print(f"失敗: {failure}", flush=True)
                # 続けて失敗しているときは、文字数を無駄に数えないよう止める
                if len(failures) >= MAX_FAILURES:
                    stop.set()
            if done % 1000 == 0:
                print(f"{done}/{len(jobs)} 失敗 {len(failures)}", flush=True)
    print(f"送信文字数: {client.usage}")
    if failures:
        sys.exit("\n".join([f"失敗 {len(failures)} 件", *failures[:20]]))


if __name__ == "__main__":
    main()

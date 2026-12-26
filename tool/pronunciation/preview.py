#!/usr/bin/env python3
"""作った音声を聞くための 1 枚の HTML を out/preview.html に書く(音声は中に埋め込む)。

使い方(tool/pronunciation で):
    python3 preview.py --words sample-words.txt
    python3 preview.py --random 50
"""

import argparse
import base64
import random
from html import escape
from urllib.parse import quote

from common import OUT, VOICES, audio_path, headwords, read_word_list


def main():
    parser = argparse.ArgumentParser()
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--words")
    group.add_argument("--random", type=int)
    arguments = parser.parse_args()
    words = read_word_list(arguments.words) if arguments.words else random.sample(headwords(), arguments.random)

    rows = []
    for word in words:
        # スクリプトの動かない表示画面でも鳴るよう、標準の再生バーを使う
        players = "".join(
            f'<td><audio controls src="data:audio/mpeg;base64,'
            f'{base64.b64encode(audio_path(voice, word).read_bytes()).decode()}"></audio></td>'
            for voice in VOICES
        )
        url = f"https://translate.google.com/?sl=en&tl=ja&op=translate&text={quote(word)}"
        link = f'<td><a href="{url}" target="_blank" rel="noopener">開く</a></td>'
        rows.append(f"<tr><th>{escape(word)}</th>{players}{link}</tr>")
    heads = "".join(f"<th>{escape(voice)}({name})</th>" for voice, name in VOICES.items())
    path = OUT / "preview.html"
    path.write_text(
        '<!DOCTYPE html><html lang="ja"><meta charset="utf-8"><title>発音の確認</title>'
        "<style>body{font:16px -apple-system,sans-serif;margin:24px;color:#222;background:#fff}"
        "td,th{padding:6px 10px;border-bottom:1px solid #ddd;text-align:left}audio{width:220px;height:36px}</style>"
        f"<h1>発音の確認</h1><table><tr><th>語</th>{heads}<th>Google 翻訳</th></tr>{''.join(rows)}</table></html>"
    )
    print(path)


if __name__ == "__main__":
    main()

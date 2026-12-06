#!/usr/bin/env python3
"""単語セット(CEFR レベル別)の語の並びを、アプリに同梱する word-sets.json に書き出す。

アプリの iOS 版は、登録が 0 語の画面からレベルを選んで「よく使う順に次の 20 語」を学習中に足す。
訳・IPA・例文は同梱の事前生成辞書から引くので、ここが書くのは各レベルの見出しの並びだけ。

範囲: CEFR-J 語彙表(A1〜B2)と Octanove Vocabulary Profile(C1〜C2)の見出し(pick_cefrj.py と同じ CSV)。

- 見出しを `/` で分けた表記のうち、同梱辞書にある最初の表記を 1 つだけ使う。CSV は米綴りが先
  (analyze/analyse)なので米綴りになり、同じ語が 2 枚のカードで入らない。記号(`.`・`'`)入りの表記は使わない
- 複数のレベル(品詞違いの行)に出る語は、低い方のレベルに入れる
- 同梱辞書に無い語は除く(訳を引けないため)
- 機能語を除く: 入れるレベルの行の品詞がすべて FUNCTION_POS の語(the・in・it・can・that)。
  学習者がまず知っている語で、残すと A1 の先頭が機能語で埋まる。入れるレベルに動詞などの行もある語
  (like は A1 に前置詞と動詞)は残す。上のレベルにだけ別の品詞がある語(can の名詞は A2)は除く
- 各レベルの中は wordfreq の頻度(zipf_frequency)の高い順。空白・ハイフン入りの見出し(ice cream・part-time)は
  単語の後ろに回す。wordfreq は語に分けて頻度を合わせるので、句の頻度としては高く出て単語と比べられないため。
  同じ値なら CSV の順

使い方(tool/dictgen で。wordfreq は WORDFREQ_VERSION を入れた環境で実行する):
    python3 build_word_sets.py <作業ディレクトリ>

CSV は作業ディレクトリにキャッシュする(pick_cefrj.py と同じ作業ディレクトリを渡せば取り直さない)。
"""

import json
import re
import sys
from importlib.metadata import version
from pathlib import Path

from pick_cefrj import LEVELS, fetch_sources

ROOT = Path(__file__).resolve().parent
RESOURCES = ROOT / "../../native/Packages/EitangochoCore/Sources/EitangochoWordInfo/Resources"
PREBUILT = RESOURCES / "prebuilt-dictionary.json"
OUTPUT = RESOURCES / "word-sets.json"
# アプリの WordSetCatalog.supportedVersion と合わせる
VERSION = 1
# pick_wordfreq.py と同じ版(頻度の値が版で変わるため)
WORDFREQ_VERSION = "3.1.1"
# 入れるレベルの行がこの品詞だけの見出しは、機能語として除く
FUNCTION_POS = {
    "pronoun", "preposition", "determiner", "conjunction", "number", "modal auxiliary",
    "be-verb", "do-verb", "have-verb", "infinitive-to", "interjection",
}


def pick(rows, dictionary):
    """レベルごとの見出しを CSV の順で返す(低いレベル優先・辞書にある表記・機能語の除外)。"""
    level_of, pos_of, order = {}, {}, []
    for level in LEVELS:
        for row in rows:
            if row["CEFR"] != level:
                continue
            spellings = [w.strip().lower() for w in row["headword"].split("/")]
            word = next((w for w in spellings if w in dictionary and not re.search(r"[.']", w)), None)
            if word is None:
                continue
            if word not in level_of:
                level_of[word] = level
                order.append(word)
            # 入れるレベル(最初に出たレベル)の行の品詞だけを見る
            if level_of[word] == level:
                pos_of.setdefault(word, set()).add(row["pos"])
    kept = [w for w in order if not pos_of[w] <= FUNCTION_POS]
    return {level: [w for w in kept if level_of[w] == level] for level in LEVELS}, len(order) - len(kept)


def main():
    args = sys.argv[1:]
    if not args or args[0].startswith("-"):
        print(__doc__)
        sys.exit(64)
    if version("wordfreq") != WORDFREQ_VERSION:
        sys.exit(f"wordfreq {WORDFREQ_VERSION} を入れて実行する(入っているのは {version('wordfreq')})")
    from wordfreq import zipf_frequency

    work = Path(args[0])
    work.mkdir(parents=True, exist_ok=True)
    dictionary = json.loads(PREBUILT.read_text(encoding="utf-8"))["words"]
    levels, removed = pick(fetch_sources(work), dictionary)
    # sorted は安定なので、同じ頻度の語は CSV の順のまま残る
    ordered = {
        level.lower(): sorted(words, key=lambda w: (bool(re.search(r"[ -]", w)), -zipf_frequency(w, "en")))
        for level, words in levels.items()
    }
    OUTPUT.write_text(
        json.dumps({"version": VERSION, "levels": ordered}, ensure_ascii=False, separators=(",", ":")) + "\n",
        encoding="utf-8")
    breakdown = "・".join(f"{level} {len(levels[level]):,}" for level in LEVELS)
    print(f"機能語で除いた {removed}。書き出した {sum(map(len, levels.values())):,} 語({breakdown})")
    for level in LEVELS:
        print(f"  {level}: {', '.join(ordered[level.lower()][:20])}")


if __name__ == "__main__":
    main()

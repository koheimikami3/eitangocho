"""発音の音声の生成・検査で共有する定義。"""

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "out"
# 配信するファイルの置き場(firebase.json の public)
PUBLIC = OUT / "public"
DICTIONARY = (
    ROOT.parent.parent
    / "native/Packages/EitangochoCore/Sources/EitangochoWordInfo/Resources/prebuilt-dictionary.json"
)
# 配信パスの版。作り直した音声を、取得済みの端末にも取り直させたいときに上げる(アプリ側も合わせる)
PATH_VERSION = "v1"
VOICES = {"female": "en-US-Neural2-G", "male": "en-US-Neural2-D"}


def headwords():
    return list(json.loads(DICTIONARY.read_text())["words"])


def audio_path(voice, headword):
    """見出しの音声の置き場。

    名前をハッシュにするのは、空白・é と、大文字小文字だけが違う見出し(polish / Polish。macOS の
    ファイルシステムでは同じ名前になる)を安全に分けるため。アプリの側と同じ決まりにする。
    """
    digest = hashlib.sha256(headword.encode()).hexdigest()
    return PUBLIC / PATH_VERSION / voice / f"{digest}.mp3"


def read_word_list(path):
    lines = (line.strip() for line in Path(path).read_text().splitlines())
    return [line for line in lines if line and not line.startswith("#")]

#!/usr/bin/env python3
"""wordfreq の 40,001〜60,000 位の単語リスト(words/wordfreq-3.txt)を作る。

pick_wordfreq_2.py(20,001〜40,000 位)の続き。除く条件・残す条件は pick_wordfreq_2.py と同じで、
読んで選ぶ語の集合(NOT_COMMON_WORDS_3・TOO_TECHNICAL_3・SLURS_3・KEEP_3・ED_ADJECTIVES_3)だけをこの範囲の候補から作った。
pick_wordfreq_2.py で読んで外した語・残した語の集合も、この範囲に出てくれば同じに扱う。

条件で除いた語は、作業ディレクトリの dropped-<条件>.txt に書く(読んで KEEP_3 を選ぶため)。
EJDict に無い -ed の語の候補は ed-candidates.txt に書く(読んで ED_ADJECTIVES_3 を選ぶため)。

使い方(tool/dictgen で):
    pip install wordfreq==3.1.1  # 順位を初めて取るときだけ要る(仮想環境で)
    python3 pick_wordfreq_3.py <作業ディレクトリ>

kaikki は EJDict に見出しがある語だけ引く(作業ディレクトリの kaikki.jsonl に書き足す。止まっても続きから進む)。
"""

import json
import re
import sys
import time
from pathlib import Path

from pick_wordfreq import (
    ABBREVIATION_TAGS, AVOID_TAGS, BE_HAVE_DO_FORMS, NOT_COMMON_WORDS, PREBUILT, REQUEST_INTERVAL, ROOT, SLURS,
    WORDFREQ_VERSION, all_senses_tagged, ejdict_lowercase_headwords, kaikki_entry, load_jsonl, mostly_forms,
)
from pick_wordfreq_2 import (
    ED_ADJECTIVES, KEEP_2, LY_NOT_ADVERBS, NOT_COMMON_WORDS_2, SLURS_2, TOO_TECHNICAL, ly_base_adjectives,
)

START_RANK = 40000
TOP_COUNT = 60000
TOP_CACHE = f"wordfreq-{WORDFREQ_VERSION}-top-{TOP_COUNT}.txt"
OUTPUT = "wordfreq-3.txt"
# このリストと、同じ版で足す読んで選ぶリスト(このリストの結果を見て重なりを除いて作る)は、既存の語に数えない
NOT_LISTED_FILES = {OUTPUT, "collocations.txt", "proper-nouns.txt"}

SLURS_3 = set("spastic gipsy mammy chink bushman".split())
# 人名・地名・商標・語の断片・古語。候補の一覧を読んで選んだ
NOT_COMMON_WORDS_3 = set((
    "anally bally dicky sot quin delft calumet leger lilo moll busby lowery charly parkin dido dingle nob gilly brogan "
    "bly titian lisle saran faro alb glebe aline bast northland ultimo erg wahoo wale campion roan winkle pitman "
    "foursquare truely publically cine hypo tine especial evermore hereof heretofore aforesaid nilly dilly yeshiva "
    "sixpence halfpenny farthing madder quint maidenhead magus nog trig rood covey milt tarn scrip brut kidder "
    "rive pally aught brae burl fosse orly basso specie dray leu japonica maquis mikado signora solly ily afore "
    "nisi wain biddy hod hoke hora lucent bailly everly mouton georgette dele hie athenaeum shew trine lyceum "
    "sibyl beadle brevet kayo frag nibs huzzah peaky brougham conger tittle pater chine boll bruin legate pappy "
    "medico picayune bijou ourself someway spake thereupon therewith therefrom whereof hereunder whither "
    "forevermore trice"
).split())
# 学習者がまず引かない化学・物理・医学・数学などの専門語。候補の一覧を読んで選んだ
TOO_TECHNICAL_3 = set((
    "posteriorly anteriorly ventricle autonomic bicarbonate cytoplasmic electrolysis excision exogenous humerus hypertrophy lactate "
    "sarcoma carpal arrhythmia barium bauxite epidermis epinephrine lithography sump wolfram accumulator anion "
    "bacillus binomial bromide fluorine monomer porosity pulsar hydroxyl irreducible littoral moraine algal "
    "airframe bibliographic boreal catalysis diurnal coagulation axon cerebellum exegesis galena metamorphic "
    "silicate stratum combinatorial constitutive coronal deuterium macroscopic phage perturbation tritium bismuth "
    "biotic synchrotron staphylococcus histamine dolomite phenol positron plantar uric warfarin gallium heparin "
    "radiative strontium tarsus thermoplastic calcite mitosis stratigraphy acetylcholine bolus costal "
    "crystallography fistula inflorescence propylene zircon calcareous colloidal ganglion iodide prophylaxis "
    "magnetite nematode staph genitive nominative obstetric alumina solenoid hypothyroidism idiopathic tachycardia "
    "aphasia albumin anthracite geodetic admixture ovate lobed pelagic ontological dialectic dialectical formalism "
    "apologetics theism logarithmic ordinal verso vestry chancel archdeacon prelate plenipotentiary procurator "
    "pontifical bishopric lidar raster resistive nitride massif marl zonal fibula clavicle patella scapula maxilla "
    "metatarsal dermis sciatic medulla thalamus pineal foramen glans laryngeal testis pleural sacral lymphoid "
    "ribosome vesicle rhizome peduncle petiole calyx mycelium meiosis diploid phylogeny isomer aldehyde amide "
    "alkaloid acidosis anhydrous adiabatic toluene styrene copolymer casein biotin niacin polonium vanadium "
    "rhodium antimony tantalum zirconium indium germanium bromine phosphor phosphorous phosphoric nitrite hematite "
    "malachite olivine feldspar quartzite lignite karst basaltic volcanism lithosphere fissile conductance "
    "inductance rectifier interferometer oscilloscope accelerometer kinematics statics superconductivity "
    "thermoelectric hydrodynamic geodesic geomagnetic radiometric azimuth ecliptic precession commutative "
    "distributive ternary cosine trigonometric logarithm divisor conic congruence nodal phoneme phonemic "
    "accusative dative lexis eschatology canonization encyclical chantry missal presidium gendarmerie hustings "
    "patriarchate archon investiture cession delimitation chattel alexia articular anatomic dentition contusion "
    "colostomy cannula prolapse pica sessile lamina senescence abyssal fluvial intertidal entomological ethnology "
    "philology philological numismatic embryology geochemistry biophysics thalidomide hyperbaric stratus cyclonic "
    "agronomy radiography histology"
).split())
# 機械的な条件で落ちるが、単語帳に残す語。dropped-*.txt と、EJDict に無い語を読んで選んだ
# (綴り違いの扱いでも行き先が辞書に無くこの綴りで引く語・差別語や古語の扱いでも普通に使う語・
#  原形が辞書に無い活用形・-ed で終わる名詞)
KEEP_3 = set((
    "coastguard manmade communique shockwave frontrunner nonverbal letdown prewar surefire checkbook chamomile "
    "glycerin goldmine taskforce shortsighted clearinghouse yoyo onetime mockup attache passerby semiautomatic "
    "turnoff horseracing holdup breakeven dropkick hemophilia paneling protege herculean saute lanky amateurish "
    "sympathizer trafficker entrails hellhole simpleton chauvinism highbrow emaciated shipwrecked unchanging "
    "yachting crosshairs outermost wiretapping unsaid downtrodden haggis sleepwalking gratuity hemorrhoids "
    "shrunken backstabbing anguished proofreading heartening disheveled explainer undignified stargazing "
    "geriatrics roadworks oodles sunburned unadorned rickets exasperating boondocks dappled raring unstuck "
    "hankering stringed possessor newlywed flaxseed rapeseed newsfeed"
).split())
# 形容詞として使う -ed の語(EJDict に無いもの)。ed-candidates.txt を読んで選んだ
ED_ADJECTIVES_3 = set((
    "teenaged trademarked underfunded unlisted beleaguered costumed pleated unfunded unturned unanticipated "
    "unverified unwashed chuffed manicured uninitiated uninspired shuttered flabbergasted jumbled perturbed "
    "uncooked militarized overcooked carpeted disenchanted closeted unsealed uninjured unobstructed upholstered "
    "underappreciated inebriated marooned unneeded unrealized demoralized embittered garbled unfilled wilted "
    "unmodified unprocessed caffeinated scalloped undercooked unappreciated addled undeterred gloved crusted "
    "undesired uncredited unhindered gobsmacked unfocused unimpeded unmotivated unsweetened vaunted unexploded "
    "unleaded uncoordinated underwhelmed unrecorded frazzled unapproved unfazed befuddled chapped jeweled "
    "unrefined polyunsaturated extroverted unpainted unpaved imbalanced unblemished herniated misaligned untainted "
    "outsized peeved nauseated homeschooled caramelized pasteurized hydrogenated unforced darned pixelated "
    "monogrammed lacquered clotted"
).split())


def fetch_top_words(work):
    """wordfreq の上位 TOP_COUNT 語を順位順に返す。"""
    path = work / TOP_CACHE
    if not path.exists():
        from importlib.metadata import version
        from wordfreq import top_n_list

        if version("wordfreq") != WORDFREQ_VERSION:
            sys.exit(f"wordfreq {WORDFREQ_VERSION} を入れて実行する(入っているのは {version('wordfreq')})")
        path.write_text("\n".join(top_n_list("en", TOP_COUNT)) + "\n", encoding="utf-8")
    return path.read_text(encoding="utf-8").splitlines()


def listed_words():
    """既存の単語リストと同梱辞書にある語。"""
    words = set(json.loads(PREBUILT.read_text(encoding="utf-8"))["words"])
    for path in (ROOT / "words").glob("*.txt"):
        if path.name in NOT_LISTED_FILES:
            continue
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.strip() and not line.startswith("#"):
                words.add(line.strip().lower())
    return words


def main():
    args = sys.argv[1:]
    if not args or args[0].startswith("-"):
        print(__doc__)
        sys.exit(64)
    work = Path(args[0])
    work.mkdir(parents=True, exist_ok=True)

    listed = listed_words()
    band = fetch_top_words(work)[START_RANK:]
    picked = [w for w in band if re.fullmatch(r"[a-z]{2,}", w) and w not in listed]
    ejdict = ejdict_lowercase_headwords()
    in_ejdict = [w for w in picked if w in ejdict]
    print(f"既存リストに無い語 {len(picked)}(うち EJDict にある語 {len(in_ejdict)})", flush=True)

    kaikki_path = work / "kaikki.jsonl"
    kaikki = load_jsonl(kaikki_path)
    with kaikki_path.open("a", encoding="utf-8") as f:
        for word in in_ejdict:
            if word in kaikki:
                continue
            entry = kaikki_entry(word)
            if entry is not None:
                kaikki[word] = entry
                f.write(json.dumps(entry, ensure_ascii=False) + "\n")
                f.flush()
            time.sleep(REQUEST_INTERVAL)
    missing = [w for w in in_ejdict if w not in kaikki]
    if missing:
        sys.exit(f"kaikki を引けなかった語が {len(missing)} ある。もう一度実行すると続きから進む")

    # EJDict にある語: pick_wordfreq_2.py と同じ条件に、この範囲で読んで外す語を足す
    read_out = (SLURS | SLURS_2 | SLURS_3 | BE_HAVE_DO_FORMS | NOT_COMMON_WORDS | NOT_COMMON_WORDS_2
                | NOT_COMMON_WORDS_3 | TOO_TECHNICAL | TOO_TECHNICAL_3)
    keep = KEEP_2 | KEEP_3
    rules = [("kaikki に小文字の見出しが無い語", "no-kaikki", lambda w: not kaikki[w]["found"]),
             ("全部の意味が略語の語", "abbreviation", lambda w: all_senses_tagged(kaikki[w], ABBREVIATION_TAGS)),
             ("全部の意味が差別語・古語の語", "avoid", lambda w: all_senses_tagged(kaikki[w], AVOID_TAGS)),
             ("意味の半分以上が活用形の語", "forms", lambda w: mostly_forms(kaikki[w])),
             ("全部の意味が綴り違いの語", "alt-of", lambda w: all_senses_tagged(kaikki[w], {"alt-of"}))]
    dropped = {name: [] for name, _, _ in rules}
    dropped["読んで外した語"] = []
    kept = set()
    for word in in_ejdict:
        if word in read_out:
            dropped["読んで外した語"].append(word)
            continue
        name = None if word in keep else next((name for name, _, rule in rules if rule(word)), None)
        if name:
            dropped[name].append(word)
        else:
            kept.add(word)
    for name, slug, _ in rules:
        (work / f"dropped-{slug}.txt").write_text("\n".join(dropped[name]) + "\n", encoding="utf-8")

    # EJDict に無い語: -ly の副詞・-ed の形容詞・KEEP だけ残す
    known = listed | kept
    ed_adjectives = ED_ADJECTIVES | ED_ADJECTIVES_3
    no_ejdict_kept = {"KEEP": [], "-ly の副詞": [], "-ed の形容詞": []}
    ed_candidates = []
    for word in picked:
        # 読んで外した語は、EJDict に無い語(綴りの誤りの -ly など)でも残さない
        if word in ejdict or word in read_out:
            continue
        if word in keep:
            no_ejdict_kept["KEEP"].append(word)
        elif word.endswith("ly") and word not in LY_NOT_ADVERBS and any(b in known for b in ly_base_adjectives(word)):
            no_ejdict_kept["-ly の副詞"].append(word)
        elif word in ed_adjectives:
            no_ejdict_kept["-ed の形容詞"].append(word)
        else:
            if word.endswith("ed"):
                ed_candidates.append(word)
            continue
        kept.add(word)
    (work / "ed-candidates.txt").write_text("\n".join(ed_candidates) + "\n", encoding="utf-8")

    # 指定の綴り間違いや、指定した語が候補に無くなったときに気づけるように止める
    specified = KEEP_3 | ED_ADJECTIVES_3 | NOT_COMMON_WORDS_3 | TOO_TECHNICAL_3 | SLURS_3
    unknown = sorted(specified - set(picked))
    if unknown:
        sys.exit(f"指定した語が候補に無い: {', '.join(unknown)}")

    for name, words in dropped.items():
        print(f"{name}で除いた {len(words)}")
    for name, words in no_ejdict_kept.items():
        print(f"EJDict に無いが残した({name}) {len(words)}")

    result = [w for w in picked if w in kept]
    (work / "kept.txt").write_text("\n".join(result) + "\n", encoding="utf-8")
    header = f"""# wordfreq(英語)の {START_RANK + 1:,}〜{TOP_COUNT:,} 位のうち、既存の単語リストにも同梱辞書にも無い {len(result):,} 語。wordfreq の順位順。
#   除く条件・残す条件は words/wordfreq-2.txt と同じで、この範囲の一覧を読んで外した人名・地名など・専門的すぎる語・差別語を足した。
# 出典: Robyn Speer. (2022). rspeer/wordfreq: v3.0 (v3.0.2). Zenodo. https://doi.org/10.5281/zenodo.7199437
#   使った版は wordfreq {WORDFREQ_VERSION}。https://github.com/rspeer/wordfreq
#   wordfreq のデータの元・ライセンスは words/wordfreq.txt の見出しのとおり(データは CC BY-SA 4.0)
# 作り方: tool/dictgen/pick_wordfreq_3.py
"""
    (ROOT / "words" / OUTPUT).write_text(header + "\n".join(result) + "\n", encoding="utf-8")
    print(f"採った {len(result)} → words/{OUTPUT}")


if __name__ == "__main__":
    main()

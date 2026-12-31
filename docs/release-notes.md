# リリースノート

App Store / Mac App Store の「このバージョンの新機能」に掲載した文面を、そのまま記録する。
**提出のたびにここへ追記すること。** ストア側の文面は後から遡って読むのが手間なため、
リポジトリ内に控えを持つ。

書き方の決まり:

- 「〜しました。」の短い行を並べる。1 行 1 項目で、2〜4 行に収める
- **内部の仕組みには触れない**。データソース名(kaikki / Tatoeba / EJDict)や
  クラス名は書かず、利用者から見て何が変わったかだけを書く
- **iOS と macOS で入った内容が違うときは文面を分ける**。同じなら同じ文面でよい
  (1.3.0 は共通、1.2.0 と 1.6.0 は別文面)
- 半角英数の前後には空白を入れる(`Mac と iPhone`、`iPhone 版`)
- **初版にはリリースノートを書けない**(App Store Connect に入力欄が無い)。
  macOS の 1.0.0 と iOS の 1.1.0 が該当し、空欄が正しい
- **バージョンは両プラットフォームで共通のため、片方にしか出さないものがある**。
  1.1.0・1.4.0・1.5.0 は iOS だけで、macOS には出していない
- **見出しの build 表記が使用済みビルド番号の台帳を兼ねる**。番号は全履歴を通じて
  単調増加で再利用しない(理由と提出手順は [design.md](design.md))。リジェクトで
  捨てた番号や、iOS が自動で繰り上げた番号も必ず書く。次に使うのは最大値 + 1

---

## 4.1.0 (build 44)

iOS・macOS 共通(両方 build 44)。「自動入力」は同梱の辞書を 37,711 語に増やしたこと。足した 5,371 語に韓国語の訳は無く、
英語・スペイン語・フランス語では辞書を使わないので、この行は日本語と繁体字だけ。「候補」は、句にも候補を出す・よく使う語を先に出す・
珍しい語に当たる綴りにも候補を出すこと。空白の有無だけが違う入力(icecream)を辞書の見出しに直すことは掲載していない。
同じ文面をアプリ内の変更点のダイアログにも出す(WhatsNew.json)。

日本語:

```
自動入力できる英単語と熟語を増やしました。
つづりを間違えたときに表示する、正しい単語の候補を改善しました。
```

繁體中文:

```
增加了可自動填入的英文單字與慣用語。
改善了拼錯單字時顯示的正確單字建議。
```

Español:

```
Mejoramos las sugerencias que aparecen cuando escribes mal una palabra.
```

Français:

```
Amélioration des suggestions affichées en cas de faute d'orthographe.
```

English:

```
Improved the spelling suggestions shown for misspelled words.
```

한국어:

```
철자를 틀렸을 때 추천해 드리는 단어를 개선했어요.
```

---

## 4.0.0 (build 43)

iOS・macOS 共通(両方 build 43)。macOS は 3.8.0 を審査中に取り下げてこの版にまとめたので、発音の行を足して文面を分ける。
「画面全体のデザイン」は、単語カードを裏返して訳を見る形にしたことと、各画面・Pro の案内の作り直し。
訳の言語の既定を端末の言語一覧から選ぶようにしたこと、漢字の字形の修正、計測の追加は掲載していない。
ストアの名前・説明文・画像・動画もこの版で差し替える。同じ文面をアプリ内の変更点のダイアログにも出す(WhatsNew.json)。

### iOS

日本語:

```
画面全体のデザインをリニューアルしました。
アプリアイコンを新しいデザインに変更しました。
```

繁體中文:

```
全新設計了整體畫面。
更換了全新設計的 App 圖示。
```

Español:

```
Renovamos el diseño de toda la app.
Cambiamos el icono de la app por un nuevo diseño.
```

Français:

```
Refonte du design de toute l'app.
Nouveau design pour l'icône de l'app.
```

English:

```
Redesigned the entire app.
Updated the app icon with a new design.
```

한국어:

```
전체 화면의 디자인을 새롭게 바꿨어요.
앱 아이콘을 새로운 디자인으로 바꿨어요.
```

### macOS

日本語:

```
画面全体のデザインをリニューアルしました。
アプリアイコンを新しいデザインに変更しました。
単語の発音を、ボタンを押すだけで聞けるようにしました。声と速さも設定で選べます。
```

繁體中文:

```
全新設計了整體畫面。
更換了全新設計的 App 圖示。
只要按下按鈕，就能直接聆聽單字的發音，也可在設定中選擇聲音與速度。
```

Español:

```
Renovamos el diseño de toda la app.
Cambiamos el icono de la app por un nuevo diseño.
Ahora puedes escuchar la pronunciación de las palabras con solo pulsar un botón. Elige la voz y la velocidad en los ajustes.
```

Français:

```
Refonte du design de toute l'app.
Nouveau design pour l'icône de l'app.
Écoutez la prononciation des mots en appuyant simplement sur un bouton. Voix et vitesse au choix dans les réglages.
```

English:

```
Redesigned the entire app.
Updated the app icon with a new design.
You can now hear how words are pronounced with just one press. Choose the voice and speed in Settings.
```

한국어:

```
전체 화면의 디자인을 새롭게 바꿨어요.
앱 아이콘을 새로운 디자인으로 바꿨어요.
버튼만 누르면 단어의 발음을 바로 들을 수 있게 했어요. 목소리와 속도도 설정에서 고를 수 있어요.
```

---

## 3.8.0 (build 42)

iOS のみ公開。macOS も同じ build 42 で提出したが、審査中に取り下げて 4.0.0 にまとめた。発音は、事前に作った音声をその場で鳴らすようにしたこと(辞書に無い語と、音声を
取れないときは今までどおり Google 翻訳を開く)。設定で女性・男性の声か Google 翻訳、速さ 3 段階を選べる。
読みが複数ある語の発音記号の修正と、計測の追加は掲載していない。同じ文面をアプリ内の変更点のダイアログにも出す(WhatsNew.json)。

日本語:

```
単語の発音を、ボタンを押すだけで聞けるようにしました。
発音の声と速さを、設定で選べるようにしました。
```

繁體中文:

```
只要按下按鈕，就能直接聆聽單字的發音。
可在設定中選擇發音的聲音與速度。
```

Español:

```
Ahora puedes escuchar la pronunciación de las palabras con solo pulsar un botón.
Puedes elegir la voz y la velocidad de la pronunciación en los ajustes.
```

Français:

```
Écoutez la prononciation des mots en appuyant simplement sur un bouton.
Choix de la voix et de la vitesse de la prononciation dans les réglages.
```

English:

```
You can now hear how words are pronounced with just one press.
Choose the pronunciation voice and speed in Settings.
```

한국어:

```
버튼만 누르면 단어의 발음을 바로 들을 수 있게 했어요.
발음의 목소리와 속도를 설정에서 고를 수 있게 했어요.
```

---

## 3.7.0 (build 41)

iOS・macOS 共通(両方 build 41)。入った内容が違うので文面を分ける。「自動入力」は同梱の辞書を 32,340 語に増やしたこと
(足した 2,347 語のほとんどが句動詞と熟語。足した語に韓国語の訳は無い)。「一部の画面」は iOS のダイアログの横幅を揃えたこと。
ハイフン入りの語の引き方の修正は掲載していない。同じ文面をアプリ内の変更点のダイアログにも出す(WhatsNew.json)。

### iOS

日本語:

```
自動入力できる句動詞と熟語を増やしました。
一部の画面のデザインを見やすく調整しました。
```

繁體中文:

```
增加了可自動填入的片語動詞與慣用語。
調整了部分畫面的設計，使其更易於閱讀。
```

Español:

```
Aumentamos los verbos frasales y expresiones que se completan automáticamente.
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
```

Français:

```
Plus de verbes à particule et d'expressions remplis automatiquement.
Ajustement du design de certaines pages pour une meilleure lisibilité.
```

English:

```
Autofill now covers more phrasal verbs and idioms.
Improved the design of some screens for readability.
```

한국어:

```
자동 입력되는 구동사와 숙어를 늘렸어요.
일부 화면의 디자인을 보기 쉽게 조정했어요.
```

### macOS

日本語:

```
自動入力できる句動詞と熟語を増やしました。
```

繁體中文:

```
增加了可自動填入的片語動詞與慣用語。
```

Español:

```
Aumentamos los verbos frasales y expresiones que se completan automáticamente.
```

Français:

```
Plus de verbes à particule et d'expressions remplis automatiquement.
```

English:

```
Autofill now covers more phrasal verbs and idioms.
```

한국어:

```
자동 입력되는 구동사와 숙어를 늘렸어요.
```

---

## 3.6.0 (build 40)

iOS・macOS 共通(両方 build 40)。入った内容が違うので文面を分ける。「続けて登録」は iOS の登録画面の下のボタン。「一部の画面」は、
iOS が登録・編集のシートを上まで広げたことと Pro の案内(押した機能の説明・横幅)、macOS が Pro の案内の説明。
通知の不具合は 3.3.0 からのもの(macOS で起きるかは確かめていないので、macOS の文面には書いていない)。
シートを閉じたときに ＋ が動く不具合の修正と、計測の追加は掲載していない。
同じ文面をアプリ内の変更点のダイアログにも出す(WhatsNew.json)。

### iOS

日本語:

```
単語を続けて登録できるようにしました。
一部の画面のデザインを見やすく調整しました。
リマインドの通知を押すとアプリが落ちる不具合を修正しました。
```

繁體中文:

```
可連續新增多個單字。
調整了部分畫面的設計，使其更易於閱讀。
修正了點按提醒通知時 App 會閃退的問題。
```

Español:

```
Ahora puedes añadir varias palabras seguidas.
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
Corregimos un error que cerraba la app al tocar la notificación de un recordatorio.
```

Français:

```
Possibilité d'ajouter plusieurs mots à la suite.
Ajustement du design de certaines pages pour une meilleure lisibilité.
Correction d'un bug qui fermait l'app en touchant la notification d'un rappel.
```

English:

```
You can now add words one after another.
Improved the design of some screens for readability.
Fixed a crash when tapping a reminder notification.
```

한국어:

```
단어를 이어서 등록할 수 있게 했어요.
일부 화면의 디자인을 보기 쉽게 조정했어요.
리마인더 알림을 누르면 앱이 종료되던 문제를 수정했어요.
```

### macOS

日本語:

```
一部の画面のデザインを見やすく調整しました。
```

繁體中文:

```
調整了部分畫面的設計，使其更易於閱讀。
```

Español:

```
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
```

Français:

```
Ajustement du design de certaines pages pour une meilleure lisibilité.
```

English:

```
Improved the design of some screens for readability.
```

한국어:

```
일부 화면의 디자인을 보기 쉽게 조정했어요.
```

---

## 3.5.0 (build 39)

iOS・macOS 共通(両方 build 39)。同じ文面。グループは作成だけ Pro。「クイズの使い勝手」は、結果の画面のボタンを「続ける」だけにし、
入口へ戻るのを右上の × にしたこと。同じ文面をアプリ内の変更点のダイアログにも出す(WhatsNew.json)。

日本語:

```
Pro 版で、単語をグループに分けられるようにしました。
単語にメモを書けるようにしました。
クイズの使い勝手を改善しました。
```

繁體中文:

```
Pro 版可將單字分組。
可以為單字加上備註。
改善了測驗的使用體驗。
```

Español:

```
Con la Versión Pro, ahora puedes organizar tus palabras en grupos.
Añadimos notas a las palabras.
Mejoramos la facilidad de uso del quiz.
```

Français:

```
Avec la Version Pro, classez vos mots en groupes.
Ajout de notes aux mots.
Amélioration de l'ergonomie du quiz.
```

English:

```
Pro now lets you sort words into groups.
Added notes to words.
Improved the usability of quizzes.
```

한국어:

```
Pro 버전에서 단어를 그룹으로 나눌 수 있게 했어요.
단어에 메모를 남길 수 있게 했어요.
퀴즈의 사용 편의성을 개선했어요.
```

---

## 3.4.0 (build 38)

iOS・macOS 共通(両方 build 38)。入った内容が違うので文面を分ける。「自動入力」は同梱の辞書を 29,993 語に増やしたこと
(熟語・コロケーション・国名や都市名を含む。足した語に韓国語の訳は無い)。英綴り(活用形も)・大文字の見出しの引き方の修正、発音記号の修正は掲載していない。
macOS は 3.1.0 以来の版で、iOS の 3.2.0・3.3.0 の単語セット・リマインド機能・変更点のダイアログを入れた。
単語セットの行は 3.2.0 と同じく日本語・繁体字・韓国語だけ。同じ文面をアプリ内の変更点のダイアログにも出す(WhatsNew.json)。

### iOS

日本語:

```
自動入力できる英単語と熟語を増やしました。
```

繁體中文:

```
增加了可自動填入的英文單字與慣用語。
```

Español:

```
Aumentamos las palabras y expresiones que se completan automáticamente.
```

Français:

```
Plus de mots et d'expressions remplis automatiquement.
```

English:

```
Autofill now covers more words and idioms.
```

한국어:

```
자동 입력되는 영어 단어와 숙어를 늘렸어요.
```

### macOS

日本語:

```
レベル別の単語セットから、単語をまとめて追加できるようにしました。
リマインド機能を追加しました。しばらくアプリを開いていないときに、単語の復習を通知でお知らせします。
自動入力できる英単語と熟語を増やしました。
```

繁體中文:

```
新增依程度分類的單字集，可一次加入多個單字。
新增提醒功能。一段時間沒打開 App 時，會以通知提醒你複習單字。
增加了可自動填入的英文單字與慣用語。
```

Español:

```
Añadimos la función de recordatorios. Si llevas un tiempo sin abrir la app, te avisaremos con una notificación para repasar tus palabras.
Aumentamos las palabras y expresiones que se completan automáticamente.
```

Français:

```
Ajout d'une fonction de rappel. Si vous n'avez pas ouvert l'app depuis un moment, une notification vous invite à réviser vos mots.
Plus de mots et d'expressions remplis automatiquement.
```

English:

```
Added reminders. If you haven't opened the app for a while, you'll get a notification to review your words.
Autofill now covers more words and idioms.
```

한국어:

```
수준별 단어 세트에서 단어를 한꺼번에 추가할 수 있게 했어요.
리마인더 기능을 추가했어요. 한동안 앱을 열지 않으면 단어를 복습하도록 알림을 보내 드려요.
자동 입력되는 영어 단어와 숙어를 늘렸어요.
```

---

## 3.3.0 (build 37)

iOS のみ(macOS は出していない。macOS は 3.1.0 のまま)。リマインド機能は、単語を登録したあとに通知の許可を聞き、
しばらく開いていないと、最後に開いた時間帯に合わせて朝 8 時か夜 8 時に通知すること(設定でオン・オフ)。アップデート後の変更点のダイアログ、
案内のダイアログの幅、計測の追加は掲載していない。同じ文面をアプリ内の変更点のダイアログにも出す(WhatsNew.json)。

日本語:

```
リマインド機能を追加しました。しばらくアプリを開いていないときに、単語の復習を通知でお知らせします。
```

繁體中文:

```
新增提醒功能。一段時間沒打開 App 時，會以通知提醒你複習單字。
```

Español:

```
Añadimos la función de recordatorios. Si llevas un tiempo sin abrir la app, te avisaremos con una notificación para repasar tus palabras.
```

Français:

```
Ajout d'une fonction de rappel. Si vous n'avez pas ouvert l'app depuis un moment, une notification vous invite à réviser vos mots.
```

English:

```
Added reminders. If you haven't opened the app for a while, you'll get a notification to review your words.
```

한국어:

```
리마인더 기능을 추가했어요. 한동안 앱을 열지 않으면 단어를 복습하도록 알림을 보내 드려요.
```

---

## 3.2.0 (build 36)

iOS のみ(macOS は出していない。macOS は 3.1.0 のまま)。「細かな不具合」は、バナーの読み込みで右下の ＋ が跳ね上がっていた件。
単語セットは訳の言語が日本語・繁体字・韓国語のときだけ出るので、西・仏・英の文面には書かない。
0 語の画面の 2 択のタイルと計測は掲載していない。

日本語:

```
レベル別の単語セットから、単語をまとめて追加できるようにしました。
細かな不具合を修正しました。
```

繁體中文:

```
新增依程度分類的單字集，可一次加入多個單字。
修正了一些小問題。
```

Español:

```
Corregimos pequeños errores.
```

Français:

```
Correction de petits bugs.
```

English:

```
Fixed minor bugs.
```

한국어:

```
수준별 단어 세트에서 단어를 한꺼번에 추가할 수 있게 했어요.
사소한 버그를 수정했어요.
```

---

## 3.1.0 (build 35)

iOS・macOS 共通(両方 build 35)。「クイズの使い勝手」は、結果の画面で「続ける」を主ボタンに戻したことと、
「全部」を選んだときの一巡の進み具合を開始ボタンの下に移したこと。

日本語:

```
クイズの使い勝手を改善しました。
```

繁體中文:

```
改善了測驗的使用體驗。
```

Español:

```
Mejoramos la facilidad de uso del quiz.
```

Français:

```
Amélioration de l'ergonomie du quiz.
```

English:

```
Improved the usability of quizzes.
```

한국어:

```
퀴즈의 사용 편의성을 개선했어요.
```

---

## 3.0.0 (build 34)

iOS・macOS 共通(両方 build 34)。入った内容が違うので文面を分ける。「クイズ機能を刷新」は、入口を作って出題元・問題数・向きを
選べるようにしたこと(ブックマーク・すべての出題元と 30 問以上は Pro)。macOS は Pro を買えるようにし、テーマカラーを入れた。
iOS の「画面のレイアウト」は、設定をタブから ⚙ のシートに移したことと右下の ＋。「忘れた単語だけもう一度」、
計測の追加、初めてのクイズで全画面広告を出さないことは掲載していない。

### iOS

日本語:

```
クイズ機能を刷新し、出題する単語や問題数を選べるようにしました。
画面のレイアウトを整理しました。
```

繁體中文:

```
全新改版測驗功能，可選擇出題的單字與題數。
整理了畫面的版面配置。
```

Español:

```
Renovamos el quiz: ahora puedes elegir qué palabras y cuántas preguntas incluir.
Reorganizamos las pantallas.
```

Français:

```
Refonte du quiz : choisissez les mots et le nombre de questions.
Réorganisation des écrans.
```

English:

```
Revamped quizzes so you can choose which words and how many questions to include.
Reorganized the app's screens.
```

한국어:

```
퀴즈 기능을 새롭게 바꿔, 출제할 단어와 문제 수를 고를 수 있게 했어요.
화면 구성을 정리했어요.
```

### macOS

日本語:

```
Mac でも Pro 版を使えるようにしました。テーマカラーを8色から選べます。
クイズ機能を刷新し、出題する単語や問題数を選べるようにしました。
一部の画面のデザインを見やすく調整しました。
```

繁體中文:

```
Mac 版也能使用 Pro 版了，可從 8 種主題色中選擇。
全新改版測驗功能，可選擇出題的單字與題數。
調整了部分畫面的設計，使其更易於閱讀。
```

Español:

```
La Versión Pro ya está disponible en Mac: elige entre 8 colores de tema.
Renovamos el quiz: ahora puedes elegir qué palabras y cuántas preguntas incluir.
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
```

Français:

```
La Version Pro est désormais disponible sur Mac : choisissez parmi 8 couleurs de thème.
Refonte du quiz : choisissez les mots et le nombre de questions.
Ajustement du design de certaines pages pour une meilleure lisibilité.
```

English:

```
Pro is now available on Mac, letting you choose from 8 theme colors.
Revamped quizzes so you can choose which words and how many questions to include.
Improved the design of some screens for readability.
```

한국어:

```
Mac에서도 Pro 버전을 쓸 수 있게 했어요. 테마 색상을 8가지 중에서 고를 수 있어요.
퀴즈 기능을 새롭게 바꿔, 출제할 단어와 문제 수를 고를 수 있게 했어요.
일부 화면의 디자인을 보기 쉽게 조정했어요.
```

---

## 2.17.0 (build 33)

iOS・macOS 共通(両方 build 33)。「自動入力」は同梱の辞書を 23,311 語に増やしたこと(熟語・複合語を含み、全語に韓国語の訳がある)。
「つづりの候補」は辞書に無いつづりで候補を出すこと。「一部の画面」は macOS のツールバー・メニューの Liquid Glass 化と、
iOS の検索・登録シート・削除の確認など。iOS の登録 30 語での Pro の案内、登録したカードが弾む演出、計測の追加は掲載していない。

日本語:

```
単語をブックマークして、あとでまとめて見返せるようにしました。
自動入力できる英単語と熟語を増やしました。
つづりを間違えたときに、正しい単語の候補を表示するようにしました。
一部の画面のデザインを見やすく調整しました。
```

繁體中文:

```
可將單字加入書籤，方便之後一併複習。
增加了可自動填入的英文單字與慣用語。
拼錯單字時，會顯示正確單字的建議。
調整了部分畫面的設計，使其更易於閱讀。
```

Español:

```
Ahora puedes marcar palabras para repasarlas después todas juntas.
Aumentamos las palabras y expresiones que se completan automáticamente.
Si escribes mal una palabra, ahora te sugerimos la correcta.
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
```

Français:

```
Ajout des signets pour revoir vos mots tous ensemble plus tard.
Plus de mots et d'expressions remplis automatiquement.
En cas de faute d'orthographe, le mot correct est désormais suggéré.
Ajustement du design de certaines pages pour une meilleure lisibilité.
```

English:

```
Added bookmarks so you can review words together later.
Autofill now covers more words and idioms.
Misspelled words now show suggestions for the correct spelling.
Improved the design of some screens for readability.
```

한국어:

```
단어를 북마크해 두고 나중에 한꺼번에 다시 볼 수 있게 했어요.
자동 입력되는 영어 단어와 숙어를 늘렸어요.
철자를 틀렸을 때 올바른 단어를 추천해 드려요.
일부 화면의 디자인을 보기 쉽게 조정했어요.
```

---

## 2.16.0 (build 32)

iOS・macOS 共通(両方 build 32)。今回から韓国語のローカリゼーションがあり、新機能の欄は 6 言語ぶん入れる。
「自動入力」は同梱の辞書を 17,344 語に増やしたこと(韓国語の訳があるのは 6,616 語)。
「細かな不具合」は発音記号の英音・崩れの修正と、対象外の言語で辞書を読み込まないようにしたこと。
翻訳言語の並び替えと、韓国語の文言の調整は掲載していない。

日本語:

```
韓国語に対応しました。
英単語と熟語の自動入力を改善しました。
細かな不具合を修正しました。
```

繁體中文:

```
新增韓文介面與翻譯。
改善了英文單字與慣用語的自動填入。
修正了一些小問題。
```

Español:

```
Añadimos el coreano para la interfaz y las traducciones.
Mejoramos el autocompletado de palabras y expresiones.
Corregimos pequeños errores.
```

Français:

```
Ajout du coréen pour l'interface et les traductions.
Amélioration du remplissage automatique des mots et expressions.
Correction de petits bugs.
```

English:

```
Added Korean for the interface and translations.
Improved autofill for words and idioms.
Fixed minor bugs.
```

한국어:

```
한국어 화면과 번역을 추가했어요.
영어 단어와 숙어의 자동 입력을 개선했어요.
사소한 버그를 수정했어요.
```

---

## 2.15.0 (build 31)

iOS・macOS 共通(両方 build 31)。build 30 で両 OS をアップロードしたが、提出前に自動入力のインジケータを
最低 0.5 秒出す修正を足して build 31 で出し直した(build 30 は使用済み)。macOS は 2.11.1 以来のリリースで、この版から macOS も Swift / SwiftUI で
作り直した版(`native/`)になり、最低 OS が macOS 15 に上がった(macOS 12〜14 には Flutter 版の 2.11.1 が残る)。
2.12.0 の「アプリ内部の仕組み」の 1 行は載せていない。「自動入力」は同梱した辞書(よく使う単語・句動詞)による改善、
「細かな不具合」は品詞の並びの固定など。計測の追加と、Pro のお礼の文言の変更は掲載していない。

日本語:

```
英単語と句動詞の自動入力を改善しました。
過去形などで入力しても、原形で自動入力するようにしました。
細かな不具合を修正しました。
```

繁體中文:

```
改善了英文單字與片語動詞的自動填入。
輸入過去式等變化形時，也會以原形自動填入。
修正了一些小問題。
```

Español:

```
Mejoramos el autocompletado de palabras y verbos frasales.
Si escribes una forma conjugada (como el pasado), ahora se completa con la forma base.
Corregimos pequeños errores.
```

Français:

```
Amélioration du remplissage automatique des mots et verbes à particule.
Les formes conjuguées (passé, etc.) sont désormais remplies avec la forme de base.
Correction de petits bugs.
```

English:

```
Improved autofill for words and phrasal verbs.
Inflected forms such as the past tense are now filled in as the base form.
Fixed minor bugs.
```

---

## 2.14.0 (build 29)

iOS のみ(macOS は出していない。macOS は 2.12.0 のまま)。「設定画面のレイアウト」は、選ぶ項目を次の画面へ移したこと・
Pro の欄の作り直し・OS のトグル。「細かな不具合」は最終同期の時刻が 2 行に折り返す件と、同期の失敗で内部のエラー文が出ていた件。
外観の「端末の設定と同じ」の追加(新しく入れた人はこれが既定)と、計測の更新は掲載していない。

日本語:

```
Pro 版でテーマカラーを8色から選べるようにしました。ぜひご購入をご検討ください。
設定画面のレイアウトを整理しました。
細かな不具合を修正しました。
```

繁體中文:

```
Pro 版可從 8 種主題色中選擇，歡迎考慮購買。
整理了設定畫面的版面配置。
修正了一些小問題。
```

Español:

```
Con la Versión Pro, ahora puedes elegir entre 8 colores de tema. ¡Anímate a comprarla!
Reorganizamos la pantalla de ajustes.
Corregimos pequeños errores.
```

Français:

```
Avec la Version Pro, choisissez parmi 8 couleurs de thème. N'hésitez pas à l'acheter !
Réorganisation de l'écran Réglages.
Correction de petits bugs.
```

English:

```
Pro now lets you choose from 8 theme colors. Consider purchasing it!
Reorganized the Settings screen.
Fixed minor bugs.
```

---

## 2.13.0 (build 28)

iOS のみ(macOS は出していない。macOS は 2.12.0 のまま)。この版から iOS も Swift / SwiftUI で作り直した版
(`native/`)で、最低 OS が iOS 18 に上がった。iOS 15〜17 には Flutter 版の 2.11.1 が残る。
内部の変化は 2.12.0 の macOS と同じ(アプリに戻るたびに同期・覚えた回数をほかの端末から取り込む)。
「一部の画面」は、バナー広告をタブバーと別の帯に置いたことと、iOS 18 の検索・登録のボタンを丸いボタンにしたこと。

日本語:

```
今後の機能改善に向けて、アプリ内部の仕組みを整えました。
一部の画面のデザインを見やすく調整しました。
```

繁體中文:

```
為了日後改善功能，調整了 App 的內部架構。
調整了部分畫面的設計，使其更易於閱讀。
```

Español:

```
Mejoramos el funcionamiento interno de la app para futuras mejoras.
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
```

Français:

```
Amélioration du fonctionnement interne de l'app en vue de futures évolutions.
Ajustement du design de certaines pages pour une meilleure lisibilité.
```

English:

```
Improved the app's internals for future updates.
Improved the design of some screens for readability.
```

---

## 2.12.0 (build 27)

**審査中のまま進まず取り下げ、macOS には出していない(build 27 は使用済み)。macOS は 2.15.0 で出した。**
以下は提出時の記録。

macOS のみ(iOS は出していない。iOS は 2.11.1 のまま)。この版から macOS は Swift / SwiftUI で作り直した版
(`native/`)で、最低 OS が macOS 15 に上がった。macOS 12〜14 には Flutter 版の 2.11.1 が残る。
利用者から見える変化は、アプリに戻るたびに同期すること(これまでは最短 60 秒おき)と、覚えた回数を
ほかの端末から取り込むことだけなので、2.3.0・2.8.0 と同じ 1 行にした。

日本語:

```
今後の機能改善に向けて、アプリ内部の仕組みを整えました。
```

繁體中文:

```
為了日後改善功能，調整了 App 的內部架構。
```

Español:

```
Mejoramos el funcionamiento interno de la app para futuras mejoras.
```

Français:

```
Amélioration du fonctionnement interne de l'app en vue de futures évolutions.
```

English:

```
Improved the app's internals for future updates.
```

---

## 2.11.1 (iOS build 24 / macOS build 26)

iOS は build 24、macOS は build 26 で出した。macOS は iOS より後に、2.10.0 以来のリリースとして出した
(2.11.0 から Xcode 27 の lipo の不具合でビルドできず、Flutter 3.47.8 で解消したため)。
macOS は build 25 をアップロードしたあと、サイドバーのフラッシュクイズの件数を消す変更と、例文の下が空く
不具合の修正を足して build 26 で出し直した(build 25 は使用済み)。
タグは iOS が `v2.11.1`、macOS が `v2.11.1-macos`。

### iOS

アプリの変更は繁体字の訳の取得漏れの修正だけ(apple・dog・water など、北京語の訳が lang_code zh で来る語)。
主目的はストアの掲載内容(スクリーンショット・アプリ名・説明文など)の更新
(スクリーンショットなどは公開中のバージョンでは差し替えられないため)。
修正は繁体字の訳を使う利用者にしか関係しないので、繁體中文の文面にだけ書いた。

日本語:

```
App Store の掲載内容を更新しました。
```

繁體中文:

```
更新了 App Store 頁面的內容。
修正了部分單字無法自動填入中文翻譯的問題。
```

Español:

```
Actualizamos el contenido de nuestra página en la App Store.
```

Français:

```
Mise à jour du contenu de notre page App Store.
```

English:

```
Updated our App Store page.
```

### macOS

文面には 2.11.0 の変更のうち macOS に届くものを含めた。「一部の画面」は、訳を表示したときの英例文の全文表示、
カードのホバー時の枠、学習中リストの上の説明文の削除、例文の訳が取れなかったときのバナー表示、登録後も登録画面に
留まる変更、設定画面のスクロールバーの位置、サイドバーのフラッシュクイズの件数の削除、
訳を表示したときに例文の下が空く不具合の修正。
繁体字の訳の取得漏れの修正と、掲載内容の更新は書いていない。

日本語:

```
ダークモードに対応しました。
品詞を色分けして表示するようにしました。
一部の画面のデザインを見やすく調整しました。
```

繁體中文:

```
新增深色模式。
詞性改為以不同顏色分開顯示。
調整了部分畫面的設計，使其更易於閱讀。
```

Español:

```
Añadimos el modo oscuro.
Ahora cada categoría gramatical se muestra con su propio color.
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
```

Français:

```
Ajout du mode sombre.
Affichage de chaque catégorie grammaticale avec sa propre couleur.
Ajustement du design de certaines pages pour une meilleure lisibilité.
```

English:

```
Added dark mode.
Each part of speech now has its own color.
Improved the design of some screens for readability.
```

---

## 2.11.0 (build 23)

iOS のみ(macOS は出していない。Xcode 27 の lipo の不具合で、Flutter 3.44 では macOS をビルドできないため)。
macOS 27 で Xcode 26 が起動しなくなったため、この版から Xcode 27.1(iOS 27.1 SDK)でビルドしている。
「一部の画面」は全単語リストの品詞の位置と、訳を表示したときの英例文の全文表示。「細かな不具合」は
キーボードの角丸の外側に背景が見えていたことと、発音確認の画面がスクロールできなかったこと。

日本語:

```
品詞を色分けして表示するようにしました。
一部の画面のデザインを見やすく調整しました。
細かな不具合を修正しました。
```

繁體中文:

```
詞性改為以不同顏色分開顯示。
調整了部分畫面的設計，使其更易於閱讀。
修正了一些小問題。
```

Español:

```
Ahora cada categoría gramatical se muestra con su propio color.
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
Corregimos pequeños errores.
```

Français:

```
Affichage de chaque catégorie grammaticale avec sa propre couleur.
Ajustement du design de certaines pages pour une meilleure lisibilité.
Correction de petits bugs.
```

English:

```
Each part of speech now has its own color.
Improved the design of some screens for readability.
Fixed minor bugs.
```

---

## 2.10.0 (build 22)

iOS・macOS 共通。新機能の欄は 5 言語ぶん入れる。macOS は 2.8.0 以来のリリースだが、2.9.0 の変更(Pro の値下げ、
Pro・バナー広告まわりの調整)は macOS に関係しないため文面は分けない。「一部の画面」は検索欄のアイコン、
設定画面のタイトル位置、チェックボックスの位置、1 列カードの並びなど。発音記号の書体・大きさの変更は
フォントの変更に含めた。Pro のお礼の文言を短くした変更と、レビュー依頼の計測の追加は掲載していない。

日本語:

```
アプリ全体のフォントを変更しました。
一部の画面のデザインを見やすく調整しました。
```

繁體中文:

```
更換了整個 App 的字型。
調整了部分畫面的設計，使其更易於閱讀。
```

Español:

```
Cambiamos la fuente de toda la app.
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
```

Français:

```
Nouvelle police dans toute l'app.
Ajustement du design de certaines pages pour une meilleure lisibilité.
```

English:

```
Changed the app's font.
Improved the design of some screens for readability.
```

---

## 2.9.0 (build 21)

iOS のみ(macOS は出していない。利用者から見える変化が無いため)。2.8.0 と同じく新機能の欄は 5 言語ぶん入れる。
Pro の値下げは App Store Connect での価格変更で、ビルドの変更ではない。「一部の画面」は設定画面の Pro の表示と、
バナー広告まわり(タブバーとの一体化・影の調整)。クイズ結果に置いた Pro への導線は、1.5.0 の「作者の他のアプリ」と
同じく宣伝の色が濃いため掲載していない。

日本語:

```
広告を非表示にできる Pro を値下げしました。この機会にぜひご購入をご検討ください。
一部の画面のデザインを見やすく調整しました。
```

繁體中文:

```
可移除廣告的 Pro 降價了，歡迎趁此機會考慮購買。
調整了部分畫面的設計，使其更易於閱讀。
```

Español:

```
Bajamos el precio de Pro, que quita los anuncios. ¡Aprovecha para comprarlo!
Ajustamos el diseño de algunas pantallas para que sean más fáciles de leer.
```

Français:

```
Baisse du prix de Pro, qui supprime les pubs. Profitez-en pour l'acheter !
Ajustement du design de certaines pages pour une meilleure lisibilité.
```

English:

```
Lowered the price of Pro, which removes ads. Consider purchasing it!
Improved the design of some screens for readability.
```
---

## 2.8.0 (build 20)

両プラットフォームに出したが、利用者から見える変化は iOS の入力まわり(キーボードとタブバー、英字キーボード、
「完了」キー、欄の外のタップで閉じる)だけなので文面を分ける。
計測の追加と、検索を英単語だけに一致させた変更は掲載していない。

build 19 で提出したが、審査中に取り下げた(番号は使用済み)。対応外の言語の端末向けの英語対応
(英語の語義、アプリ名・ATT の英語化)を入れて build 20 で出し直した。今回から英語(米国)の掲載を足し、
プライマリ言語を英語にしたので、新機能の欄は 5 言語ぶん入れる。英語の語義は対応外の言語の利用者にしか
関係しないので、英語の文面にだけ書いた。アプリ名・ATT の英語化はどの言語の文面にも書いていない。

### iOS

日本語:

```
入力欄の使い勝手を改善しました。
```

繁體中文:

```
改善了輸入欄位的使用體驗。
```

Español:

```
Mejoramos la facilidad de uso de los campos de texto.
```

Français:

```
Amélioration de l'ergonomie des champs de saisie.
```

English:

```
Improved the usability of input fields.
Added English definitions for languages without translations.
```

### macOS

日本語:

```
今後の機能改善に向けて、アプリ内部の仕組みを整えました。
```

繁體中文:

```
為了日後改善功能，調整了 App 的內部架構。
```

Español:

```
Mejoramos el funcionamiento interno de la app para futuras mejoras.
```

Français:

```
Amélioration du fonctionnement interne de l'app en vue de futures évolutions.
```

English:

```
Improved the app's internals for future updates.
Added English definitions for languages without translations.
```

---

## 2.7.0 (build 18)

iOS・macOS 共通。今回からスペイン語・フランス語のローカリゼーションがあり、新機能の欄は 4 言語ぶん入れる
(スペイン語はメキシコ・スペイン、フランス語はフランス・カナダの掲載にそれぞれ同じ文面)。

日本語:

```
スペイン語とフランス語に対応しました。
```

繁體中文:

```
新增西班牙文與法文介面與翻譯。
```

Español:

```
Añadimos el español y el francés para la interfaz y las traducciones.
```

Français:

```
Ajout de l'espagnol et du français pour l'interface et les traductions.
```

---

## 2.6.0 (build 17)

macOS のみ(iOS は出していない)。2.5.0 と同じく新機能の欄は日本語と繁體中文の 2 言語ぶん入れる。

日本語:

```
学習中カードの表示を調整しました。
発音の確認ウィンドウを ⌘W で閉じられるようにしました。
```

繁體中文:

```
調整了學習中卡片的顯示方式。
發音確認視窗可用 ⌘W 關閉。
```

カードの調整は、単語・発音記号・品詞を別々の行に分け、長い単語が省略されないようにしたもの。
v4 への DB 移行で列が既にあると失敗する不具合の修正は掲載していない。ストア版では
古い版に戻せないため利用者には起きない(開発機で旧ストア版と同居したときだけ起きた)。

---

## 2.5.0 (build 16)

両プラットフォームに出したが、macOS は 2.3.0 以来のリリースで 2.4.0 のクイズの変更も含むため、
文面を分ける。今回から繁體中文のローカリゼーションがあり、新機能の欄も 2 言語ぶん入れる。

### iOS

日本語:

```
繁体字中国語に対応しました。
訳の言語を設定で選べるようにしました。
```

繁體中文:

```
新增繁體中文介面與繁體中文翻譯。
可在設定中選擇翻譯語言。
```

### macOS

日本語:

```
クイズを 10 問ずつ出題するようにしました。
まだ出題していない単語や、しばらく出ていない単語から出題するようにしました。
繁体字中国語に対応しました。
訳の言語を設定で選べるようにしました。
```

繁體中文:

```
測驗改為每次 10 題。
優先出題尚未出過或較久沒出過的單字。
新增繁體中文介面與繁體中文翻譯。
可在設定中選擇翻譯語言。
```

日本語・繁体字以外の端末で画面が英語になる変更は掲載していない。影響は端末の言語の並びで
日本語より上に別の言語を置いている日本語話者だけで、訳は日本語のまま使えるため
(問い合わせが来たら「設定 → 英単語帳 → 言語」で戻せると案内する)。
英語画面での品詞ボタンの 2 段表示と、「作者の他のアプリ」のサブリスのアイコン差し替えも掲載していない。

---

## 2.4.0 (build 15)

iOS のみ(macOS は提出し損ねたため出していない。build 15 は使用済みとして扱う。
macOS には 2.5.0 でまとめて出した)。

```
クイズを 10 問ずつ出題するようにしました。
まだ出題していない単語や、しばらく出ていない単語から出題するようにしました。
```

クイズの出題状況の端末間同期と、レビュー依頼の契機(登録 50 / 100 語)の追加は掲載していない。

---

## 2.3.0 (build 14)

iOS・macOS 共通。

```
今後の機能改善に向けて、アプリ内部の仕組みを整えました。
```

中身は Firebase Analytics の導入(アクティブユーザー数の計測)だけで、利用者から見える変化は無い。

---

## 2.2.1 (build 13)

iOS・macOS 共通。

```
Mac と iPhone のあいだで、変更が同期されないことがある不具合を修正しました。
```

---

## 2.2.0 (build 12)

### iOS

```
画面全体のデザインを見やすく調整しました。
細かな表示の不具合を修正しました。
```

### macOS

```
画面全体のデザインを刷新しました。
発音をアプリ内で確認できるようにしました。
ウィンドウ上部をドラッグして移動、ダブルクリックで拡大できるようにしました。
細かな表示の不具合を修正しました。
```

iOS はカード・入力欄をフラット寄りに調整。macOS はその意匠に揃えた。
「細かな表示の不具合」は起動直後の空表示のちらつき(両方)と、macOS の編集画面のボタンの見切れ。

---

## 2.1.0 (build 11)

iOS / macOS 共通の文面。macOS は 1.7.0 以来のリリースで、iOS と版を揃える。
2.0.0 のデザイン刷新は iOS のみだったため、macOS に届く変更はアイコンだけ。
「作者の他のアプリ」へのメトロノーム追加は、1.5.0 と同じ理由で掲載していない。

```
アプリアイコンを新しいデザインに変更しました。
```

---

## 2.0.0 (build 10)

iOS のみ(macOS は出していない。build 10 は使用済みとして扱う)。

```
画面全体のデザインを刷新しました。
```

見た目の全面的な作り直し(面を影で浮かせる「立体案」)。押したときの反応や
並び替えボタンの位置の変更などは、この 1 行に含めて個別には書いていない。

---

## 1.7.0 (build 9)

```
全単語の一覧を並び替えられるようにしました。
細かな表示の不具合を修正しました。
```

iOS / macOS 共通の文面。

---

## 1.6.0 (build 8)

### iOS

```
画面全体のデザインを見やすく調整しました。
```

### macOS

```
句動詞の登録に対応しました。
例文と入力欄の使い勝手を改善しました。
設定画面のレイアウトを整理しました。
App Store のレビューを設定画面から書けるようにしました。
```

1.6.0 のデザイン調整は iOS のみ。macOS は 1.3.0 以来のリリースで、iOS と版を揃える。
文面は 1.4.0・1.5.0 で入った変更のうち macOS に届くものをまとめたもの。

---

## 1.5.0 (iOS build 6 / macOS build 7)

iOS のみ(macOS は出していない。build 7 は使用済みとして扱う)。

```
広告を非表示にする Pro を追加しました(買い切り)。
設定画面のレイアウトを整理しました。
App Store のレビューを設定画面から書けるようにしました。
```

iOS は build 5 が
Guideline 2.1 でリジェクトされ(番号は使用済み)、再提出で 6 に自動で繰り上がった。
「作者の他のアプリ」(iOS のみ)は掲載していない。宣伝の色が濃く、
利用者から見た本アプリの変化ではないため。

---

## 1.4.0 (build 4)

iOS のみ(macOS は出していない)。

```
句動詞の登録に対応しました。
例文と入力欄の使い勝手を改善しました。
学習中カードの表示を調整しました。
アプリ内に広告を表示するようになりました。
```

---

## 1.3.0 (build 3)

iOS・macOS 共通。

```
同じ単語を重複して登録できないようにしました。
学習中カードの発音ボタンの位置を調整しました。
```

---

## 1.2.0 (iOS build 1 / macOS build 2)

### iOS

```
発音ボタンをスピーカーアイコンに変更しました。
発音の確認をアプリ内で行えるようになりました。
```

### macOS

```
iCloud 同期に対応しました。Mac と iPhone のあいだで単語が同期されます (設定から有効化)。
iPhone 版を公開しました。
```

**macOS だけ文面が iCloud 同期なのは、macOS にとってこれが 1.0.0 の次の版だから**。
1.1.0 は iOS にしか出しておらず、macOS の利用者はここで初めて iCloud 同期を受け取る。
発音導線の刷新(1.2.0 の中身)より、そちらを先に伝えている。

---

## 1.1.0 (iOS build 1)

**iOS の初版**(iCloud 同期対応の回。macOS には出していない)。
初版なのでリリースノートは書けない。

---

## 1.0.0 (build 1)

**macOS の初版**。初版なのでリリースノートは書けない。

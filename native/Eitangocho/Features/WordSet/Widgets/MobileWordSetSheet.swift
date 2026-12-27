#if os(iOS)
  import EitangochoData
  import EitangochoWordInfo
  import SwiftUI

  /// iOS 版の単語セットのシート。レベル(CEFR)を選ぶと次に入る語を印付きで並べ、印の付いた語を学習中に足して閉じる。
  ///
  /// 0 語の画面(学習中が 0 語・クイズの登録が 0 語)からだけ開く。行は設定と同じ角丸のカードに並べるので、
  /// 地は設定のシートと同じ薄いグレーにする(シートの面の白のままだとカードが溶ける)。
  /// 次に入る語は全部に印を付けて出す(試作)。何もしなければ右上の「＋20語」だけで足せ、知っている語は印を外せる。
  /// 印を外した語は知っている語として覚え、次から出さない(毎回外し直さなくてよいように)。
  struct MobileWordSetSheet: View {
    let model: WordSetModel
    let dismiss: () -> Void
    /// 語を足してシートを閉じた後に呼ぶ(リマインダーの許可の案内を出すため)。
    var onAdded: () -> Void = {}

    @Environment(\.palette) private var palette
    @Environment(\.mobileSheetLayout) private var sheetLayout

    /// 語を選んでいるレベル。nil ならレベルの一覧を出す。
    @State private var picking: WordSetLevel?
    /// 選んでいるレベルの次に入る語(よく使う順)。
    @State private var candidates: [NewWord] = []
    /// 印の付いた見出し語。
    @State private var checked: Set<String> = []

    var body: some View {
      let selected = candidates.filter { checked.contains($0.word) }
      MobileSheet(
        title: title, leftLabel: leftLabel,
        leftIcon: picking == nil ? .close : .back,
        onLeft: { if picking == nil { dismiss() } else { picking = nil } },
        rightLabel: picking == nil ? nil : String(localized: .wordSetAddCount(selected.count)),
        onRight: picking == nil || selected.isEmpty ? nil : { add() },
        scrollableBody: false, headerBackground: palette.background
      ) {
        ScrollView {
          if picking == nil { levels } else { words }
        }
        // 収まるときは弾ませない(レベルの一覧は余白が余っていても引っ張ると動き、スクロールできるように見えたため)。
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
      }
      .task { await model.load() }
    }

    private var title: String {
      if let picking { return String(localized: picking.label) }
      return String(localized: .wordSetTitle)
    }

    private var leftLabel: String {
      if picking == nil { return String(localized: .close) }
      return String(localized: .back)
    }

    private var levels: some View {
      VStack(alignment: .leading, spacing: 8) {
        MobileSettingsSection(title: nil) {
          ForEach(WordSetLevel.allCases, id: \.self) { level in
            MobileWordSetRow(
              label: String(localized: level.label), detail: String(localized: level.detail), examples: level.examples,
              remaining: model.remaining[level]
            ) {
              open(level)
            }
          }
        }
        // レベル名の A1〜C2 が何の基準かを添える(CEFR を知らない人には記号にしか見えないため)
        MobileSettingsCaption(text: String(localized: .wordSetCefrNote))
      }
      .padding(contentPadding)
    }

    private var words: some View {
      MobileSettingsSection(title: nil) {
        ForEach(candidates, id: \.word) { word in
          MobileWordSetPickRow(word: word.word, meaning: word.meaning, checked: checked.contains(word.word)) {
            if checked.contains(word.word) { checked.remove(word.word) } else { checked.insert(word.word) }
          }
          .translationGlyphs(code: word.translationLanguage)
        }
      }
      .padding(contentPadding)
    }

    /// 中身の余白。シートは画面の下端まで届くので、下にホームインジケータの高さを足す
    /// (最後の行が画面の角の丸みに掛からないように。設定のシートと同じ)。
    private var contentPadding: EdgeInsets {
      EdgeInsets(top: 14, leading: 18, bottom: 40 + sheetLayout.bottomSafeArea, trailing: 18)
    }

    private func open(_ level: WordSetLevel) {
      Task {
        let next = await model.open(level)
        guard !next.isEmpty else { return }
        candidates = next
        checked = Set(next.map(\.word))
        picking = level
      }
    }

    private func add() {
      guard let level = picking else { return }
      let words = candidates.filter { checked.contains($0.word) }
      let skipped = candidates.map(\.word).filter { !checked.contains($0) }
      Task {
        // 足せたら閉じ、学習中の一覧で足した語を見せる。足せなかった(書き込みの失敗)ときは開いたままにする。
        if await model.add(level, words: words, skipped: skipped) > 0 {
          dismiss()
          onAdded()
        }
      }
    }
  }
#endif

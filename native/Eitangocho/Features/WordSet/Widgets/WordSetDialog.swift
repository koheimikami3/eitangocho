#if os(macOS)
  import EitangochoData
  import EitangochoWordInfo
  import SwiftUI

  /// macOS 版の単語セットのダイアログ。レベル(CEFR)を選ぶと次に入る語を印付きで並べ、印の付いた語を学習中に足して閉じる。
  ///
  /// 流れと決まりは iOS の MobileWordSetSheet と同じ(0 語の画面からだけ開く。次に入る語は全部に印を付けて出し、
  /// 印を外した語は知っている語として覚えて次から出さない)。iOS のシートの代わりに、ライセンス一覧(LicenseDialog)と同じく
  /// 同じダイアログの中で一覧を入れ替える(macOS の登録は画面だが、ここは 0 語の画面に重ねて選ぶだけなのでダイアログにする)。
  struct WordSetDialog: View {
    let model: WordSetModel
    let dismiss: () -> Void
    /// 語を足してダイアログを閉じた後に呼ぶ(リマインダーの許可の案内を出すため)。
    var onAdded: () -> Void = {}

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    /// 語を選んでいるレベル。nil ならレベルの一覧を出す。
    @State private var picking: WordSetLevel?
    /// 選んでいるレベルの次に入る語(よく使う順)。
    @State private var candidates: [NewWord] = []
    /// 印の付いた見出し語。
    @State private var checked: Set<String> = []

    var body: some View {
      AppDialogSurface(cornerRadius: 13, verticalInset: 40) {
        VStack(spacing: 0) {
          header
          // 中身が短ければその高さに縮め、ウィンドウに収まらなければスクロールする(LicenseDialog と同じ)。
          ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
          }
        }
        .frame(width: px(460))
      }
      .task { await model.load() }
    }

    private var header: some View {
      let selected = candidates.filter { checked.contains($0.word) }
      return HStack(spacing: px(8)) {
        AppText(title, style: AppTextStyle(size: 14, weight: .w700))
          .foregroundStyle(colors.textPrimary)
          .lineLimit(1)
          .frame(maxWidth: .infinity, alignment: .leading)
        if picking != nil {
          headerButton(String(localized: .back)) { picking = nil }
          // 印が 1 つも無ければ足すボタンは出さない(iOS のシートの右上と同じ)。
          if !selected.isEmpty {
            AppFilledButton(
              label: String(localized: .wordSetAddCount(selected.count)), verticalPadding: 6, fontSize: 13,
              borderRadius: 7
            ) { add() }
          }
        } else {
          headerButton(String(localized: .close), action: dismiss)
        }
      }
      // 下の線の太さの分は下の余白に足す(LicenseDialog と同じ)。
      .padding(EdgeInsets(top: px(14), leading: px(18), bottom: px(14 + 1), trailing: px(18)))
      .overlay(alignment: .bottom) {
        Rectangle().fill(colors.border).frame(height: px(1))
      }
    }

    private func headerButton(_ label: String, action: @escaping () -> Void) -> some View {
      AppOutlinedButton(
        label: label, verticalPadding: 6, fontSize: 13, fontWeight: .w400, borderRadius: 7, action: action)
    }

    private var title: String {
      if let picking { return String(localized: picking.label) }
      return String(localized: .wordSetTitle)
    }

    @ViewBuilder
    private var content: some View {
      Group {
        if picking == nil { levels } else { words }
      }
      .padding(px(18))
      .background(colors.background)
    }

    private var levels: some View {
      VStack(alignment: .leading, spacing: px(8)) {
        SettingsCard {
          ForEach(WordSetLevel.allCases, id: \.self) { level in
            WordSetRow(
              label: String(localized: level.label), detail: String(localized: level.detail), examples: level.examples,
              remaining: model.remaining[level]
            ) {
              open(level)
            }
          }
        }
        // レベル名の A1〜C2 が何の基準かを添える(CEFR を知らない人には記号にしか見えないため。iOS と同じ)
        AppText(.wordSetCefrNote, style: AppTextStyle(size: 12, height: 1.5))
          .foregroundStyle(colors.textMuted)
          .padding(.horizontal, px(AppDimensions.mobileCardRadius))
      }
    }

    private var words: some View {
      SettingsCard {
        ForEach(candidates, id: \.word) { word in
          WordSetPickRow(word: word.word, meaning: word.meaning, checked: checked.contains(word.word)) {
            if checked.contains(word.word) { checked.remove(word.word) } else { checked.insert(word.word) }
          }
          .translationGlyphs(code: word.translationLanguage)
        }
      }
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

    /// 出す。
    @MainActor
    static func present(model: WordSetModel, overlay: AppOverlay, onAdded: @escaping () -> Void) {
      overlay.present { dismiss in
        WordSetDialog(model: model, dismiss: dismiss, onAdded: onAdded)
      }
    }
  }
#endif

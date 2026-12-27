#if os(iOS)
  import SwiftUI

  /// iOS 版のラベル付き入力欄(Flutter 版の MobileLabeledField)。
  ///
  /// `lineLimit` に範囲を渡すと内容量に応じて欄が伸びる(下限の行数ぶんの高さを確保する)。
  struct MobileLabeledField: View {
    let label: String
    @Binding var text: String
    /// 空欄のときのヒント。nil なら「手動で入力してください」(manualInputHint)。
    var hint: String?
    /// 行数の範囲。nil は 1 行。
    var lineLimit: ClosedRange<Int>?
    /// 半角英字キーボードに固定するか(英単語・英例文の入力欄)。
    var asciiKeyboard = false
    /// 自動修正・変換候補を出すか。見出し語は入力どおりに保存されるため切るが、
    /// 英例文のような文章は英字キーボードでも補正があった方が打ちやすいため残す。
    var correction = true
    var onSubmit: (() -> Void)?
    var focus: FocusState<Bool>.Binding?
    /// この欄を直さないと保存できない理由。欄のすぐ下に赤で出し、枠も赤くする。
    var error: String?

    @Environment(\.palette) private var palette

    var body: some View {
      VStack(alignment: .leading, spacing: 5) {
        // 欄の側に同じ名前を付けるので、見出しは読み上げない(二重に読まれるため)。
        // 見出しと下のエラーは画面の文言なので、訳の字形(translationGlyphs)にしない。
        MobileFieldLabel(label: label).accessibilityHidden(true)
          .environment(\.glyphLanguage, AppLocale.current)
        // 枠線は引かず、内側の影で沈めた面に置く(立体案)。
        MobileTextField(
          text: $text, hint: hint ?? String(localized: .manualInputHint), lineLimit: lineLimit,
          asciiKeyboard: asciiKeyboard, correction: correction, onSubmit: onSubmit, focus: focus,
          accessibilityName: label, isInvalid: error != nil)
        if let error {
          AppText(error, style: AppTextStyle(size: 12, weight: .w600))
            .foregroundStyle(palette.danger)
            .environment(\.glyphLanguage, AppLocale.current)
        }
      }
    }
  }

  /// MobileLabeledField の入力欄の部分(沈めた面の中の TextField)。
  private struct MobileTextField: View {
    @Binding var text: String
    let hint: String
    let lineLimit: ClosedRange<Int>?
    let asciiKeyboard: Bool
    let correction: Bool
    let onSubmit: (() -> Void)?
    let focus: FocusState<Bool>.Binding?
    let accessibilityName: String
    let isInvalid: Bool

    @Environment(\.palette) private var palette
    @Environment(\.textScale) private var textScale
    @Environment(\.glyphLanguage) private var glyphLanguage
    @FocusState private var ownFocus: Bool

    /// iOS で入力欄をタップしたときに拡大されないよう 16px 以上にする。
    /// Flutter の TextField は bodyLarge(行の高さ 1.5・字間 0.5)を継承する。
    private static var textStyle: AppTextStyle { .input(size: 16) }
    private static var verticalPadding: CGFloat { 10 }

    var body: some View {
      let layout = Self.textStyle.lineLayout(for: text.isEmpty ? hint : text, scale: .none, textScale: textScale)
      // 入力した文字より薄く、欄の地の上で 4.5:1 を保つ濃さ(ライト 4.8:1・ダーク 6.2:1)。
      let prompt = Text(verbatim: hint).font(Self.textStyle.font(.none, textScale: textScale))
        .foregroundStyle(palette.textAlpha(55))
      MobileWell(color: palette.wellBackground, shadows: palette.wellShadow, cornerRadius: 9) {
        Group {
          if let lineLimit {
            // 縦に伸びる TextField は欄の高さを行間抜きで測るので、2 行以上になると中身が行間の分だけ欄からはみ出し、
            // 欄の中で文が少しスクロールする。それでも行間がある方が読みやすいので付ける(2026-11-09 のユーザー判断)。
            TextField("", text: $text, prompt: prompt, axis: .vertical)
              .lineLimit(lineLimit)
              .lineSpacing(max(layout.lineSpacing, 0))
              // 複数行の欄(訳・例文)も Return キーは「完了」にする。入力するのは 1 文・1 行の内容で、
              // 改行は一覧の表示を崩すだけで要らない。SwiftUI の縦に伸びる欄は Return で改行が入るので、
              // Return で入った改行だけを取り除いてキーボードを閉じる(Flutter 版の TextInputAction.done と同じ動き)。
              // 貼り付けた文や、同期で届いた訳・例文にもとからある改行は残す(ReturnKeyInput)。
              .submitLabel(.done)
              .onChange(of: text) { oldValue, newValue in
                guard isFocused.wrappedValue,
                  let submitted = ReturnKeyInput.removingReturn(old: oldValue, new: newValue)
                else { return }
                text = submitted
                isFocused.wrappedValue = false
                onSubmit?()
              }
          } else {
            TextField("", text: $text, prompt: prompt)
          }
        }
        .font(Self.textStyle.font(.none, textScale: textScale, language: glyphLanguage))
        .tracking(Self.textStyle.letterSpacing)
        .foregroundStyle(palette.text)
        .tint(palette.accent)
        .keyboardType(asciiKeyboard ? .asciiCapable : .default)
        .autocorrectionDisabled(!correction)
        // Flutter の TextField の既定(TextCapitalization.none)と同じく、文頭を大文字にしない。
        .textInputAutocapitalization(.never)
        .focused(isFocused)
        .onSubmit { onSubmit?() }
        .accessibilityLabel(Text(verbatim: accessibilityName))
        .padding(.horizontal, 12)
        // 1 行の欄は行の高さ + 上下の余白の枠の中で上下中央に置く。複数行の欄は下限の行数ぶんを確保し、
        // その外に上下の余白を付ける(Flutter の InputDecorator と同じ高さ)。
        .frame(
          minHeight: lineLimit == nil
            ? layout.lineHeight + Self.verticalPadding * 2
            : layout.lineHeight * CGFloat(lineLimit?.lowerBound ?? 1),
          alignment: lineLimit == nil ? .center : .top
        )
        .padding(.vertical, lineLimit == nil ? 0 : Self.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .overlay {
        if isInvalid {
          RoundedRectangle(cornerRadius: 9).strokeBorder(palette.danger, lineWidth: 1.5).allowsHitTesting(false)
        }
      }
    }

    /// 呼び出し側がフォーカスを持たなければ自前のものを使う。
    private var isFocused: FocusState<Bool>.Binding { focus ?? $ownFocus }
  }
#endif

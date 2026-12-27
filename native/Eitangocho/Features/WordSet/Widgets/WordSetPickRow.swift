#if os(macOS)
  import SwiftUI

  /// macOS 版の単語セットの、次に入る語の 1 行(印 + 単語 + 訳)。行のどこを押しても印を付け外しする。
  ///
  /// 印は学習中のカードの「覚えた」と同じ部品を使う(印の付いた語を足す。iOS の MobileWordSetPickRow と同じ)。
  struct WordSetPickRow: View {
    let word: String
    let meaning: String
    let checked: Bool
    let action: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    var body: some View {
      HStack(spacing: px(6)) {
        LearnedCheckbox(value: checked) { _ in action() }
        VStack(alignment: .leading, spacing: px(2)) {
          AppText(word, style: AppTextStyle(size: 14, weight: .w700))
            .foregroundStyle(checked ? colors.textPrimary : colors.textDisabled)
          AppText(meaning, style: AppTextStyle(size: 12))
            .foregroundStyle(checked ? colors.textSecondary : colors.textDisabled)
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      // 印の部品が四辺に 6 の余白を持つので、行の左右の余白はその分だけ減らす。
      .padding(EdgeInsets(top: px(5), leading: px(8), bottom: px(5), trailing: px(14)))
      .background(isHovered ? colors.rowHoverBackground : .clear)
      .hoverTap($isHovered, in: Rectangle(), action: action)
      .pointerStyle(.link)
      .accessibilityElement()
      .accessibilityLabel(Text(verbatim: "\(word), \(meaning)"))
      .accessibilityAddTraits(checked ? [.isButton, .isSelected] : .isButton)
      .accessibilityAction(.default, action)
    }
  }
#endif

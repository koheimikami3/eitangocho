#if os(macOS)
  import SwiftUI

  /// macOS 版の、「覚えた」の直後に数秒だけ下に出す「元に戻す」の帯(iOS の MobileLearnedUndoBar と同じ役割)。
  /// 一覧の上に浮くので、地と文字は今の外観と逆の配色にしてカードと見分ける。
  struct LearnedUndoBar: View {
    let word: String
    let onUndo: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    var body: some View {
      let inverse = AppColors(isDark: !colors.isDark, theme: colors.theme)
      let shape = RoundedRectangle(cornerRadius: px(12))
      HStack(spacing: 0) {
        AppText(String(localized: .learnedNotice(word)), style: AppTextStyle(size: 13, weight: .w500))
          .foregroundStyle(inverse.textPrimary)
          .lineLimit(1)
          .padding(.leading, px(16))
        AppText(.undo, style: AppTextStyle(size: 13, weight: .w600))
          .foregroundStyle(inverse.accentOnSoft)
          .lineLimit(1)
          .fixedSize()
          .padding(.horizontal, px(10))
          .padding(.vertical, px(5))
          .background(RoundedRectangle(cornerRadius: px(8)).fill(isHovered ? inverse.accentSoft : .clear))
          .hoverTap($isHovered, in: Rectangle(), action: onUndo)
          .pointerStyle(.link)
          .accessibilityAddTraits(.isButton)
          .padding(px(6))
      }
      .background { shape.fill(inverse.surface).appShadows(colors.elevation, in: shape, scale: px.factor) }
    }
  }
#endif

import SwiftUI

/// 「スキップして手動で入力する」のリンク。ホバーでは下線を出す。
struct SkipLink: View {
  let action: () -> Void

  @Environment(\.colors) private var colors
  @State private var isHovered = false

  var body: some View {
    AppText(.skipToManual, style: AppTextStyle(size: 13))
      .foregroundStyle(colors.accentOnSoft)
      .underline(isHovered)
      .hoverTap($isHovered, in: Rectangle(), action: action)
      .accessibilityAddTraits(.isButton)
      #if os(macOS)
        .pointerStyle(.link)
      #endif
  }
}

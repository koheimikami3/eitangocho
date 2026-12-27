#if os(macOS)
  import SwiftUI

  /// リンクの行(ラベル + 右端のシェブロン)。押すと別の画面を開く。Flutter 版の SettingsLinkRow。
  struct SettingsLinkRow: View {
    let label: String
    let action: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    var body: some View {
      HStack(spacing: 0) {
        AppText(label, style: SettingsRowStyle.label)
          .foregroundStyle(colors.textPrimary)
          .frame(maxWidth: .infinity, alignment: .leading)
        SettingsChevron()
      }
      .padding(px(SettingsRowStyle.padding))
      .background(isHovered ? colors.rowHoverBackground : .clear)
      .hoverTap($isHovered, in: Rectangle(), action: action)
      .pointerStyle(.link)
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(.isButton)
    }
  }

  /// 次へ進む行の右端の ›(設定・グループ・単語セット・ライセンスの行で共通)。
  struct SettingsChevron: View {
    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      Image(systemName: "chevron.right")
        .font(.system(size: px(11), weight: .semibold))
        .foregroundStyle(colors.textAlpha(40))
        .accessibilityHidden(true)
    }
  }
#endif

#if os(macOS)
  import SwiftUI

  /// 選択肢から 1 つ選ぶ行(ラベル + 右端に今の値と ⌃⌄)。押すとメニューが開く。
  ///
  /// iOS は次の階層の画面で選ぶが、macOS は標準の設定と同じくその場のメニューにする
  /// (選択肢をラジオの行で全部並べると画面が縦に長くなり、ほかの項目を探しにくいため)。
  struct SettingsMenuRow<Value: Hashable>: View {
    let label: String
    let options: [Value]
    let selected: Value
    let title: (Value) -> LocalizedStringResource
    let onSelect: (Value) -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.appOverlay) private var overlay
    @State private var isHovered = false
    @State private var frame = CGRect.zero

    private static var menuWidth: CGFloat { 200 }

    var body: some View {
      HStack(spacing: px(6)) {
        AppText(label, style: SettingsRowStyle.label)
          .foregroundStyle(colors.textPrimary)
          .frame(maxWidth: .infinity, alignment: .leading)
        AppText(title(selected), style: SettingsRowStyle.label)
          .foregroundStyle(colors.textSecondary)
          .lineLimit(1)
        Image(systemName: "chevron.up.chevron.down")
          .font(.system(size: px(10), weight: .semibold))
          .foregroundStyle(colors.textAlpha(40))
      }
      .padding(px(SettingsRowStyle.padding))
      .background(isHovered ? colors.rowHoverBackground : .clear)
      .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0 }
      .hoverTap($isHovered, in: Rectangle(), action: showMenu)
      .pointerStyle(.link)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(Text(verbatim: label))
      .accessibilityValue(Text(title(selected)))
      .accessibilityAddTraits(.isButton)
      .accessibilityAction(.default, showMenu)
    }

    /// 値の下に、行の右端へ揃えて出す。
    private func showMenu() {
      let items = options.map { option in
        AppOverlay.MenuItem(label: String(localized: title(option)), checked: option == selected) { onSelect(option) }
      }
      overlay?.showMenu(
        at: CGPoint(x: frame.maxX - px(Self.menuWidth) - px(8), y: frame.maxY - px(4)), items: items,
        minWidth: Self.menuWidth)
    }
  }
#endif

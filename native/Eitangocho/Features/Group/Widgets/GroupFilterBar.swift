#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版の全単語の絞り込み(ツールバーの並び替えのボタンの左。iOS の MobileGroupFilterBar と同じ役割)。
  /// 🔖 の丸の横に利用者のグループのチップを並べ、末尾の ＋ でグループの編集ダイアログを開く。
  ///
  /// 押すとそのグループだけに絞り、もう一度押すと外す(絞れるのは 1 つだけ。iOS と同じ)。
  /// ウィンドウが狭くて入り切らなければ横にスクロールする。高さは並び替えのボタンと揃える。
  /// 切っているものは控えめな形にし、絞っているものはアクセント色を付ける(地の描き方は Surface)。
  struct GroupFilterBar: View {
    let shell: MainShellModel
    let store: WordStore

    @Environment(\.uiScale) private var px
    @Environment(\.appOverlay) private var overlay
    /// 並べた中身の幅。スクロールの枠をこの幅までにし、余った幅をツールバーの空きに回す。
    @State private var contentWidth: CGFloat = 0

    /// 丸・チップの高さ(並び替えのボタンの高さと同じ。macOS 26 以降はツールバーのガラスの部品の高さ)。
    static var height: CGFloat {
      if #available(macOS 26, iOS 26, *) { AppDimensions.toolbarControlHeight } else { 32 }
    }

    var body: some View {
      let current = store.liveGroupFilter(shell.groupFilter)
      ScrollView(.horizontal) {
        HStack(spacing: px(6)) {
          FilterPill(isOn: current == WordGroup.bookmarkID, label: String(localized: .bookmarksFilter)) { isOn, color in
            BookmarkIcon(filled: isOn, color: color, height: px(16))
              .frame(width: px(Self.height))
          } action: {
            toggle(WordGroup.bookmarkID)
          }
          ForEach(store.groups) { group in
            FilterPill(isOn: current == group.id, label: group.name) { _, color in
              AppText(group.name, style: AppTextStyle(size: 13, weight: .w600))
                .foregroundStyle(color)
                .lineLimit(1)
                .padding(.horizontal, px(12))
            } action: {
              toggle(group.id)
            }
          }
          FilterPill(isOn: false, label: String(localized: .editGroups)) { _, color in
            if store.groups.isEmpty {
              // グループが 1 つも無ければ、何のボタンかを文字で伝える(iOS と同じ)。
              AppText("＋ " + String(localized: .groupsTitle), style: AppTextStyle(size: 13, weight: .w600))
                .foregroundStyle(color)
                .lineLimit(1)
                .padding(.horizontal, px(12))
            } else {
              Image(systemName: "plus")
                .font(.system(size: px(13), weight: .medium))
                .foregroundStyle(color)
                .frame(width: px(Self.height))
            }
          } action: {
            GroupsDialog.present(store: store, overlay: overlay)
          }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { contentWidth = $0 }
      }
      .scrollIndicators(.never)
      .frame(maxWidth: contentWidth)
      .frame(height: px(Self.height))
    }

    /// 押したものに絞る。絞っているものを押したら外す。
    private func toggle(_ groupId: String) {
      let current = store.liveGroupFilter(shell.groupFilter)
      shell.setGroupFilter(current == groupId ? nil : groupId)
    }
  }

  /// 🔖・グループ・＋ の 1 つ。中身は文字色を受け取って描く(絞っている間は白)。
  private struct FilterPill<Content: View>: View {
    let isOn: Bool
    /// ヒントと読み上げの名前。
    let label: String
    @ViewBuilder let content: (_ isOn: Bool, _ color: Color) -> Content
    let action: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    var body: some View {
      content(isOn, isOn ? Color.white : colors.textAlpha(isHovered ? 75 : 55))
        .frame(height: px(GroupFilterBar.height))
        .modifier(Surface(isOn: isOn, isHovered: isHovered))
        .hoverTap($isHovered, in: Capsule(), action: action)
        .pointerStyle(.link)
        .help(Text(verbatim: label))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
  }

  /// 地。macOS 26 以降はツールバーのほかの部品と同じ Liquid Glass にし、絞っているものはアクセント色を付ける。
  /// それより前は、切っているものは線だけ、絞っているものはアクセント色の塗り。
  private struct Surface: ViewModifier {
    let isOn: Bool
    let isHovered: Bool

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    func body(content: Content) -> some View {
      if #available(macOS 26, iOS 26, *) {
        content.glassEffect(isOn ? .regular.tint(colors.accent).interactive() : .regular.interactive(), in: .capsule)
      } else {
        content
          .background {
            if isOn { Capsule().fill(isHovered ? colors.accentHover : colors.accent) }
          }
          .overlay(Capsule().strokeBorder(isOn ? Color.clear : colors.borderAlpha(isHovered ? 30 : 18), lineWidth: px(1)))
      }
    }
  }
#endif

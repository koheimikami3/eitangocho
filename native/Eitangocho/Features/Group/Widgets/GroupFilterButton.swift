#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版の全単語の絞り込み(ツールバーの並び替えのボタンの左。iOS の MobileGroupFilterButton と同じ役割)。
  /// 押すとメニューで「すべての単語 / ブックマーク / 各グループ」から選び、末尾の「グループを編集…」でグループの編集ダイアログを開く。
  ///
  /// 絞っていない間とブックマークで絞っている間は 🔖 だけの丸(iOS と同じ)、利用者のグループで絞っている間は
  /// どのグループかが見えるようグループ名のカプセルにする。高さは並び替えのボタンと揃える。
  /// 切っているときは控えめな形にし、絞っている間はアクセント色を付けて絞り込み中だと分かるようにする(地の描き方は Surface)。
  struct GroupFilterButton: View {
    let shell: MainShellModel
    let store: WordStore

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.appOverlay) private var overlay
    @State private var isHovered = false
    @State private var frame = CGRect.zero

    /// 丸の直径(並び替えのボタンの高さと同じ。macOS 26 以降はツールバーのガラスの部品の高さ)。
    private static var diameter: CGFloat {
      if #available(macOS 26, iOS 26, *) { AppDimensions.toolbarControlHeight } else { 32 }
    }

    var body: some View {
      let current = store.liveGroupFilter(shell.groupFilter)
      let isOn = current != nil
      let foreground = isOn ? Color.white : colors.textAlpha(isHovered ? 75 : 55)
      Group {
        if let group = store.groups.first(where: { $0.id == current }) {
          HStack(spacing: px(6)) {
            Image(systemName: "folder.fill").font(.system(size: px(12), weight: .medium))
            AppText(group.name, style: AppTextStyle(size: 13, weight: .w600)).lineLimit(1)
          }
          .foregroundStyle(foreground)
          .padding(.horizontal, px(12))
          .frame(height: px(Self.diameter))
        } else {
          BookmarkIcon(filled: isOn, color: foreground, height: px(16))
            .frame(width: px(Self.diameter), height: px(Self.diameter))
        }
      }
      .modifier(Surface(isOn: isOn, isHovered: isHovered))
      .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0 }
      .hoverTap($isHovered, in: Capsule()) { showMenu(current) }
      .pointerStyle(.link)
      .help(Text(.bookmarksFilter))
      .accessibilityLabel(Text(.bookmarksFilter))
      .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// ボタンの左下(4 下げた位置)にメニューを出す。並び替えのメニュー(WordSortButton)と同じ出し方。
    private func showMenu(_ current: String?) {
      var items = [
        AppOverlay.MenuItem(label: String(localized: .groupFilterAll), checked: current == nil) { shell.setGroupFilter(nil) },
        AppOverlay.MenuItem(label: String(localized: .quizSourceBookmarks), checked: current == WordGroup.bookmarkID) {
          shell.setGroupFilter(WordGroup.bookmarkID)
        },
      ]
      if !store.groups.isEmpty {
        items.append(.divider)
        for group in store.groups {
          items.append(AppOverlay.MenuItem(label: group.name, checked: current == group.id) { shell.setGroupFilter(group.id) })
        }
      }
      items.append(.divider)
      items.append(
        AppOverlay.MenuItem(label: String(localized: .editGroupsEllipsis)) { [store, overlay] in
          GroupsDialog.present(store: store, overlay: overlay)
        })
      overlay?.showMenu(at: CGPoint(x: frame.minX, y: frame.maxY + px(4)), items: items, minWidth: 180)
    }

    /// 地。macOS 26 以降はツールバーのほかの部品と同じ Liquid Glass にし、絞っているときはアクセント色を付ける。
    /// それより前は、切っているときは線だけ、絞っているときはアクセント色の塗り。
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
  }
#endif

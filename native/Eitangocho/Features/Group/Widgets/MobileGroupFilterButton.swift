#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版の全単語の絞り込み(並び替えの行の左)。押すと OS 標準のメニューで「すべての単語 / ブックマーク / 各グループ」から選び、
  /// 末尾の「グループを編集…」でグループの編集シートを開く。
  ///
  /// 絞っていない間と、ブックマークで絞っている間は 🔖 だけの丸(2026-11-08 のユーザー判断のまま。行の幅を件数や並び替えに回す)。
  /// 利用者のグループで絞っている間は、どのグループかが見えるよう、丸の代わりにグループ名のカプセルにする。
  /// 絞っている間はアクセント色を付けたガラス(右下の ＋ と同じ)にし、絞り込み中だと分かるようにする。
  /// ヘッダ右上の 🔍・⚙ と同じガラスにする(並び替えのガラスのカプセルと揃える)。
  struct MobileGroupFilterButton: View {
    let shell: MainShellModel
    let store: WordStore
    let onEditGroups: () -> Void

    @Environment(\.palette) private var palette

    /// 丸の直径。並び替えのカプセルと同じ高さにする。
    static let diameter: CGFloat = 36

    var body: some View {
      let current = store.liveGroupFilter(shell.groupFilter)
      Menu {
        // 並び替えのメニューと同じく、選んでいるものはメニュー標準のチェック(Toggle)で示す。
        Section {
          Toggle(isOn: isSelected(nil)) { Text(.groupFilterAll) }
          Toggle(isOn: isSelected(WordGroup.bookmarkID)) { Text(.quizSourceBookmarks) }
        }
        if !store.groups.isEmpty {
          Section {
            ForEach(store.groups) { group in
              Toggle(isOn: isSelected(group.id)) { Text(verbatim: group.name) }
            }
          }
        }
        Section {
          Button(action: onEditGroups) { Text(.editGroupsEllipsis) }
        }
      } label: {
        label(current)
      }
      .accessibilityLabel(Text(.bookmarksFilter))
      .accessibilityAddTraits(current != nil ? .isSelected : [])
    }

    @ViewBuilder
    private func label(_ current: String?) -> some View {
      let isOn = current != nil
      let foreground = isOn ? Color.white : palette.text
      let group = store.groups.first { $0.id == current }
      let content = Group {
        if let group {
          HStack(spacing: 6) {
            Image(systemName: "folder.fill").font(.system(size: 12, weight: .medium))
            AppText(group.name, style: AppTextStyle(size: 12, weight: .w700)).lineLimit(1)
          }
          .foregroundStyle(foreground)
          .padding(.horizontal, 14)
          .frame(height: Self.diameter)
        } else {
          BookmarkIcon(filled: isOn, color: foreground, height: 16)
            .frame(width: Self.diameter, height: Self.diameter)
        }
      }
      .contentShape(Capsule())
      if #available(iOS 26, *) {
        content.glassEffect(isOn ? .regular.tint(palette.accent).interactive() : .regular.interactive(), in: .capsule)
      } else if isOn {
        content
          .background(Capsule().fill(palette.buttonFill))
          .appShadows(palette.buttonShadow, in: Capsule(), scale: 1)
      } else {
        content
          .background(Capsule().fill(palette.surface))
          .appShadows(palette.elevation, in: Capsule(), scale: 1)
      }
    }

    /// その絞り込みを選んでいるか。選んだら切り替える(選んでいるものを押し直しても外れない)。
    private func isSelected(_ groupId: String?) -> Binding<Bool> {
      Binding(
        get: { store.liveGroupFilter(shell.groupFilter) == groupId },
        set: { _ in shell.setGroupFilter(groupId) })
    }
  }
#endif

#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版のグループの編集ダイアログ(全単語の絞り込みのメニューの「グループを編集…」から開く。iOS の MobileGroupsSheet)。
  ///
  /// 行に名前と語数を並べ、押すと名前の変更・削除のダイアログ(GroupNameDialog)を出す。
  /// ブックマークは消せない決まったグループなので並べない。
  struct GroupsDialog: View {
    let store: WordStore
    let dismiss: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.appOverlay) private var overlay
    @Environment(\.purchase) private var purchase
    @Environment(\.analytics) private var analytics

    var body: some View {
      AppDialogSurface(cornerRadius: 14) {
        VStack(alignment: .leading, spacing: 0) {
          AppText(.groupsTitle, style: AppTextStyle(size: 19, weight: .w700))
            .foregroundStyle(colors.textPrimary)
          Spacer().frame(height: px(14))
          if store.groups.isEmpty {
            AppText(.groupsEmpty, style: AppTextStyle(size: 12, height: 1.6))
              .foregroundStyle(colors.textSecondary)
          } else {
            ScrollView {
              VStack(spacing: 0) {
                ForEach(store.groups) { group in
                  GroupRow(
                    name: group.name, count: WordListing.inGroup(store.words, group.id).count
                  ) {
                    GroupNameDialog.present(store: store, group: group, overlay: overlay)
                  }
                }
              }
            }
            .frame(maxHeight: px(320))
            .fixedSize(horizontal: false, vertical: true)
            // 行の文字の左端を見出しに揃える(ホバーの地だけが外へ出る)。
            .padding(.horizontal, px(-10))
          }
          Spacer().frame(height: px(18))
          HStack(spacing: px(10)) {
            AppFilledButton(label: "＋ " + String(localized: .newGroup)) {
              GroupNameDialog.presentCreate(store: store, screen: .groups, purchase: purchase, overlay: overlay)
            }
            Spacer(minLength: 0)
            AppOutlinedButton(label: String(localized: .close), action: dismiss)
          }
        }
        .frame(width: px(380))
        .padding(px(24))
      }
      .onAppear { analytics.logScreenView("groups") }
    }

    @MainActor
    static func present(store: WordStore, overlay: AppOverlay?) {
      overlay?.present { dismiss in
        GroupsDialog(store: store, dismiss: dismiss)
      }
    }
  }

  /// グループの 1 行(名前・語数・›)。ホバーで地を付ける。
  private struct GroupRow: View {
    let name: String
    let count: Int
    let action: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    var body: some View {
      HStack(spacing: px(8)) {
        AppText(name, style: AppTextStyle(size: 14))
          .foregroundStyle(colors.textPrimary)
          .lineLimit(1)
        Spacer(minLength: px(8))
        AppText(.wordCount(count), style: AppTextStyle(size: 12))
          .foregroundStyle(colors.textSecondary)
        SettingsChevron()
      }
      .padding(.horizontal, px(10))
      .padding(.vertical, px(9))
      .background(RoundedRectangle(cornerRadius: px(7)).fill(isHovered ? colors.materialHover : .clear))
      .hoverTap($isHovered, in: RoundedRectangle(cornerRadius: px(7)), action: action)
      .pointerStyle(.link)
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(.isButton)
    }
  }
#endif

#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版のグループの編集シート(全単語の絞り込みのメニューの「グループを編集…」から開く)。
  ///
  /// 行は設定と同じ角丸のカードに並べ(地も設定のシートと同じ薄いグレー)、押すと名前の変更・削除のアラートを出す。
  /// ブックマークは消せない決まったグループなので並べない。
  struct MobileGroupsSheet: View {
    let store: WordStore
    let dismiss: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.purchase) private var purchase
    @Environment(\.appOverlay) private var overlay
    @Environment(\.mobileSheetLayout) private var sheetLayout

    var body: some View {
      MobileSheet(
        title: String(localized: .groupsTitle), leftLabel: String(localized: .close), onLeft: dismiss,
        scrollableBody: false, headerBackground: palette.background
      ) {
        ScrollView {
          VStack(alignment: .leading, spacing: 8) {
            if store.groups.isEmpty {
              MobileSettingsCaption(text: String(localized: .groupsEmpty))
                .padding(.bottom, 8)
            } else {
              MobileSettingsSection(title: nil) {
                ForEach(store.groups) { group in
                  MobileSettingsLinkRow(
                    label: group.name,
                    value: String(localized: .wordCount(WordListing.inGroup(store.words, group.id).count))
                  ) {
                    MobileGroupNameDialog.present(
                      store: store, group: group,
                      onDeleteRequested: { MobileGroupNameDialog.confirmDelete(group, store: store) })
                  }
                }
              }
              .padding(.bottom, 8)
            }
            MobileSoftButton(
              label: "＋ " + String(localized: .newGroup), color: palette.accent, background: palette.accentSoftButton
            ) {
              MobileGroupNameDialog.presentCreate(store: store, purchase: purchase, overlay: overlay)
            }
          }
          .padding(
            EdgeInsets(top: 14, leading: 18, bottom: 40 + sheetLayout.bottomSafeArea, trailing: 18))
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
      }
    }
  }
#endif

#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版のグループの編集シート(全単語の絞り込みのメニューの「グループを編集…」から開く)。
  ///
  /// 行は設定と同じ角丸のカードに並べ(地も設定のシートと同じ薄いグレー)、押すと名前の変更・削除のメニューを出す(MobileGroupRow)。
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
                  MobileGroupRow(
                    group: group, wordCount: WordListing.inGroup(store.words, group.id).count,
                    onRename: { MobileGroupNameDialog.present(store: store, group: group) },
                    onDelete: { MobileGroupNameDialog.confirmDelete(group, store: store) })
                }
              }
              .padding(.bottom, 8)
            }
            // この画面の唯一の操作なので、主な操作の濃い青で塗る(薄い青は濃い青の隣に並ぶ控えの操作に使う)。
            MobileFilledButton(label: "＋ " + String(localized: .newGroup), expands: true) {
              MobileGroupNameDialog.presentCreate(store: store, screen: .groups, purchase: purchase, overlay: overlay)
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

#if os(iOS)
  import SwiftUI

  /// iOS 版の設定画面の Pro の欄。設定のトップの先頭に置く。
  ///
  /// 未購入のときは 1 行だけにし、押すと Pro 版の案内(MobileProOfferSheet)を出す。機能の一覧と購入ボタンを
  /// 欄の中に並べると、設定を開くたびに画面の半分を占めてしまうため。購入後は 1 行のお礼(MobileProPurchasedRow)。
  /// 欄の上の「Pro」の見出しは置かない(行の見出しで分かるため)。課金を扱えない環境では、呼び出し側が欄ごと出さない。
  struct MobileProSection: View {
    let purchase: PurchaseModel

    @Environment(\.palette) private var palette
    @Environment(\.appOverlay) private var overlay

    var body: some View {
      MobileSettingsSection(title: nil) {
        if purchase.proUnlocked {
          MobileProPurchasedRow()
        } else {
          MobilePressable(
            style: .row,
            action: { MobileProOfferSheet.present(purchase: purchase, source: .settings, overlay: overlay) }
          ) { pressed in
            HStack(spacing: 8) {
              ProSettingsLabel()
              Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(palette.textAlpha(30))
                .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(pressed ? palette.pressBackground : .clear)
          }
        }
      }
    }
  }
#endif

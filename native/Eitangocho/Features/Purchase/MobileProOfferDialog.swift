#if os(iOS)
  import SwiftUI

  /// Pro 版の案内のダイアログ。中身は設定画面の Pro の欄(MobileProOffer)と同じで、
  /// 一番下だけ「購入を復元」の代わりに「閉じる」を置く。
  ///
  /// 出すのは、鍵の付いたもの(テーマカラー・クイズの項目・グループの作成)を押したときと、登録単語数が一定を超えた人の
  /// 登録の直後に 1 回だけ(`.proPrompt`。ProPrompter)。どちらもすぐ購入の画面を出すと驚かせるので、
  /// 一度ここで買うかどうかを選ばせる。押した機能だけでなくほかの機能も同じ買い物で手に入ることを伝えるため、
  /// 押した機能の説明(`highlight`)の下に Pro の欄の一覧をそのまま見せる。買えたら閉じる。
  struct MobileProOfferDialog: View {
    let purchase: PurchaseModel
    /// 計測用(どこで出した案内から購入を始めたか)。
    let source: ProPurchaseSource
    /// 鍵を押した機能(登録単語数の案内では nil)。
    let highlight: ProHighlight?
    let dismiss: () -> Void

    var body: some View {
      AppDialogSurface(cornerRadius: 14, horizontalInset: 20) {
        MobileProOffer(purchase: purchase, source: source, highlight: highlight, onClose: dismiss)
          // Pro の欄の余白(上 14・左右 14・下は「閉じる」の 10 + 2)はカードの中の詰めた値なので、ダイアログでは
          // 足して上 24・左右 22・下 18 にする(削除の確認と ATT の案内の間くらい)。
          .padding(EdgeInsets(top: 10, leading: 8, bottom: 6, trailing: 8))
          // 説明と一覧の折り返しを減らすため、画面の左右を 20 だけ空けて広く使う。
          // 大きい画面で間延びしないよう、400 で止める。
          .frame(maxWidth: 400)
      }
      .onChange(of: purchase.proUnlocked) { _, unlocked in
        if unlocked { dismiss() }
      }
    }

    /// 出す。幕は削除の確認ダイアログと同じ。
    @MainActor
    static func present(
      purchase: PurchaseModel, source: ProPurchaseSource, highlight: ProHighlight? = nil, overlay: AppOverlay?
    ) {
      overlay?.present(barrier: Color(argb: 0x6614_1923)) { dismiss in
        MobileProOfferDialog(purchase: purchase, source: source, highlight: highlight, dismiss: dismiss)
      }
    }
  }
#endif

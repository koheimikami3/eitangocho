#if os(iOS)
  import SwiftUI

  /// Pro 版の案内のシート。上から、押した機能の絵・見出し・手に入るものの一覧・購入ボタンの順に並べる。
  ///
  /// 出すのは、設定の Pro の欄を押したとき、鍵の付いたもの(テーマカラー・クイズの項目・グループの作成)を押したときと、登録単語数が一定を超えた人の
  /// 登録の直後に 1 回だけ(`.proPrompt`)、更新した人の起動直後に 1 回だけ(`.launchPrompt`。どちらも ProPrompter)。すぐ購入の画面を出すと驚かせるので、
  /// 一度ここで買うかどうかを選ばせる。文字の一覧だけのダイアログでは購入ボタンまで進む人が少なかったので、
  /// 絵のあるシートにした。購入ボタンは下に固定し、小さい画面や長い訳では上の中身だけをスクロールさせる。
  /// 買えたら閉じる。設定の Pro の欄からも同じシートを開くので、「購入を復元」もここに置く
  /// (ボタンの周りに並べると込み入るので、右上に離す)。
  ///
  /// 設定のシートの中(テーマカラー)からも出すので、一度に 1 枚の `presentSheet` ではなくダイアログの層に重ねる。
  /// 高さはどこから開いても設定のシート(上まで伸ばすシート)と同じにする。開く場所で高さが変わると別のものに見え、
  /// 下にシートがあるときに低いと、後ろの上端が覗いて 2 枚重なって見えるため。
  struct MobileProOfferSheet: View {
    let purchase: PurchaseModel
    /// 計測用(どこで出した案内から購入を始めたか)。
    let source: ProPurchaseSource
    /// 鍵を押した機能(設定から開いたときと登録単語数の案内では nil)。
    let highlight: ProHighlight?
    let dismiss: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.mobileSheetLayout) private var layout
    @Environment(\.scenePhase) private var scenePhase
    @State private var dragOffset: CGFloat = 0

    /// 払って閉じたとみなす速さ(ほかのシートと同じ)。
    private static let flingVelocity: CGFloat = 700

    /// ステータスバーとの間(MobileSheet の上まで伸ばすシートと同じ)。
    private static let topGap: CGFloat = 10

    private var sheetHeight: CGFloat { layout.availableHeight - layout.topSafeArea - Self.topGap }

    var body: some View {
      let shape = UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18)
      VStack(spacing: 0) {
        hero
        ScrollView {
          details
        }
        .scrollBounceBehavior(.basedOnSize)
        footer
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(palette.dialogSurface)
      .clipShape(shape)
      .overlay { shape.strokeBorder(palette.overlayOutline, lineWidth: 0.5).padding(.bottom, -1).allowsHitTesting(false) }
      // 出入りの動きの途中で中身の寸法が決まっても、中身だけ先に置かれず、シートと一緒に動くようにする。
      .geometryGroup()
      .offset(y: dragOffset)
      .padding(.top, layout.topSafeArea + Self.topGap)
      .task(id: scenePhase) {
        if scenePhase == .active { await purchase.reloadPriceIfNeeded() }
      }
      .onChange(of: purchase.proUnlocked) { _, unlocked in
        if unlocked { dismiss() }
      }
    }

    /// 項目の間の空き。余った高さは、ここと絵に配る(下にまとめて空くと、購入ボタンだけ離れて見える)。
    /// 広げる量はシートの高さから決める(中身を測って決めると、出てくる動きの途中で並びが変わる)。
    /// 基準は iPhone 18 Pro のシート(802pt)で、見出しの下に説明や小見出しがあるほど狭くする。
    private var rowGap: CGFloat {
      let base: CGFloat = highlight == nil ? 26 : highlight?.detail == nil ? 22 : 16
      return min(max(base + (sheetHeight - 802) / 6, 10), 34)
    }

    /// 上の絵の高さ。
    private var heroHeight: CGFloat { min(max(256 + (sheetHeight - 802) * 0.3, 220), 280) }

    /// 上の絵。閉じるボタンを重ね、下へ引くと閉じる。
    private var hero: some View {
      ProHero(highlight: highlight)
        // 左上の閉じるボタンが絵に重ならないよう、絵は下へ寄せる。
        .padding(.top, 44)
        .background(palette.accentSoft)
        .frame(height: heroHeight)
        .overlay(alignment: .top) {
          Capsule().fill(palette.borderAlpha(18)).frame(width: 36, height: 5).padding(.top, 7)
        }
        .overlay(alignment: .topLeading) {
          MobileGlassCircleButton(systemName: "xmark", accessibilityLabel: String(localized: .close), action: dismiss)
            .padding(.leading, 16)
            .padding(.top, 14)
        }
        .overlay(alignment: .topTrailing) {
          MobileProRestoreLink(purchase: purchase)
            .fixedSize()
            .padding(.trailing, 18)
            .padding(.top, 14)
        }
        // 区切らないと、絵の全体が「閉じる」のボタンとして読み上げられる。
        .accessibilityElement(children: .contain)
        .contentShape(Rectangle())
        .gesture(
          DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .onChanged { dragOffset = max($0.translation.height, 0) }
            .onEnded { value in
              if value.velocity.height > Self.flingVelocity || value.translation.height > 200 {
                dismiss()
              } else {
                withAnimation(AppOverlay.sheetEnter) { dragOffset = 0 }
              }
            })
    }

    private var details: some View {
      VStack(alignment: .leading, spacing: 0) {
        AppText(highlight?.title ?? .proUpgradeTitle, style: AppTextStyle(size: 23, weight: .w700))
          .foregroundStyle(palette.text)
          .accessibilityAddTraits(.isHeader)
        if let detail = highlight?.detail {
          AppText(detail, style: AppTextStyle(size: 14, height: 1.5))
            .foregroundStyle(palette.textAlpha(70))
            .padding(.top, 6)
        }
        if highlight != nil {
          AppText(.proUpgradeTitle, style: AppTextStyle(size: 13, weight: .w700))
            .foregroundStyle(palette.textAlpha(60))
            .padding(.top, rowGap + 10)
        }
        VStack(spacing: rowGap) {
          ForEach(ProFeature.list(first: highlight?.feature), id: \.self) { ProOfferFeatureRow(feature: $0) }
          // 機能が増えることだけを伝え、この買い切りに含めるとは約束しない(将来の別売りの余地を残す)。
          ProOfferFeatureRow(feature: nil)
        }
        .padding(.top, highlight == nil ? rowGap + 6 : max(rowGap - 6, 10))
      }
      .multilineTextAlignment(.leading)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(EdgeInsets(top: 20, leading: 22, bottom: 16, trailing: 22))
    }

    private var footer: some View {
      VStack(spacing: 0) {
        // 購入の失敗は、一時的に吹き出しを置き換えて出す。
        if purchase.purchaseFailed {
          AppText(.purchaseFailed, style: AppTextStyle(size: 13)).foregroundStyle(palette.danger)
        } else {
          ProCoffeeBubble()
        }
        Spacer().frame(height: 8)
        MobileProPurchaseButton(
          priceText: purchase.priceText, busy: purchase.purchasing || purchase.loadingPrice,
          // 価格が引けていない = 商品を取得できていないので押させない。
          action: purchase.priceText == nil ? nil : { Task { await purchase.buy(source: source) } })
      }
      .multilineTextAlignment(.center)
      .padding(EdgeInsets(top: 6, leading: 22, bottom: max(layout.bottomSafeArea, 12) + 8, trailing: 22))
    }

    /// 出す。
    @MainActor
    static func present(
      purchase: PurchaseModel, source: ProPurchaseSource, highlight: ProHighlight? = nil, overlay: AppOverlay?
    ) {
      guard let overlay else { return }
      purchase.offerShown(source: source)
      overlay.present(fromBottom: true) { dismiss in
        MobileProOfferSheet(purchase: purchase, source: source, highlight: highlight, dismiss: dismiss)
      }
    }
  }
#endif

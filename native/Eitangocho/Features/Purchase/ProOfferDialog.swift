#if os(macOS)
  import SwiftUI

  /// macOS 版の設定画面の Pro の欄(2.18.0)。設定の先頭に置く。iOS の MobileProSection と同じく、
  /// 未購入のときは 1 行だけにして、押すと Pro 版の案内(ProOfferDialog)を出す。購入後は 1 行のお礼(ProPurchasedRow)。
  /// 課金を扱えない環境では、呼び出し側が欄ごと出さない。
  struct ProSection: View {
    let purchase: PurchaseModel

    @Environment(\.appOverlay) private var overlay
    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    var body: some View {
      SettingsCard {
        if purchase.proUnlocked {
          ProPurchasedRow()
        } else {
          HStack(spacing: px(8)) {
            ProSettingsLabel()
            SettingsChevron()
          }
          .padding(px(14))
          .background(isHovered ? colors.rowHoverBackground : .clear)
          .hoverTap($isHovered, in: Rectangle()) {
            ProOfferDialog.present(purchase: purchase, source: .settings, highlight: nil, overlay: overlay)
          }
          .pointerStyle(.link)
          .accessibilityElement(children: .combine)
          .accessibilityAddTraits(.isButton)
        }
      }
    }
  }

  /// Pro 版の案内のダイアログ(iOS の MobileProOfferSheet と同じ中身。Mac は下から出すシートにしない)。設定の Pro の欄・鍵付きのテーマカラー・クイズの鍵付きの項目を
  /// 押したときに出し、押してすぐ購入の画面を出して驚かせないよう、一度ここで買うかを選ばせる。買えたら閉じる。
  struct ProOfferDialog: View {
    let purchase: PurchaseModel
    /// 計測用(どこで出した案内から購入を始めたか)。
    let source: ProPurchaseSource
    /// 鍵を押した機能(設定から開いたときは nil)。
    let highlight: ProHighlight?
    let dismiss: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.uiScale) private var px

    var body: some View {
      AppDialogSurface(cornerRadius: 14) {
        // 縦に積むと小さいウィンドウに収まらないので、絵を左に置いて横長にする。
        HStack(spacing: 0) {
          ProHero(highlight: highlight)
            .frame(width: px(230))
            .frame(maxHeight: .infinity)
            .background(colors.accentSoft)
            .clipped()
          VStack(spacing: 0) {
            details
            footer
          }
          .frame(width: px(340))
        }
        .fixedSize(horizontal: false, vertical: true)
      }
      .task(id: scenePhase) {
        if scenePhase == .active { await purchase.reloadPriceIfNeeded() }
      }
      .onChange(of: purchase.proUnlocked) { _, unlocked in
        if unlocked { dismiss() }
      }
    }

    private var details: some View {
      VStack(alignment: .leading, spacing: 0) {
        AppText(highlight?.title ?? .proUpgradeTitle, style: AppTextStyle(size: 20, weight: .w700))
          .foregroundStyle(colors.textPrimary)
          .accessibilityAddTraits(.isHeader)
        if let detail = highlight?.detail {
          AppText(detail, style: AppTextStyle(size: 13, height: 1.5))
            .foregroundStyle(colors.textAlpha(70))
            .padding(.top, px(5))
        }
        if highlight != nil {
          AppText(.proUpgradeTitle, style: AppTextStyle(size: 12, weight: .w700))
            .foregroundStyle(colors.textSecondary)
            .padding(.top, px(16))
        }
        VStack(spacing: px(8)) {
          ForEach(ProFeature.list(first: highlight?.feature), id: \.self) { ProOfferFeatureRow(feature: $0) }
          ProOfferFeatureRow(feature: nil)
        }
        .padding(.top, px(10))
      }
      .multilineTextAlignment(.leading)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(EdgeInsets(top: px(18), leading: px(22), bottom: px(16), trailing: px(22)))
    }

    private var footer: some View {
      VStack(spacing: 0) {
        // 購入の失敗は、一時的に吹き出しを置き換えて出す。
        if purchase.purchaseFailed {
          AppText(.purchaseFailed, style: AppTextStyle(size: 12)).foregroundStyle(colors.danger)
        } else {
          ProCoffeeBubble()
        }
        Spacer().frame(height: px(7))
        ProPurchaseButton(
          priceText: purchase.priceText, busy: purchase.purchasing || purchase.loadingPrice,
          // 価格が引けていない = 商品を取得できていないので押させない。
          action: purchase.priceText == nil ? nil : { Task { await purchase.buy(source: source) } })
        Spacer().frame(height: px(6))
        HStack(spacing: px(8)) {
          ProRestoreLink(purchase: purchase)
          ProTextLink(label: String(localized: .close), color: colors.accentOnSoft, action: dismiss)
        }
      }
      .multilineTextAlignment(.center)
      .padding(EdgeInsets(top: 0, leading: px(22), bottom: px(8), trailing: px(22)))
    }

    /// 出す。課金を扱えない環境(SDK キーが未設定・初期化の失敗)では買えないので出さない。
    @MainActor
    static func present(
      purchase: PurchaseModel?, source: ProPurchaseSource, highlight: ProHighlight?, overlay: AppOverlay?
    ) {
      guard let purchase, purchase.available, let overlay else { return }
      purchase.offerShown(source: source)
      overlay.present { dismiss in
        ProOfferDialog(purchase: purchase, source: source, highlight: highlight, dismiss: dismiss)
      }
    }
  }

  /// Pro の欄の購入後の 1 行(「Pro 版」+ お礼 + 押せない「購入済み」)。iOS の MobileProPurchasedRow と同じ。
  private struct ProPurchasedRow: View {
    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      HStack(spacing: px(8)) {
        VStack(alignment: .leading, spacing: px(3)) {
          AppText(.proPurchasedTitle, style: AppTextStyle(size: 14, weight: .w700))
            .foregroundStyle(colors.textPrimary)
          AppText(.proPurchasedThanks, style: AppTextStyle(size: 12))
            .foregroundStyle(colors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        AppText(.purchased, style: AppTextStyle(size: 13, weight: .w600))
          .foregroundStyle(colors.disabledButtonForeground)
          .padding(.horizontal, px(12))
          .padding(.vertical, px(7))
          .background(RoundedRectangle(cornerRadius: px(8)).fill(colors.disabledButton))
      }
      .padding(.horizontal, px(14))
      .padding(.vertical, px(12))
    }
  }

  /// 手に入るものの 1 行。今使える機能はチェック、予定の行は灰色の「+」と薄めの文字で見分ける(iOS と同じ)。
  /// 印は丸で囲まない(塗った丸が並ぶと購入ボタンより目立つため)。
  private struct ProFeatureRow: View {
    let label: String
    let upcoming: Bool

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      HStack(spacing: px(7)) {
        Image(systemName: upcoming ? "plus" : "checkmark")
          .font(.system(size: px(10), weight: .bold))
          .foregroundStyle(upcoming ? colors.textAlpha(45) : colors.accentOnSoft)
          .frame(width: px(14))
          .accessibilityHidden(true)
        AppText(label, style: AppTextStyle(size: 13))
          .foregroundStyle(upcoming ? colors.textSecondary : colors.textPrimary)
      }
    }
  }

  /// 幅いっぱいの購入ボタン(「買い切り ¥300 で購入」→ 処理中)。価格を引けなければグレーで押せない。
  private struct ProPurchaseButton: View {
    let priceText: String?
    /// 購入の処理中・価格の取得中(どちらも文字の代わりにインジケータを出す)。
    let busy: Bool
    let action: (() -> Void)?

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    var body: some View {
      let enabled = !busy && action != nil
      // 押せる間と処理中・取得中はアクセント色のまま。価格を引けずに押せないときだけグレーに落とす。
      let filled = enabled || busy
      let shape = RoundedRectangle(cornerRadius: px(12))
      let title = priceText.map { LocalizedStringResource.buyOneTime($0) } ?? .priceUnavailable
      // 処理中もボタンの高さを変えないよう、文字を見えないまま残してインジケータを重ねる。
      ZStack {
        AppText(title, style: AppTextStyle(size: 14, weight: .w600, height: 1.4))
          .foregroundStyle(filled ? .white : colors.disabledButtonForeground)
          .opacity(busy ? 0 : 1)
        if busy {
          BouncingDots(color: .white)
        }
      }
      .frame(maxWidth: .infinity)
      .padding(.vertical, px(11))
      .background {
        if filled {
          shape.fill(
            LinearGradient(
              colors: isHovered && enabled ? colors.buttonGradientHover : colors.buttonGradient,
              startPoint: .top, endPoint: .bottom))
        } else {
          shape.fill(colors.disabledButton)
        }
      }
      .appShadows(filled ? colors.buttonShadow : [], in: shape, scale: px.factor)
      .hoverTap($isHovered, in: shape) { if enabled { action?() } }
      .pointerStyle(enabled ? .link : nil)
      .accessibilityAddTraits(.isButton)
    }
  }

  /// 購入ボタンの下の「購入を復元」。復元の状況(確認中…・復元しました など)は、しばらく文字を置き換えて出す。
  private struct ProRestoreLink: View {
    let purchase: PurchaseModel

    @Environment(\.colors) private var colors

    var body: some View {
      if let status = purchase.restoreStatus {
        ProTextLink(label: Self.label(status), color: colors.textSecondary, action: nil)
      } else {
        ProTextLink(
          label: String(localized: .restorePurchases), color: colors.accentOnSoft,
          action: purchase.restoring ? nil : { Task { await purchase.restore() } })
      }
    }

    private static func label(_ status: RestoreStatus) -> String {
      switch status {
      case .checking: String(localized: .restoreChecking)
      case .restored: String(localized: .restoreDone)
      case .notFound: String(localized: .restoreNotFound)
      case .failed: String(localized: .restoreFailed)
      }
    }
  }

  /// 欄の一番下の文字のリンク(「購入を復元」・ダイアログの「閉じる」)。文字だけでは押しにくいので上下に余白を足す。
  private struct ProTextLink: View {
    let label: String
    let color: Color
    let action: (() -> Void)?

    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    var body: some View {
      AppText(label, style: AppTextStyle(size: 13))
        .foregroundStyle(color)
        .underline(isHovered && action != nil)
        .frame(maxWidth: .infinity)
        .padding(.vertical, px(10))
        .hoverTap($isHovered, in: Rectangle()) { action?() }
        .pointerStyle(action != nil ? .link : nil)
        .accessibilityAddTraits(action != nil ? .isButton : [])
    }
  }
#endif

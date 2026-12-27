#if os(iOS)
  import SwiftUI

  /// 幅いっぱいの購入ボタン(「買い切り ¥300 で購入」→ 処理中)。価格を引けなければグレーで押せない。
  struct MobileProPurchaseButton: View {
    let priceText: String?
    /// 購入の処理中・価格の取得中(どちらも文字の代わりにインジケータを出す)。
    let busy: Bool
    let action: (() -> Void)?

    @Environment(\.palette) private var palette

    var body: some View {
      let enabled = !busy && action != nil
      // 押せる間と処理中・取得中はアクセント色のまま。価格を引けずに押せないときだけグレーに落とす。
      let filled = enabled || busy
      let style = AppTextStyle(size: 15, weight: .w600)
      let title = priceText.map { LocalizedStringResource.buyOneTime($0) } ?? .priceUnavailable
      MobilePressable(action: enabled ? action : nil) {
        let shape = RoundedRectangle(cornerRadius: 12)
        // 処理中もボタンの高さを変えないよう、文字を見えないまま残してインジケータを重ねる。
        ZStack {
          AppText(title, style: style)
            .foregroundStyle(filled ? .white : palette.disabledButtonForeground)
            .opacity(busy ? 0 : 1)
          if busy {
            // App Store のダイアログが出るまでの待ちを埋める。
            // 青い地の上で見えるよう白にする。
            MobileSpinner.small(color: .white)
          }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background {
          if filled {
            shape.fill(palette.buttonFill)
          } else {
            shape.fill(palette.disabledButton)
          }
        }
        .appShadows(filled ? palette.buttonShadow : [], in: shape, scale: 1)
      }
    }
  }

  /// Pro 版の案内の右上の「購入を復元」の文字リンク(Flutter 版の MobileProRestoreRow)。
  ///
  /// 機種変更・再インストールで購入が消えた人のための導線。復元の状況(確認中…・復元しました など)は、
  /// しばらくリンクの文字を置き換えて出す。
  struct MobileProRestoreLink: View {
    let purchase: PurchaseModel

    @Environment(\.palette) private var palette

    var body: some View {
      MobilePressable(style: .text, action: purchase.restoring ? nil : { Task { await purchase.restore() } }) {
        Group {
          if let status = purchase.restoreStatus {
            AppText(Self.label(status), style: AppTextStyle(size: 13))
              .foregroundStyle(palette.textAlpha(60))
          } else {
            // 13pt の文字でもカード地に対して 4.5:1 を満たす accentOnSoft にする(accent のままだと足りない)。
            AppText(.restorePurchases, style: AppTextStyle(size: 13))
              .foregroundStyle(palette.accentOnSoft)
          }
        }
        .frame(maxWidth: .infinity)
        // 文字だけでは押しにくいので、上下に余白を足してタップ領域を広げる。
        .padding(.vertical, 13)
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
#endif

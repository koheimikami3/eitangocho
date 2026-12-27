#if os(iOS)
  import SwiftUI

  /// ATT のダイアログの直前に出す案内(`TrackingAuthorizer` の `explain`)。
  ///
  /// ボタンは「次へ」だけにし、押したら必ず ATT のダイアログへ進む。案内だけ閉じて ATT を出さずに
  /// 済ませられる作り(「許可しない」「あとで」など)は、App Store の審査で断られることがあるため。
  /// 幕を押しても閉じない。見出しと本文は Pro 版の案内(MobileProOfferSheet)と同じ左揃えにする。
  /// 上の絵は通知・変更点の案内と作りを揃えたもの(決まりは MobileAdArt)。
  struct MobileTrackingPromptDialog: View {
    let onNext: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      AppDialogSurface(cornerRadius: 14) {
        VStack(spacing: 0) {
          DialogArtBand(height: 150) { MobileAdArt() }
          VStack(alignment: .leading, spacing: 0) {
            AppText(.trackingPromptTitle, style: AppTextStyle(size: 19, weight: .w700))
              .foregroundStyle(palette.text)
            AppText(.trackingPromptBody, style: AppTextStyle(size: 14, height: 1.6))
              .foregroundStyle(palette.textAlpha(70))
              .padding(.top, 10)
            MobileFilledButton(label: String(localized: .trackingPromptNext), expands: true, action: onNext)
              .padding(.top, 20)
          }
          .multilineTextAlignment(.leading)
          // 言語によって折り返す見出し・本文が「…」で切れないようにする。
          .fixedSize(horizontal: false, vertical: true)
          .padding(EdgeInsets(top: 20, leading: 22, bottom: 22, trailing: 22))
        }
      }
    }

    /// 出して、「次へ」が押されるまで待つ。
    static func show(overlay: AppOverlay) async {
      await withCheckedContinuation { continuation in
        overlay.present(dismissible: false) { dismiss in
          MobileTrackingPromptDialog {
            dismiss()
            continuation.resume()
          }
        }
      }
    }
  }
#endif

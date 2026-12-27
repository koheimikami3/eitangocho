#if os(iOS)
  import SwiftUI
  import UIKit

  /// 学習のリマインダーの許可を求める前の案内(ReminderPrompter の `ask`)。
  ///
  /// 文体・ボタンは ATT の案内(MobileTrackingPromptDialog)にそろえる。どちらも OS の許可のダイアログの
  /// 前置きで、続けて同じ流れの画面として見せたいため。ボタンは「次へ」だけにし、押したら必ず OS のダイアログへ進む。
  /// 案内だけ閉じて OS のダイアログを出さずに済ませられる作り(「今はしない」など)は、ATT に限らず
  /// 許可の前置きとして審査で断られることがあるため。断りたい人は OS のダイアログで断れる。
  /// 幕を押しても閉じない。
  struct MobileReminderPromptDialog: View {
    let onNext: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      AppDialogSurface(cornerRadius: 14) {
        VStack(spacing: 0) {
          DialogArtBand(height: NotificationArt.bandHeight) { NotificationArt() }
          VStack(alignment: .leading, spacing: 0) {
            AppText(.reminderPromptTitle, style: AppTextStyle(size: 19, weight: .w700))
              .foregroundStyle(palette.text)
            AppText(.reminderPromptBody, style: AppTextStyle(size: 14, height: 1.6))
              .foregroundStyle(palette.textAlpha(70))
              .padding(.top, 10)
            MobileFilledButton(label: String(localized: .reminderPromptNext), expands: true, action: onNext)
              .padding(.top, 20)
          }
          .multilineTextAlignment(.leading)
          // 言語によって折り返す見出し・本文が「…」で切れないようにする。
          .fixedSize(horizontal: false, vertical: true)
          .padding(EdgeInsets(top: 20, leading: 22, bottom: 22, trailing: 22))
        }
      }
    }

    /// 出して、「次へ」が押されるまで待つ。出せたら true。OS のアラート・シートが出ていれば出さずに false。
    static func show(overlay: AppOverlay) async -> Bool {
      // アプリの重ね表示の有無は呼び出し側(overlayCovers)で見る。ここでは UIKit 側の表示だけ見る。
      if UIApplication.shared.topViewController is UIAlertController { return false }
      await withCheckedContinuation { continuation in
        overlay.present(dismissible: false) { dismiss in
          MobileReminderPromptDialog {
            dismiss()
            continuation.resume()
          }
        }
      }
      return true
    }
  }
#endif

#if os(iOS)
  import UIKit

  /// 学習のリマインダーの許可を求める前の案内(ReminderPrompter の `ask`)。OS のアラートで出す。
  ///
  /// 2 択の確認は OS のアラートにそろえている(削除の確認と同じ。iOS 26 以降は自前のダイアログだけが
  /// 前の見た目のまま浮いて見えるため)。ATT の案内と違って「今はしない」を置けるのは、通知の許可は
  /// 先に案内で断っても OS のダイアログの機会が残り、後で設定からオンにできるため。
  enum MobileReminderPromptDialog {
    /// 出して答えを待つ。「通知を受け取る」なら true、「今はしない」なら false。出せなければ nil。
    @MainActor
    static func ask() async -> Bool? {
      // ほかのアラート・OS のシートが出ている間は重ねない。
      guard let presenter = UIApplication.shared.topViewController, !(presenter is UIAlertController) else {
        return nil
      }
      return await withCheckedContinuation { continuation in
        let alert = UIAlertController(
          title: String(localized: .reminderPromptTitle), message: String(localized: .reminderPromptBody),
          preferredStyle: .alert)
        alert.addAction(
          UIAlertAction(title: String(localized: .reminderPromptLater), style: .cancel) { _ in
            continuation.resume(returning: false)
          })
        let accept = UIAlertAction(title: String(localized: .reminderPromptAccept), style: .default) { _ in
          continuation.resume(returning: true)
        }
        alert.addAction(accept)
        alert.preferredAction = accept
        presenter.present(alert, animated: true)
      }
    }
  }
#endif

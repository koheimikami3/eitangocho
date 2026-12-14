import Foundation
import UserNotifications

/// リマインダーの通知を押されたこと・アプリが前面にある間に届いたことを受け取る。
///
/// 押されたときの通知は、OS がアプリを起こした直後に届くことがあるので、delegate はアプリの起動を終える前
/// (AppModel の init)に設定しておく必要がある。
///
/// async の形ではなく完了の関数を受け取る形で書く。async の形は、終わったことを OS に返すのが主スレッドの外になり、
/// iOS は通知を押して開いたときにそこで画面の記録を取ろうとして「Call must be made on main thread」で落ちるため。
final class ReminderNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
  /// リマインダーの通知が押されたときに呼ぶ。引数は何回目の通知か(1 始まり。読めなければ 0)。
  var onOpen: ((Int) -> Void)?

  /// 前面にある間に届いた通知は出さない。リマインダーは開かない日のためのもので、使っている最中に出しても邪魔になるだけ。
  /// Dev ビルドの診断画面から出した確認用の通知だけは、画面を開いたまま見られるよう出す。
  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    var options: UNNotificationPresentationOptions = []
    #if DEBUG
      if notification.request.identifier.hasPrefix(ReminderConfig.debugIdentifierPrefix) {
        options = [.banner, .list, .sound]
      }
    #endif
    completionHandler(options)
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let request = response.notification.request
    let isReminder = request.identifier.hasPrefix(ReminderConfig.identifierPrefix)
    let day = request.content.userInfo[SystemNotificationClient.dayKey] as? Int ?? 0
    // 完了の関数は主スレッドで 1 回呼ぶだけなので、主スレッドへ渡してよい。
    nonisolated(unsafe) let complete = completionHandler
    DispatchQueue.main.async {
      if isReminder { self.onOpen?(day) }
      complete()
    }
  }
}

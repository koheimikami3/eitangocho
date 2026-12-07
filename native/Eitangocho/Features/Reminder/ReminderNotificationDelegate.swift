import Foundation
import UserNotifications

/// リマインダーの通知を押されたこと・アプリが前面にある間に届いたことを受け取る(iOS だけ使う)。
///
/// 押されたときの通知は、OS がアプリを起こした直後に届くことがあるので、delegate はアプリの起動を終える前
/// (AppModel の init)に設定しておく必要がある。
final class ReminderNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
  /// リマインダーの通知が押されたときに呼ぶ。引数は何回目の通知か(1 始まり。読めなければ 0)。
  var onOpen: ((Int) -> Void)?

  /// 前面にある間に届いた通知は出さない。リマインダーは開かない日のためのもので、使っている最中に出しても邪魔になるだけ。
  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    []
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
  ) async {
    let request = response.notification.request
    guard request.identifier.hasPrefix(ReminderConfig.identifierPrefix) else { return }
    let day = request.content.userInfo[SystemNotificationClient.dayKey] as? Int ?? 0
    await MainActor.run { onOpen?(day) }
  }
}

import Foundation
import UserNotifications

/// 通知の許可の状態。OS の細かい区分(仮の許可・一時的な許可)はアプリの判断に効かないので、送れるかどうかにまとめる。
enum NotificationAuthorization: Equatable {
  /// まだ聞いていない(OS のダイアログを出せる)。
  case notDetermined
  /// 拒否された(OS の設定アプリでしか戻せない)。
  case denied
  /// 送れる。
  case authorized
}

/// 予約するリマインダー 1 件。
struct ReminderRequest: Equatable {
  let identifier: String
  /// 何回目の通知か(1 始まり)。押されたときの計測に使う。
  let day: Int
  let fireDate: Date
  let body: String
}

/// 通知の呼び出しを閉じ込める抽象。OS の型が ReminderScheduler より上に漏れないようにする
/// (`TrackingClient` / `ReviewClient` と同じ方針)。テストではフェイクに差し替える。
protocol NotificationClient {
  /// 今の許可の状態。ダイアログは出さない。
  func authorization() async -> NotificationAuthorization

  /// OS の許可のダイアログを出し、許可されたかを返す。すでに答えてあればダイアログは出ずに今の状態が返る。
  func requestAuthorization() async -> Bool

  /// リマインダーを予約する。同じ ID の予約は置き換わる。
  func add(_ request: ReminderRequest) async throws

  /// 予約を消す(まだ届いていないもの)。
  func removePending(identifiers: [String])

  /// 予約中のリマインダー(Dev ビルドの診断画面で時刻を確かめるため)。
  func pendingReminders() async -> [ReminderRequest]
}

/// UserNotifications による実装。
struct SystemNotificationClient: NotificationClient {
  /// 通知の userInfo に入れる、何回目の通知かのキー。押されたときに読む(ReminderNotificationDelegate)。
  nonisolated static let dayKey = "reminderDay"

  private var center: UNUserNotificationCenter { .current() }

  func authorization() async -> NotificationAuthorization {
    switch await center.notificationSettings().authorizationStatus {
    case .notDetermined: .notDetermined
    case .denied: .denied
    case .authorized, .provisional, .ephemeral: .authorized
    @unknown default: .denied
    }
  }

  func requestAuthorization() async -> Bool {
    // 失敗(エラー)は拒否と同じに扱う。どちらでも予約はせず、設定から許可し直せる。
    (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
  }

  func add(_ request: ReminderRequest) async throws {
    // 端末のタイムゾーンでの日時で予約する(旅行先でも「朝 8 時」に届くように)。
    let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: request.fireDate)
    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    try await center.add(
      UNNotificationRequest(identifier: request.identifier, content: Self.content(for: request), trigger: trigger))
  }

  func removePending(identifiers: [String]) {
    center.removePendingNotificationRequests(withIdentifiers: identifiers)
  }

  func pendingReminders() async -> [ReminderRequest] {
    await center.pendingNotificationRequests().compactMap { request in
      guard request.identifier.hasPrefix(ReminderConfig.identifierPrefix),
        let trigger = request.trigger as? UNCalendarNotificationTrigger,
        let fireDate = trigger.nextTriggerDate()
      else { return nil }
      return ReminderRequest(
        identifier: request.identifier, day: request.content.userInfo[Self.dayKey] as? Int ?? 0, fireDate: fireDate,
        body: request.content.body)
    }
    .sorted { $0.fireDate < $1.fireDate }
  }

  private static func content(for request: ReminderRequest) -> UNNotificationContent {
    let content = UNMutableNotificationContent()
    content.body = request.body
    content.sound = .default
    content.userInfo = [dayKey: request.day]
    return content
  }
}

#if DEBUG
  extension SystemNotificationClient {
    /// Dev ビルドの診断画面から、予約中のリマインダーと同じ中身の通知をすぐ出す(翌日まで待たずに見た目と押したときの動きを確かめるため)。
    ///
    /// ID は `ReminderConfig.debugIdentifierPrefix` で始め、予約し直し(ReminderScheduler)で消されず、
    /// 前面にあっても出す(ReminderNotificationDelegate)。押したときの扱いは本物と同じになる(同じ接頭辞の下にあるため)。
    func fireNow(_ reminder: ReminderRequest) async throws {
      // 0 秒は OS が受け付けないので、最小に近い 1 秒後に出す。
      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
      try await center.add(
        UNNotificationRequest(
          identifier: ReminderConfig.debugIdentifierPrefix + UUID().uuidString, content: Self.content(for: reminder),
          trigger: trigger))
    }
  }
#endif

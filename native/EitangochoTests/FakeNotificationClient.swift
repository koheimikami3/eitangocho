import Foundation

@testable import Eitangocho

/// 予約を手元に持つだけの NotificationClient。許可の状態と、ダイアログへの答えを差し替えられる。
final class FakeNotificationClient: NotificationClient {
  var status: NotificationAuthorization = .authorized
  /// `requestAuthorization` でダイアログに答える内容(許可するか)。
  var grantsOnRequest = true
  /// 設定すると add がこれを投げる(OS の失敗の代わり)。
  var addError: (any Error)?
  private(set) var requestCount = 0
  /// 予約中のリマインダー(ID → 予約)。
  private(set) var pending: [String: ReminderRequest] = [:]

  /// 予約中のリマインダーを時刻の順に返す。
  var scheduled: [ReminderRequest] { pending.values.sorted { $0.fireDate < $1.fireDate } }

  func authorization() async -> NotificationAuthorization { status }

  func requestAuthorization() async -> Bool {
    requestCount += 1
    if status == .notDetermined { status = grantsOnRequest ? .authorized : .denied }
    return status == .authorized
  }

  func add(_ request: ReminderRequest) async throws {
    if let addError { throw addError }
    pending[request.identifier] = request
  }

  func removePending(identifiers: [String]) {
    for identifier in identifiers { pending[identifier] = nil }
  }

  func pendingReminders() async -> [ReminderRequest] { scheduled }
}

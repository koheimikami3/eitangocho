import Foundation
import OSLog

/// 学習のリマインダーを予約し直す(iOS)。
///
/// 通知はアプリが閉じている間に「まだ開かれていないから今送る」と判断できないので、前もって予約しておくしかない。
/// そこで、アプリが前面に来るたびに予約を全部消し、翌日から `ReminderConfig.count` 日分を予約し直す。
/// 毎日開く人は届く前に先送りされ続け、開かなくなった人には最大 `count` 回届いて止まる。
///
/// 送るのは「設定でオン(`SettingsStore.reminderEnabled`)かつ OS が許可」のときだけ。
/// **予約の失敗でアプリを止めない**(広告・レビューと同じ方針)。失敗はログだけ出す。
final class ReminderScheduler {
  private let client: any NotificationClient
  private let settings: SettingsStore
  private let learningCount: () async -> Int
  private let now: () -> Date
  private let calendar: Calendar

  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "reminder")

  /// `learningCount` は本文に入れる学習中の単語数(予約した時点の数)。
  /// `now` と `calendar` は既定値が本番の値で、テストからだけ差し替える。
  init(
    client: any NotificationClient, settings: SettingsStore, learningCount: @escaping () async -> Int,
    now: @escaping () -> Date = { .now }, calendar: Calendar = .current
  ) {
    self.client = client
    self.settings = settings
    self.learningCount = learningCount
    self.now = now
    self.calendar = calendar
  }

  /// 予約を消し、送れる状態なら今から数えて予約し直す。前面に来たとき・許可されたとき・設定を変えたときに呼ぶ。
  func reschedule() async {
    // 前の予約は送れる状態かに関わらず消す(設定でオフにした・許可を取り消した人に古い予約を残さないため)。
    client.removePending(identifiers: ReminderConfig.allIdentifiers)
    guard settings.reminderEnabled else {
      log("設定でオフのため予約しません")
      return
    }
    guard await client.authorization() == .authorized else {
      log("通知が許可されていないため予約しません")
      return
    }
    let body = Self.body(learningCount: await learningCount())
    let dates = ReminderSchedule.fireDates(openedAt: now(), calendar: calendar)
    for (index, date) in dates.enumerated() {
      let day = index + 1
      do {
        try await client.add(
          ReminderRequest(identifier: ReminderConfig.identifier(day: day), day: day, fireDate: date, body: body))
      } catch {
        log("リマインダーの予約に失敗しました(\(day) 回目): \(error)")
      }
    }
    log("リマインダーを予約しました: \(dates.map(\.description).joined(separator: ", "))")
  }

  /// 通知の本文。学習中の単語があればその数を入れてクイズへ誘い、無ければ登録へ誘う。
  static func body(learningCount: Int) -> String {
    learningCount > 0
      ? String(localized: .reminderBodyLearning(learningCount)) : String(localized: .reminderBodyNoWords)
  }

  private func log(_ message: String) {
    Self.logger.debug("\(message, privacy: .public)")
  }
}

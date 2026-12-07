import Foundation
import Testing

@testable import Eitangocho

/// 前面に来るたびに予約を消して翌日から 3 日分を予約し直す動き。
@MainActor
final class ReminderSchedulerTests {
  private let suiteName = "ReminderSchedulerTests-\(UUID().uuidString)"
  private let defaults: UserDefaults
  private let settings: SettingsStore
  private let client = FakeNotificationClient()
  private var learningCount = 5
  private var now: Date

  private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
  }()

  init() {
    defaults = UserDefaults(suiteName: suiteName)!
    settings = SettingsStore(defaults: defaults, preferredLanguages: ["en-US"])
    // date(_:_:) は self のメソッドなので、すべての値を入れてから呼ぶ(仮の値を先に入れる)。
    now = .distantPast
    now = date(7, 21)
  }

  deinit {
    UserDefaults().removePersistentDomain(forName: suiteName)
  }

  private func date(_ day: Int, _ hour: Int) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
  }

  private func makeScheduler() -> ReminderScheduler {
    ReminderScheduler(
      client: client, settings: settings, learningCount: { [unowned self] in learningCount },
      now: { [unowned self] in now }, calendar: calendar)
  }

  @Test func 許可されていて設定がオンなら翌日から3件を予約する() async {
    await makeScheduler().reschedule()

    #expect(client.scheduled.map(\.fireDate) == [date(8, 20), date(9, 20), date(10, 20)])
    #expect(client.scheduled.map(\.identifier) == ["reminder.1", "reminder.2", "reminder.3"])
    #expect(client.scheduled.map(\.day) == [1, 2, 3])
    #expect(client.scheduled.allSatisfy { $0.body == ReminderScheduler.body(learningCount: 5) })
  }

  @Test func 開き直すと前の予約を消して開いた時刻から数え直す() async {
    let scheduler = makeScheduler()
    await scheduler.reschedule()

    now = date(8, 9)
    await scheduler.reschedule()

    #expect(client.scheduled.map(\.fireDate) == [date(9, 8), date(10, 8), date(11, 8)])
  }

  @Test func 設定がオフなら予約せず前の予約も消す() async {
    let scheduler = makeScheduler()
    await scheduler.reschedule()

    settings.setReminderEnabled(false)
    await scheduler.reschedule()

    #expect(client.scheduled.isEmpty)
  }

  @Test func 許可が無いうちは予約しない() async {
    for status in [NotificationAuthorization.notDetermined, .denied] {
      client.status = status
      await makeScheduler().reschedule()
      #expect(client.scheduled.isEmpty, "\(status)")
    }
  }

  @Test func 予約に失敗してもほかの処理を止めない() async {
    struct AddFailure: Error {}
    client.addError = AddFailure()
    await makeScheduler().reschedule()
    #expect(client.scheduled.isEmpty)
  }

  @Test func 本文は学習中の単語の有無で変わる() {
    #expect(ReminderScheduler.body(learningCount: 3) != ReminderScheduler.body(learningCount: 0))
    #expect(ReminderScheduler.body(learningCount: 3).contains("3"))
  }
}

import Foundation
import Testing

@testable import Eitangocho

/// 開いた時刻から、リマインダーを送る時刻を決める規則(朝 / 夜の境目と、翌日から 3 日分)。
struct ReminderScheduleTests {
  private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
  }()

  private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
  }

  private func fireDates(openedAt: Date) -> [Date] {
    ReminderSchedule.fireDates(openedAt: openedAt, calendar: calendar)
  }

  @Test func 朝に開いたら翌日から3日間の朝8時() {
    #expect(fireDates(openedAt: date(7, 4)) == [date(8, 8), date(9, 8), date(10, 8)])
    #expect(fireDates(openedAt: date(7, 11, 59)) == [date(8, 8), date(9, 8), date(10, 8)])
  }

  @Test func 午後と夜に開いたら翌日から3日間の夜20時() {
    #expect(fireDates(openedAt: date(7, 12)) == [date(8, 20), date(9, 20), date(10, 20)])
    #expect(fireDates(openedAt: date(7, 23, 59)) == [date(8, 20), date(9, 20), date(10, 20)])
  }

  @Test func 深夜に開いたら前日の夜の続きとしてその日の夜20時から() {
    #expect(fireDates(openedAt: date(8, 0)) == [date(8, 20), date(9, 20), date(10, 20)])
    #expect(fireDates(openedAt: date(8, 3, 59)) == [date(8, 20), date(9, 20), date(10, 20)])
  }

  @Test func 月をまたいでも日付が続く() {
    #expect(fireDates(openedAt: date(30, 21)) == [date(31, 20), date(32, 20), date(33, 20)])
  }
}

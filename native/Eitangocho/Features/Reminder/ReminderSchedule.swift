import Foundation

/// アプリを開いた時刻から、リマインダーを送る時刻を決める(時刻と回数は `ReminderConfig`)。
///
/// 「ちょうど 24 時間後」にしないのは、深夜や半端な時刻に開いた人に同じ時刻で届いてしまうため。
/// 開いた時間帯で朝か夜かを決め、その時刻にそろえる。
enum ReminderSchedule {
  /// 送る時刻を早い順に `ReminderConfig.count` 個返す。
  ///
  /// - 4:00〜11:59 に開いた → 翌日から毎朝 8:00
  /// - 12:00〜23:59 に開いた → 翌日から毎晩 20:00
  /// - 0:00〜3:59 に開いた → 前日の夜の続きとみなし、その日の 20:00 から
  static func fireDates(openedAt: Date, calendar: Calendar = .current) -> [Date] {
    let hour = calendar.component(.hour, from: openedAt)
    let fireHour: Int
    let firstDayOffset: Int
    if hour < ReminderConfig.morningStartHour {
      fireHour = ReminderConfig.eveningHour
      firstDayOffset = 0
    } else if hour < ReminderConfig.eveningStartHour {
      fireHour = ReminderConfig.morningHour
      firstDayOffset = 1
    } else {
      fireHour = ReminderConfig.eveningHour
      firstDayOffset = 1
    }
    let startOfDay = calendar.startOfDay(for: openedAt)
    return (0..<ReminderConfig.count).compactMap { index in
      calendar.date(byAdding: .day, value: firstDayOffset + index, to: startOfDay)
        .flatMap { calendar.date(bySettingHour: fireHour, minute: 0, second: 0, of: $0) }
    }
  }
}

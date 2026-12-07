import Foundation

/// 学習のリマインダー(iOS)の時刻・回数と、許可の案内の待ち時間。
///
/// アプリが前面に来るたびに予約を消して翌日から `count` 日分を予約し直す(ReminderScheduler)。
/// 毎日開く人には届かず、開かなくなった人にも `count` 回で止まる(送り続けると通知を切られる・消されるため)。
enum ReminderConfig {
  /// 朝の時間帯に開いた人に送る時刻(時)。
  static let morningHour = 8

  /// 午後・夜・深夜に開いた人に送る時刻(時)。
  static let eveningHour = 20

  /// 朝の時間帯の始まり(時)。これより前(0〜3 時台)は前日の夜の続きとみなす。
  /// 深夜に開く人は夜に勉強する習慣の続きなので、朝に送るより夜に送るほうが合うため。
  static let morningStartHour = 4

  /// 午後の時間帯の始まり(時)。ここから翌日の `morningStartHour` の前までが夜の時刻になる。
  static let eveningStartHour = 12

  /// 予約しておく通知の数(= 開かない日が続いたときに届く最大の回数)。
  static let count = 3

  /// リマインダーの通知の ID の接頭辞。後ろに 1 始まりの何回目かを付ける(`reminder.1`)。
  /// 通知の delegate(主スレッドの外で呼ばれる)からも読むので nonisolated にする。
  nonisolated static let identifierPrefix = "reminder."

  #if DEBUG
    /// Dev ビルドの診断画面からすぐ出す確認用の通知の ID の接頭辞。押したときの扱いを本物とそろえるため
    /// `identifierPrefix` の下に置く。
    nonisolated static let debugIdentifierPrefix = identifierPrefix + "debug."
  #endif

  /// 登録のシートなどが閉じてから許可の案内を出すまでの待ち時間(レビュー依頼・Pro の案内と同じ)。
  static let promptDelay: Duration = .seconds(1)

  /// 何回目の通知かの ID。
  static func identifier(day: Int) -> String { identifierPrefix + String(day) }

  /// 予約しうるすべての ID(予約し直す前に消すため)。
  static var allIdentifiers: [String] { (1...count).map(identifier(day:)) }
}

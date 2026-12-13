import EitangochoData
import Foundation
import OSLog

/// 単語を足した直後に、学習のリマインダーの許可を求める案内を 1 回だけ出すかを決める。
///
/// 起動直後に OS のダイアログを出さないのは、何のアプリか分からないうちに聞くと拒否されやすく、
/// 拒否されると OS の設定アプリでしか戻せないため。単語を足した直後なら「この単語を忘れないように」と
/// 目的が伝わる。OS のダイアログの前に、何のための通知かを伝えるアプリの案内(「次へ」だけ)を挟む
/// (ATT の案内と同じ作り)。
///
/// 参照モデルは `ProPrompter`(保存直後に呼ぶ・待ってから出す・ほかの表示があれば次に回す)。
/// **案内の失敗でアプリを止めない**。判定の失敗は握ってログだけ出す。
final class ReminderPrompter {
  /// UserDefaults のキー。案内を出したら true(OS のダイアログでどちらを選んでも二度と出さない)。
  static let shownKey = "reminderPromptShown"

  private let client: any NotificationClient
  private let scheduler: ReminderScheduler
  private let dao: WordDao
  private let analytics: AnalyticsLogger
  private let defaults: UserDefaults
  private let promptDelay: Duration

  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "reminder")

  /// `promptDelay` は既定値が本番の値で、テストからだけ縮める。
  init(
    client: any NotificationClient, scheduler: ReminderScheduler, dao: WordDao, analytics: AnalyticsLogger,
    defaults: UserDefaults = .standard, promptDelay: Duration = ReminderConfig.promptDelay
  ) {
    self.client = client
    self.scheduler = scheduler
    self.dao = dao
    self.analytics = analytics
    self.defaults = defaults
    self.promptDelay = promptDelay
  }

  /// 単語を登録した直後(iOS は登録シートを閉じた直後)・単語セットを足してシートを閉じた直後に呼ぶ。
  /// 条件を満たせば待ってから `show` を呼ぶ。`added` はまとめて登録した語数。
  ///
  /// `show` は案内を出して「次へ」が押されるまで待ち、出せたら true を返す。
  /// ほかのシート・ダイアログが出ていて出せなかったときは false を返す。そのときは記録せず、次に足したときにまた試す。
  func onWordsAdded(added: Int = 1, show: () async -> Bool) async {
    guard await shouldPrompt(added: added) else { return }
    // シートが閉じる動きが落ち着いてから重ねる。
    try? await Task.sleep(for: promptDelay)
    // 待っている間に設定から許可された場合に備えて、出す直前にもう一度見る。
    guard await client.authorization() == .notDetermined else { return }
    guard await show() else {
      log("ほかの表示が出ているため見送ります")
      return
    }
    defaults.set(true, forKey: Self.shownKey)
    let granted = await client.requestAuthorization()
    analytics.logReminderPromptAnswered(granted: granted)
    log(granted ? "通知が許可されました" : "通知が許可されませんでした")
    if granted { await scheduler.reschedule() }
  }

  /// 案内を出す条件をすべて満たすか。
  private func shouldPrompt(added: Int) async -> Bool {
    if defaults.bool(forKey: Self.shownKey) { return false }
    // 設定から許可した人・拒否した人には聞く意味が無い(OS のダイアログはもう出ない)。
    guard await client.authorization() == .notDetermined else { return false }
    do {
      // 節目をまたいだ登録ではレビュー依頼が出うる。続けて 2 つ出さないよう、この回は譲って次に回す(ProPrompter と同じ)。
      let wordCount = try await dao.countWords()
      if ReviewConfig.crossesMilestone(wordCount: wordCount, added: added) {
        log("レビュー依頼の節目(\(wordCount) 語)のため見送ります")
        return false
      }
      return true
    } catch {
      log("リマインダーの案内の判定に失敗しました: \(error)")
      return false
    }
  }

  private func log(_ message: String) {
    Self.logger.debug("\(message, privacy: .public)")
  }
}

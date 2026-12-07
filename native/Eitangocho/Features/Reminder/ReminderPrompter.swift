import EitangochoData
import Foundation
import OSLog

/// 単語を足した直後に、学習のリマインダーの許可を求める案内を 1 回だけ出すかを決める(iOS だけ)。
///
/// 起動直後に OS のダイアログを出さないのは、何のアプリか分からないうちに聞くと拒否されやすく、
/// 拒否されると OS の設定アプリでしか戻せないため。単語を足した直後なら「この単語を忘れないように」と
/// 目的が伝わる。先にアプリの案内で「通知を受け取る」「今はしない」を選ばせ、受け取る人にだけ OS のダイアログを出す
/// (「今はしない」の人には OS の 1 回きりの機会を残し、設定からオンにできるようにする)。
///
/// 参照モデルは `ProPrompter`(保存直後に呼ぶ・待ってから出す・ほかの表示があれば次に回す)。
/// **案内の失敗でアプリを止めない**。判定の失敗は握ってログだけ出す。
final class ReminderPrompter {
  /// UserDefaults のキー。案内に答えたら true(どちらを選んでも二度と出さない)。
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

  /// 単語登録の保存直後・単語セットを足してシートを閉じた直後に呼ぶ。条件を満たせば待ってから `ask` を呼ぶ。
  ///
  /// `ask` は案内を出して答えを待ち、「通知を受け取る」なら true、「今はしない」なら false を返す。
  /// ほかのシート・ダイアログが出ていて出せなかったときは nil を返す。そのときは記録せず、次に足したときにまた試す。
  func onWordsAdded(ask: () async -> Bool?) async {
    guard await shouldPrompt() else { return }
    // シートが閉じる動きが落ち着いてから重ねる。
    try? await Task.sleep(for: promptDelay)
    // 待っている間に設定から許可された場合に備えて、出す直前にもう一度見る。
    guard await client.authorization() == .notDetermined else { return }
    guard let accepted = await ask() else {
      log("ほかの表示が出ているため見送ります")
      return
    }
    defaults.set(true, forKey: Self.shownKey)
    analytics.logReminderPromptAnswered(accepted: accepted)
    guard accepted else {
      log("「今はしない」が選ばれました")
      return
    }
    let granted = await client.requestAuthorization()
    log(granted ? "通知が許可されました" : "通知が許可されませんでした")
    if granted { await scheduler.reschedule() }
  }

  /// 案内を出す条件をすべて満たすか。
  private func shouldPrompt() async -> Bool {
    if defaults.bool(forKey: Self.shownKey) { return false }
    // 設定から許可した人・拒否した人には聞く意味が無い(OS のダイアログはもう出ない)。
    guard await client.authorization() == .notDetermined else { return false }
    do {
      // 節目の保存ではレビュー依頼が出うる。続けて 2 つ出さないよう、この回は譲って次に回す(ProPrompter と同じ)。
      let wordCount = try await dao.countWords()
      if ReviewConfig.wordCountMilestones.contains(wordCount) {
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

import EitangochoData
import Foundation
import Testing

@testable import Eitangocho

/// 単語を足した直後に 1 回だけ出す、リマインダーの許可の案内の判定(ProPrompterTests と同じ組み方)。
@MainActor
final class ReminderPrompterTests {
  private let suiteName = "ReminderPrompterTests-\(UUID().uuidString)"
  private let defaults: UserDefaults
  private let database: AppDatabase
  private let settings: SettingsStore
  private let client = FakeNotificationClient()
  private let analytics = FakeAnalyticsClient()
  private var askCount = 0

  init() throws {
    defaults = UserDefaults(suiteName: suiteName)!
    database = try AppDatabase.inMemory()
    settings = SettingsStore(defaults: defaults, preferredLanguages: ["en-US"])
    client.status = .notDetermined
  }

  deinit {
    UserDefaults().removePersistentDomain(forName: suiteName)
  }

  // 待ち時間は本番の値(1 秒)のままだとテストが遅くなるだけなので潰す。
  private func makePrompter() -> ReminderPrompter {
    let scheduler = ReminderScheduler(client: client, settings: settings) { 1 }
    return ReminderPrompter(
      client: client, scheduler: scheduler, dao: database.wordDao, analytics: AnalyticsLogger(analytics),
      defaults: defaults, promptDelay: .zero)
  }

  private func seedWords(_ count: Int) async throws {
    for i in 0..<count {
      try await database.wordDao.insertWord(NewWord(word: "word\(i)", meaning: "訳\(i)"))
    }
  }

  /// 足した直後の呼び出し。`answer` は案内への答え(nil はほかの表示があって出せなかった)。
  private func wordsAdded(_ prompter: ReminderPrompter, answer: Bool?) async {
    await prompter.onWordsAdded {
      if answer != nil { askCount += 1 }
      return answer
    }
  }

  @Test func 受け取るを選ぶとOSの許可を求めて許可されたら予約する() async throws {
    try await seedWords(1)
    await wordsAdded(makePrompter(), answer: true)

    #expect(askCount == 1)
    #expect(client.requestCount == 1)
    #expect(client.scheduled.count == ReminderConfig.count)
    #expect(analytics.eventsNamed("reminder_prompt_answered") == [["choice": "accept"]])
  }

  @Test func OSで拒否されたら予約しない() async throws {
    try await seedWords(1)
    client.grantsOnRequest = false
    await wordsAdded(makePrompter(), answer: true)

    #expect(client.requestCount == 1)
    #expect(client.scheduled.isEmpty)
  }

  @Test func 今はしないを選ぶとOSの許可は求めず二度と出さない() async throws {
    try await seedWords(1)
    let prompter = makePrompter()

    await wordsAdded(prompter, answer: false)
    #expect(client.requestCount == 0, "OS の 1 回きりの機会を残す")

    await wordsAdded(prompter, answer: true)
    #expect(askCount == 1)
  }

  @Test func ほかの表示で出せなかったときは記録せず次に足したときに出す() async throws {
    try await seedWords(1)
    let prompter = makePrompter()

    await wordsAdded(prompter, answer: nil)
    #expect(defaults.bool(forKey: ReminderPrompter.shownKey) == false)
    #expect(analytics.eventsNamed("reminder_prompt_answered").isEmpty)

    await wordsAdded(prompter, answer: true)
    #expect(askCount == 1)
  }

  @Test func OSの許可にもう答えていれば出さない() async throws {
    try await seedWords(1)
    for status in [NotificationAuthorization.authorized, .denied] {
      client.status = status
      await wordsAdded(makePrompter(), answer: true)
    }
    #expect(askCount == 0)
  }

  @Test func レビュー依頼の節目の回は譲って次に回す() async throws {
    try await seedWords(50)
    let prompter = makePrompter()

    await wordsAdded(prompter, answer: true)
    #expect(askCount == 0)

    try await database.wordDao.insertWord(NewWord(word: "extra", meaning: "追加"))
    await wordsAdded(prompter, answer: true)
    #expect(askCount == 1)
  }
}

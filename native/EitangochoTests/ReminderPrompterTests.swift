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
  private var showCount = 0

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

  /// 足した直後の呼び出し。`shown` は案内を出せたか(false はほかの表示があって出せなかった)。
  private func wordsAdded(_ prompter: ReminderPrompter, added: Int = 1, shown: Bool = true) async {
    await prompter.onWordsAdded(added: added) {
      if shown { showCount += 1 }
      return shown
    }
  }

  @Test func 案内の後にOSの許可を求めて許可されたら予約する() async throws {
    try await seedWords(1)
    await wordsAdded(makePrompter())

    #expect(showCount == 1)
    #expect(client.requestCount == 1)
    #expect(client.scheduled.count == ReminderConfig.count)
    #expect(analytics.eventsNamed("reminder_prompt_answered") == [["choice": "allow"]])
  }

  @Test func OSで拒否されたら予約しない() async throws {
    try await seedWords(1)
    client.grantsOnRequest = false
    await wordsAdded(makePrompter())

    #expect(client.requestCount == 1)
    #expect(client.scheduled.isEmpty)
    #expect(analytics.eventsNamed("reminder_prompt_answered") == [["choice": "deny"]])
  }

  @Test func 一度出したら二度と出さない() async throws {
    try await seedWords(1)
    let prompter = makePrompter()

    await wordsAdded(prompter)
    // OS の答えが未回答のまま残った場合(ダイアログの途中でアプリを閉じたなど)でも、案内はもう出さない。
    client.status = .notDetermined
    await wordsAdded(prompter)
    #expect(showCount == 1)
  }

  @Test func ほかの表示で出せなかったときは記録せず次に足したときに出す() async throws {
    try await seedWords(1)
    let prompter = makePrompter()

    await wordsAdded(prompter, shown: false)
    #expect(defaults.bool(forKey: ReminderPrompter.shownKey) == false)
    #expect(client.requestCount == 0)
    #expect(analytics.eventsNamed("reminder_prompt_answered").isEmpty)

    await wordsAdded(prompter)
    #expect(showCount == 1)
  }

  @Test func OSの許可にもう答えていれば出さない() async throws {
    try await seedWords(1)
    for status in [NotificationAuthorization.authorized, .denied] {
      client.status = status
      await wordsAdded(makePrompter())
    }
    #expect(showCount == 0)
  }

  @Test func まとめて登録してレビュー依頼の節目をまたいだ回も譲る() async throws {
    try await seedWords(52)
    let prompter = makePrompter()

    await wordsAdded(prompter, added: 3)
    #expect(showCount == 0)

    await wordsAdded(prompter, added: 2)
    #expect(showCount == 1)
  }

  @Test func レビュー依頼の節目の回は譲って次に回す() async throws {
    try await seedWords(50)
    let prompter = makePrompter()

    await wordsAdded(prompter)
    #expect(showCount == 0)

    try await database.wordDao.insertWord(NewWord(word: "extra", meaning: "追加"))
    await wordsAdded(prompter)
    #expect(showCount == 1)
  }
}

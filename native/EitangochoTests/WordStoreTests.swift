import EitangochoData
import Foundation
import Testing

@testable import Eitangocho

@MainActor
struct WordStoreTests {
  private let database: AppDatabase
  private let store: WordStore
  private let analytics = FakeAnalyticsClient()

  init() throws {
    database = try AppDatabase.inMemory()
    store = WordStore(
      dao: database.wordDao, groupDao: database.wordGroupDao, analytics: AnalyticsLogger(analytics))
  }

  private func edit(_ meaning: String) -> WordEdit {
    WordEdit(word: "apple", meaning: meaning, ipa: "", partsOfSpeech: [], exampleEn: "", exampleTranslation: "")
  }

  @Test func 編集を保存できたらtrueを返す() async throws {
    try await database.wordDao.insertWord(NewWord(word: "apple", meaning: "りんご"))
    let word = try #require(try await database.wordDao.getAll().first)

    #expect(await store.update(word, edit("林檎")))
    #expect(try await database.wordDao.getAll().first?.meaning == "林檎")
  }

  @Test func 編集を書けなかったらfalseを返す() async throws {
    try await database.wordDao.insertWord(NewWord(word: "apple", meaning: "りんご"))
    let word = try #require(try await database.wordDao.getAll().first)
    // ディスクの不足などで UPDATE が失敗した状態を作る。
    try await database.writer.write { db in
      try db.execute(sql: "CREATE TRIGGER fail_update BEFORE UPDATE ON words BEGIN SELECT RAISE(ABORT, 'disk full'); END")
    }

    #expect(await store.update(word, edit("林檎")) == false)
    #expect(try await database.wordDao.getAll().first?.meaning == "りんご")
  }

  /// グループの一覧は DB の監視から届くので、届くまで待つ。
  private func waitForGroups(_ count: Int) async throws {
    for _ in 0..<200 where store.groups.count != count {
      try await Task.sleep(for: .milliseconds(10))
    }
    try #require(store.groups.count == count)
  }

  @Test func グループ名は空と長すぎと大文字小文字を無視した重複を断る() async throws {
    store.start()
    let travel = try #require(await store.createGroup(named: "Travel", screen: .groups))
    try await waitForGroups(1)

    #expect(store.validateGroupName("  ") == .empty)
    #expect(store.validateGroupName(String(repeating: "a", count: WordGroup.maxNameLength)) == nil)
    #expect(store.validateGroupName(String(repeating: "a", count: WordGroup.maxNameLength + 1)) == .tooLong)
    #expect(store.validateGroupName(" travel ") == .duplicate)
    // 名前を変えるときは自分自身とは重複扱いにしない。
    #expect(store.validateGroupName("TRAVEL", excluding: travel.id) == nil)
  }

  @Test func 消したグループの絞り込みは外れブックマークは残る() async throws {
    store.start()
    let travel = try #require(await store.createGroup(named: "Travel", screen: .groups))
    try await waitForGroups(1)
    #expect(store.liveGroupFilter(travel.id) == travel.id)
    #expect(store.liveGroupFilter(WordGroup.bookmarkID) == WordGroup.bookmarkID)

    await store.deleteGroup(travel)
    try await waitForGroups(0)
    #expect(store.liveGroupFilter(travel.id) == nil)
    #expect(store.liveGroupFilter(WordGroup.bookmarkID) == WordGroup.bookmarkID)
  }

  /// 単語の一覧は DB の監視から届くので、条件を満たすまで待つ。
  private func waitForWord(_ matches: (Word) -> Bool) async throws -> Word {
    for _ in 0..<200 where store.words.first.map(matches) != true {
      try await Task.sleep(for: .milliseconds(10))
    }
    return try #require(store.words.first.flatMap { matches($0) ? $0 : nil })
  }

  @Test func 編集で単語のグループを変えたときだけ向きごとに送る() async throws {
    store.start()
    let travel = try #require(await store.createGroup(named: "Travel", screen: .wordEdit))
    let work = try #require(await store.createGroup(named: "Work", screen: .groups))
    try await waitForGroups(2)
    #expect(analytics.eventsNamed("group_created") == [["screen": "word_edit"], ["screen": "groups"]])

    try await database.wordDao.insertWord(
      NewWord(word: "apple", meaning: "りんご", groupIds: [WordGroup.bookmarkID, travel.id]))
    var word = try await waitForWord { $0.groupIds.contains(travel.id) }
    #expect(store.groupedWordCount == 1)

    // グループに触れない編集(nil)・同じグループのままの編集では送らない。ブックマークの有無も数えない。
    #expect(await store.update(word, edit("林檎")))
    var same = edit("リンゴ")
    same.groupIds = [travel.id]
    #expect(await store.update(word, same))
    #expect(analytics.eventsNamed("word_group_changed").isEmpty)

    var moved = edit("りんご")
    moved.groupIds = [work.id]
    #expect(await store.update(word, moved))
    #expect(
      analytics.eventsNamed("word_group_changed") == [
        ["to": "added", "screen": "word_edit"], ["to": "removed", "screen": "word_edit"],
      ])

    // 消したグループの ID は単語に残るが、入っている数にも付け外しにも数えない。
    word = try await waitForWord { $0.groupIds.contains(work.id) }
    await store.deleteGroup(work)
    try await waitForGroups(1)
    #expect(store.groupedWordCount == 0)
    var emptied = edit("りんご")
    emptied.groupIds = []
    #expect(await store.update(word, emptied))
    #expect(analytics.eventsNamed("word_group_changed").count == 2)
  }
}

import EitangochoData
import Foundation
import Testing

@testable import Eitangocho

@MainActor
struct LearnedFlowTests {
  private let database: AppDatabase
  private let store: WordStore
  private let analytics = FakeAnalyticsClient()

  init() throws {
    database = try AppDatabase.inMemory()
    store = WordStore(
      dao: database.wordDao, groupDao: database.wordGroupDao, analytics: AnalyticsLogger(analytics))
  }

  private func insertWord() async throws -> Word {
    try await database.wordDao.insertWord(NewWord(word: "apple", meaning: "りんご"))
    return try #require(try await database.wordDao.getAll().first)
  }

  private func waitUntil(_ condition: () async throws -> Bool) async throws {
    for _ in 0..<300 {
      if try await condition() { return }
      try await Task.sleep(for: .milliseconds(10))
    }
    Issue.record("時間内に条件を満たさなかった")
  }

  @Test func 覚えたは払う動きを待たずに保存しカードは動きが終わるまで残す() async throws {
    let word = try await insertWord()
    let flow = LearnedFlow()
    flow.learn(word, store: store, voiceOver: false)

    try await waitUntil { try await database.wordDao.getAll().first?.isLearned == true }
    // 帯は払い終えてから出るので、まだ出ていなければ動きの途中で保存できている。
    #expect(flow.undoable == nil)
    #expect(flow.heldIDs == [word.id])

    try await waitUntil { flow.undoable != nil }
    #expect(flow.heldIDs.isEmpty)
  }

  @Test func 元に戻すの帯は画面に頼らず期限で消える() async throws {
    let word = try await insertWord()
    let flow = LearnedFlow(undoDuration: { _ in .milliseconds(100) })
    flow.learn(word, store: store, voiceOver: false)

    try await waitUntil { flow.undoable != nil }
    try await waitUntil { flow.undoable == nil }
  }

  @Test func 元に戻すで戻したことが分かるように送る() async throws {
    let word = try await insertWord()
    LearnedFlow().undo(word, store: store)

    try await waitUntil { !analytics.eventsNamed("word_learned_toggled").isEmpty }
    #expect(
      analytics.eventsNamed("word_learned_toggled") == [
        ["to": "learning", "soon_after_quiz": "false", "trigger": "undo"]
      ])
  }

  @Test func カードを裏返したことは最初の1回だけ送る() {
    store.cardFlipped()
    store.cardFlipped()
    #expect(analytics.eventsNamed("card_flipped").count == 1)
  }
}

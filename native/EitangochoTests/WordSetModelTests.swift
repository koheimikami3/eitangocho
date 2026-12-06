import EitangochoData
import EitangochoWordInfo
import Foundation
import Testing

@testable import Eitangocho

@MainActor
struct WordSetModelTests {
  private let database: AppDatabase
  private let client = FakeAnalyticsClient()
  /// 印を外した語を覚える先。テストごとに捨てる(本物の設定を汚さず、テストどうしで混ざらないように)。
  private let defaults = UserDefaults(suiteName: "WordSetModelTests-\(UUID().uuidString)")!

  init() throws {
    database = try AppDatabase.inMemory()
  }

  /// a1 に `count` 語(w0 が最もよく使う語)を持つ単語セットと、それを全部引ける辞書でモデルを作る。
  /// `withoutKorean` の語は韓国語の訳を持たない。
  private func makeModel(
    count: Int, language: TranslationLanguage = .ja, withoutKorean: Set<String> = []
  ) throws -> WordSetModel {
    let words = (0..<count).map { "w\($0)" }
    let catalogJSON = try JSONSerialization.data(withJSONObject: ["version": 1, "levels": ["a1": words]])
    var entries: [String: Any] = [:]
    for word in words {
      var entry: [String: Any] = [
        "ipa": "/\(word)/", "pos": ["noun"], "exampleEn": "An example of \(word).",
        "ja": ["meaning": "訳\(word)", "exampleTranslation": "例\(word)"],
        "zhHant": ["meaning": "譯\(word)", "exampleTranslation": "例\(word)"],
      ]
      if !withoutKorean.contains(word) {
        entry["ko"] = ["meaning": "뜻\(word)", "exampleTranslation": "예\(word)"]
      }
      entries[word] = entry
    }
    let dictionaryJSON = try JSONSerialization.data(withJSONObject: ["version": 1, "words": entries])
    return WordSetModel(
      dao: database.wordDao, analytics: AnalyticsLogger(client),
      catalog: WordSetCatalog { catalogJSON }, dictionary: PrebuiltDictionary { dictionaryJSON },
      defaults: defaults, currentLanguage: { language })
  }

  @Test func よく使う順に20語を足し一覧の先頭に最もよく使う語を出す() async throws {
    let model = try makeModel(count: 25)

    #expect(await model.add(.a1) == 20)

    let words = try await database.wordDao.getAll()
    #expect(words.map(\.word) == (0..<20).map { "w\($0)" })
    let first = try #require(words.first)
    #expect(first.meaning == "訳w0")
    #expect(first.ipa == "/w0/")
    #expect(first.partsOfSpeech == [.noun])
    #expect(first.exampleTranslation == "例w0")
    #expect(first.translationLanguage == "ja")
    #expect(!first.isLearned)
    #expect(client.eventsNamed("word_set_added") == [["level": "a1", "count": 20, "skipped": 0]])
    #expect(client.eventsNamed("word_registered").isEmpty)
    #expect(model.remaining[.a1] == 5)
  }

  @Test func 登録済みと削除した語は飛ばして次の語を足す() async throws {
    let dao = database.wordDao
    try await dao.insertWord(NewWord(word: "W0", meaning: "自分の訳"))
    let deleted = try await dao.insertWord(NewWord(word: "w1", meaning: "消した"))
    try await dao.deleteWord(id: deleted)
    let model = try makeModel(count: 5)

    #expect(await model.add(.a1) == 3)

    let words = try await dao.getAll().map(\.word)
    #expect(Set(words) == ["W0", "w2", "w3", "w4"])
    #expect(model.remaining[.a1] == 0)
    // 残りが無ければ何も足さない
    #expect(await model.add(.a1) == 0)
    #expect(client.eventsNamed("word_set_added").count == 1)
  }

  @Test func レベルを開くと次の語を出し開いたことを送る() async throws {
    let model = try makeModel(count: 25)

    let next = await model.open(.a1)

    #expect(next.map(\.word) == (0..<20).map { "w\($0)" })
    #expect(client.eventsNamed("word_set_level_opened") == [["level": "a1"]])
    // 出せる語が無いレベルは開かないので送らない
    #expect(await model.open(.c2).isEmpty)
    #expect(client.eventsNamed("word_set_level_opened").count == 1)
  }

  @Test func 印を外した語は足さずに覚え次から出さない() async throws {
    let model = try makeModel(count: 25)
    let next = await model.nextWords(.a1)
    let picked = next.filter { $0.word != "w0" && $0.word != "w3" }

    #expect(await model.add(.a1, words: picked, skipped: ["w0", "w3"]) == 18)

    let words = try await database.wordDao.getAll().map(\.word)
    #expect(!words.contains("w0") && !words.contains("w3"))
    #expect(client.eventsNamed("word_set_added") == [["level": "a1", "count": 18, "skipped": 2]])
    // 外した語は次の語にも出ない(残りは w20〜w24 の 5 語)
    #expect(await model.nextWords(.a1).map(\.word) == (20..<25).map { "w\($0)" })
    #expect(model.remaining[.a1] == 5)
  }

  @Test func 訳を引けない語は飛ばして語数を埋める() async throws {
    let model = try makeModel(count: 22, language: .ko, withoutKorean: ["w0", "w5"])

    #expect(await model.add(.a1) == 20)

    let words = try await database.wordDao.getAll()
    #expect(!words.contains { $0.word == "w0" || $0.word == "w5" })
    #expect(words.first?.meaning == "뜻w1")
  }

  @Test func 残りの語数をレベルごとに数える() async throws {
    try await database.wordDao.insertWord(NewWord(word: "w2", meaning: "訳"))
    let model = try makeModel(count: 4)

    await model.load()

    #expect(model.remaining[.a1] == 3)
    #expect(model.remaining[.c2] == 0)
  }

  @Test func 辞書が訳を持つ言語でだけ出す() {
    #expect(WordSetModel.isAvailable(for: .ja))
    #expect(WordSetModel.isAvailable(for: .zhHant))
    #expect(WordSetModel.isAvailable(for: .ko))
    #expect(!WordSetModel.isAvailable(for: .es))
    #expect(!WordSetModel.isAvailable(for: .fr))
    #expect(!WordSetModel.isAvailable(for: .enDefinition))
  }
}

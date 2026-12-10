import Foundation
import GRDB
import Testing

@testable import EitangochoData

/// Flutter 版の test/db/app_database_migration_test.dart の移植。
/// 古い Flutter 版から直接 Swift 版に更新した利用者の DB を開けることを確かめる。
struct AppDatabaseMigrationTests {
  private func words(_ database: AppDatabase) throws -> [Word] {
    try database.writer.read { db in try Word.fetchAll(db, sql: "SELECT * FROM words") }
  }

  private func cacheCount(_ database: AppDatabase) throws -> Int {
    try database.writer.read { db in
      try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM dictionary_cache_entries") ?? 0
    }
  }

  private func userVersion(_ database: AppDatabase) throws -> Int {
    try database.writer.read { db in try AppDatabase.userVersion(db) }
  }

  @Test("v1 の DB を開くと deleted_words が追加され、既存の単語は残る")
  func upgradesFromV1() throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV1(db)
      try DriftSchemaFixtures.insertApple(db)
    }

    let database = try AppDatabase(queue)

    let word = try #require(try words(database).first)
    #expect(word.word == "apple")
    #expect(word.translationLanguage == "ja")
    #expect(try database.writer.read { try $0.tableExists("deleted_words") })
    #expect(try userVersion(database) == 11)
  }

  @Test("v2 の DB を開くと辞書キャッシュだけが空になり、単語は残る")
  func upgradesFromV2() throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV2(db)
      try DriftSchemaFixtures.insertApple(db)
      try DriftSchemaFixtures.insertAppleCache(db)
    }

    let database = try AppDatabase(queue)

    #expect(try words(database).map(\.word) == ["apple"])
    #expect(try cacheCount(database) == 0)
    #expect(try userVersion(database) == 11)
  }

  @Test("v3 の DB を開くと訳の言語の列が ja で追加され、辞書キャッシュが空になる")
  func upgradesFromV3() throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV2(db)
      try db.execute(sql: "PRAGMA user_version = 3")
      try DriftSchemaFixtures.insertApple(db)
      try DriftSchemaFixtures.insertAppleCache(db)
    }

    let database = try AppDatabase(queue)

    let word = try #require(try words(database).first)
    #expect(word.meaning == "りんご")
    #expect(word.translationLanguage == "ja")
    #expect(try cacheCount(database) == 0)
    #expect(try userVersion(database) == 11)
  }

  // v4 で列を足した後に v3 のアプリで開くと、列はそのまま user_version だけ
  // 3 に戻る(drift はダウングレードで何もせず版だけ書き戻す)。
  @Test("列が既にある v3 の DB も開け、辞書キャッシュが空になる")
  func upgradesFromV3WithColumn() throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV4(db, userVersion: 3)
      try DriftSchemaFixtures.insertApple(db)
      try DriftSchemaFixtures.insertAppleCache(db)
    }

    let database = try AppDatabase(queue)

    #expect(try words(database).first?.translationLanguage == "ja")
    #expect(try cacheCount(database) == 0)
    #expect(try userVersion(database) == 11)
  }

  @Test("v4〜v7 の DB を開くと辞書キャッシュが空になり、単語と訳の言語は残る", arguments: [
    (4, "蘋果", "zh-Hant"),
    (5, "manzana", "es"),
    (6, "蘋果", "zh-Hant"),
    (7, "manzana", "es"),
  ])
  func upgradesFromV4ToV7(version: Int, meaning: String, language: String) throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV4(db, userVersion: version)
      try DriftSchemaFixtures.insertApple(db, meaning: meaning, language: language)
      try DriftSchemaFixtures.insertAppleCache(db)
    }

    let database = try AppDatabase(queue)

    let word = try #require(try words(database).first)
    #expect(word.meaning == meaning)
    #expect(word.translationLanguage == language)
    #expect(try cacheCount(database) == 0)
    #expect(try userVersion(database) == 11)
  }

  @Test("v8 の DB を開くとグループの列が空で足され、単語と辞書キャッシュは残る")
  func upgradesV8() throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV4(db, userVersion: 8)
      try DriftSchemaFixtures.insertApple(db)
      try DriftSchemaFixtures.insertAppleCache(db)
    }

    let database = try AppDatabase(queue)

    #expect(try words(database).map(\.groupIds) == [[]])
    #expect(try cacheCount(database) == 1)
    #expect(try userVersion(database) == 11)
  }

  @Test("グループの列が既にある v8 の DB も開ける")
  func upgradesV8WithGroupColumn() throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV4(db, userVersion: 8)
      try db.execute(sql: #"ALTER TABLE "words" ADD COLUMN "group_ids" TEXT NOT NULL DEFAULT ''"#)
      try DriftSchemaFixtures.insertApple(db)
      try db.execute(sql: "UPDATE words SET group_ids = 'bookmark'")
    }

    let database = try AppDatabase(queue)

    #expect(try words(database).first?.isBookmarked == true)
  }

  @Test("v9 の DB を開くとグループの表が足され、単語と辞書キャッシュは残る")
  func upgradesV9() throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV4(db, userVersion: 9)
      try db.execute(sql: #"ALTER TABLE "words" ADD COLUMN "group_ids" TEXT NOT NULL DEFAULT ''"#)
      try DriftSchemaFixtures.insertApple(db)
      try DriftSchemaFixtures.insertAppleCache(db)
    }

    let database = try AppDatabase(queue)

    #expect(try words(database).count == 1)
    #expect(try cacheCount(database) == 1)
    #expect(try database.writer.read { db in try db.tableExists("word_groups") })
    #expect(try userVersion(database) == 11)
  }

  @Test("v10 の DB を開くとメモの列が空で足され、単語・グループ・辞書キャッシュは残る")
  func upgradesV10() throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV4(db, userVersion: 10)
      try db.execute(sql: #"ALTER TABLE "words" ADD COLUMN "group_ids" TEXT NOT NULL DEFAULT ''"#)
      try db.execute(
        sql: """
          CREATE TABLE "word_groups" ("id" TEXT NOT NULL PRIMARY KEY, "name" TEXT NOT NULL,
            "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL)
          """)
      try db.execute(sql: "INSERT INTO word_groups (id, name, created_at, updated_at) VALUES ('g1', 'TOEIC', 1, 1)")
      try DriftSchemaFixtures.insertApple(db)
      try DriftSchemaFixtures.insertAppleCache(db)
    }

    let database = try AppDatabase(queue)

    let word = try #require(try words(database).first)
    #expect(word.note == "")
    #expect(try cacheCount(database) == 1)
    #expect(try database.writer.read { db in try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM word_groups") } == 1)
    #expect(try userVersion(database) == 11)
  }

  @Test("メモの列が既にある v10 の DB も開ける")
  func upgradesV10WithNoteColumn() throws {
    let queue = try DriftSchemaFixtures.queue { db in
      try DriftSchemaFixtures.createV4(db, userVersion: 10)
      try db.execute(sql: #"ALTER TABLE "words" ADD COLUMN "group_ids" TEXT NOT NULL DEFAULT ''"#)
      try db.execute(sql: #"ALTER TABLE "words" ADD COLUMN "note" TEXT NOT NULL DEFAULT ''"#)
      try DriftSchemaFixtures.insertApple(db)
      try db.execute(sql: "UPDATE words SET note = 'memo'")
    }

    let database = try AppDatabase(queue)

    #expect(try words(database).first?.note == "memo")
    #expect(try userVersion(database) == 11)
  }

  @Test("v11 の DB は何も変えずに開く(辞書キャッシュもグループも残る)")
  func opensV11AsIs() async throws {
    let first = try AppDatabase.inMemory()
    try await first.wordGroupDao.insert(name: "TOEIC", id: "g1")
    try await first.writer.write { db in
      try db.execute(sql: "INSERT INTO dictionary_cache_entries (word, response_json, fetched_at) VALUES ('a', '{}', 1)")
    }

    let reopened = try AppDatabase(first.writer)

    #expect(try await reopened.wordGroupDao.getAll().map(\.id) == ["g1"])
    #expect(try cacheCount(reopened) == 1)
  }

  @Test("新規 DB は最新スキーマで作られ、GRDB の管理表は作らない")
  func createsFreshSchema() throws {
    let database = try AppDatabase.inMemory()

    let tables = try database.writer.read { db in
      try String.fetchAll(
        db, sql: "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name")
    }
    #expect(tables == ["deleted_words", "dictionary_cache_entries", "ejdict_entries", "word_groups", "words"])
    #expect(try userVersion(database) == 11)
  }

  @Test("新規 DB の列は drift の既定値で埋まる")
  func freshSchemaDefaults() throws {
    let database = try AppDatabase.inMemory()
    try database.writer.write { db in
      try db.execute(
        sql: "INSERT INTO words (word, japanese, created_at, updated_at) VALUES ('apple', 'りんご', 1, 2)")
    }

    let word = try #require(try words(database).first)
    #expect(word.ipa == "")
    #expect(word.partsOfSpeech == [])
    #expect(word.translationLanguage == "ja")
    #expect(word.isLearned == false)
    #expect(word.lastReviewedAt == nil)
    #expect(word.correctCount == 0)
    #expect(word.createdAt == Date(timeIntervalSince1970: 1))
    #expect(word.updatedAt == Date(timeIntervalSince1970: 2))
    #expect(word.note == "")
    #expect(word.groupIds == [])
  }
}

import Foundation
import GRDB
import Testing

@testable import EitangochoData

struct WordGroupDaoTests {
  let database: AppDatabase
  var dao: WordGroupDao { database.wordGroupDao }

  init() throws {
    database = try AppDatabase.inMemory()
  }

  static let base = Date(timeIntervalSince1970: 1_767_225_600)

  @Test("作った順に並び、名前は前後の空白を除いて保存する")
  func insertsInCreationOrder() async throws {
    try await dao.insert(name: " TOEIC ", id: "b", now: Self.base)
    try await dao.insert(name: "英検", id: "a", now: Self.base.addingTimeInterval(1))

    let groups = try await dao.getAll()
    #expect(groups.map(\.id) == ["b", "a"])
    #expect(groups.first?.name == "TOEIC")
    #expect(groups.first?.createdAt == Self.base)
  }

  @Test("名前の変更は updatedAt を進める")
  func renameAdvancesUpdatedAt() async throws {
    try await dao.insert(name: "TOEIC", id: "g", now: Self.base)

    try await dao.rename(id: "g", to: "TOEIC 800", now: Self.base.addingTimeInterval(60))

    let group = try #require(try await dao.getAll().first)
    #expect(group.name == "TOEIC 800")
    #expect(group.updatedAt == Self.base.addingTimeInterval(60))
    #expect(group.createdAt == Self.base)
  }

  @Test("削除したグループは一覧から消えるが、書き出し用には削除日時付きで残る")
  func deleteKeepsTombstone() async throws {
    try await dao.insert(name: "TOEIC", id: "g", now: Self.base)

    try await dao.delete(id: "g", now: Self.base.addingTimeInterval(60))

    #expect(try await dao.getAll().isEmpty)
    let all = try await dao.getAllIncludingDeleted()
    #expect(all.map(\.deletedAt) == [Self.base.addingTimeInterval(60)])
    #expect(all.first?.updatedAt == Self.base.addingTimeInterval(60))
  }

  @Test("findByName は大文字小文字・前後の空白を区別せず、削除済みと除外した ID は見ない")
  func findsByName() async throws {
    try await dao.insert(name: "TOEIC", id: "g1")
    try await dao.insert(name: "Old", id: "g2")
    try await dao.delete(id: "g2")

    #expect(try await dao.findByName(" toeic ")?.id == "g1")
    #expect(try await dao.findByName("TOEIC", excludingId: "g1") == nil)
    #expect(try await dao.findByName("old") == nil)
  }

  @Test("取り込みは ID ごとに updatedAt が新しい方を採る")
  func importKeepsNewer() async throws {
    try await dao.insert(name: "Local", id: "g1", now: Self.base.addingTimeInterval(10))
    try await dao.insert(name: "Local2", id: "g2", now: Self.base.addingTimeInterval(10))

    try await database.wordDao.importWords(
      inserts: [], updates: [],
      groups: [
        // 古い(負ける)
        WordGroup(id: "g1", name: "Old", createdAt: Self.base, updatedAt: Self.base),
        // 新しい削除(勝つ)
        WordGroup(
          id: "g2", name: "Local2", createdAt: Self.base, updatedAt: Self.base.addingTimeInterval(20),
          deletedAt: Self.base.addingTimeInterval(20)),
        // こちらに無い(足す)
        WordGroup(id: "g3", name: "Remote", createdAt: Self.base, updatedAt: Self.base),
      ])

    let groups = try await dao.getAll()
    #expect(groups.map(\.id) == ["g3", "g1"])
    #expect(groups.map(\.name) == ["Remote", "Local"])
  }
}

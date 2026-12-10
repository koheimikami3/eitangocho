import Foundation
import GRDB

/// word_groups(利用者が作るグループ)へのクエリを集約する。
///
/// 削除は行を消さず `deleted_at` を書く(同期で他の端末へ伝えるため)。画面に出すのは削除していないものだけ。
/// 名前の重複の抑止は WordDao の単語と同じく、このクエリを使うアプリ側の検証で行う。
public struct WordGroupDao: Sendable {
  let writer: any DatabaseWriter

  /// 作った順(同時刻は ID 順)。
  private static let liveGroupsSQL =
    "SELECT * FROM word_groups WHERE deleted_at IS NULL ORDER BY created_at, id"

  /// 削除していないグループを、変わるたびに流す。
  public func observeAll() -> AsyncValueObservation<[WordGroup]> {
    ValueObservation
      .tracking { db in try WordGroup.fetchAll(db, sql: Self.liveGroupsSQL) }
      .values(in: writer)
  }

  /// 削除していないグループを 1 回だけ読む。
  public func getAll() async throws -> [WordGroup] {
    try await writer.read { db in try WordGroup.fetchAll(db, sql: Self.liveGroupsSQL) }
  }

  /// 削除したものも含めた全件(書き出し・同期でクラウドへ送る用)。
  public func getAllIncludingDeleted() async throws -> [WordGroup] {
    try await writer.read { db in
      try WordGroup.fetchAll(db, sql: "SELECT * FROM word_groups ORDER BY created_at, id")
    }
  }

  /// 削除していないグループのうち、名前が同じもの(大文字小文字・前後の空白を区別しない)。
  /// `excludingId` を渡すとその 1 件を除いて探す(名前の変更で自分自身に当たらないため)。
  public func findByName(_ name: String, excludingId: String? = nil) async throws -> WordGroup? {
    let key = WordGroup.nameKey(name)
    return try await getAll().first { $0.id != excludingId && WordGroup.nameKey($0.name) == key }
  }

  /// グループを作る。名前は前後の空白を除いて書く。
  @discardableResult
  public func insert(name: String, id: String = UUID().uuidString, now: Date = .now) async throws -> WordGroup {
    // DB は秒で持つので、返す値も読み直したときと同じ秒にそろえる。
    let timestamp = DatabaseTimestamp.seconds(now)
    let date = DatabaseTimestamp.date(timestamp)
    let group = WordGroup(
      id: id, name: name.trimmingCharacters(in: .whitespacesAndNewlines), createdAt: date, updatedAt: date)
    try await writer.write { db in
      try db.execute(
        sql: "INSERT INTO word_groups (id, name, created_at, updated_at) VALUES (?, ?, ?, ?)",
        arguments: [group.id, group.name, timestamp, timestamp])
    }
    return group
  }

  /// 名前を変え、updatedAt を進める。
  public func rename(id: String, to name: String, now: Date = .now) async throws {
    try await writer.write { db in
      try db.execute(
        sql: "UPDATE word_groups SET name = ?, updated_at = ? WHERE id = ?",
        arguments: [name.trimmingCharacters(in: .whitespacesAndNewlines), DatabaseTimestamp.seconds(now), id])
    }
  }

  /// グループを削除する(deleted_at と updatedAt を書く)。
  ///
  /// 単語の `group_ids` に残った ID は書き換えない。消したグループは画面に出さないので害が無く、
  /// 消すたびに多数の単語の updatedAt を進める(同期で内容の競合に巻き込む)のを避けるため。
  public func delete(id: String, now: Date = .now) async throws {
    let timestamp = DatabaseTimestamp.seconds(now)
    try await writer.write { db in
      try db.execute(
        sql: "UPDATE word_groups SET deleted_at = ?, updated_at = ? WHERE id = ?",
        arguments: [timestamp, timestamp, id])
    }
  }

  /// 取り込み(同期・手動インポート)の適用。ID ごとに updatedAt が新しい方を採る(削除も 1 つの更新として扱う)。
  /// 単語の取り込みと同じトランザクションで書くため、`WordDao.importWords` から呼ぶ。
  static func applyImport(_ db: Database, _ groups: [WordGroup]) throws {
    for group in groups {
      let existing = try Int64.fetchOne(
        db, sql: "SELECT updated_at FROM word_groups WHERE id = ?", arguments: [group.id]
      ).map(DatabaseTimestamp.date)
      if let existing, group.updatedAt <= existing { continue }
      try db.execute(
        sql: """
          INSERT OR REPLACE INTO word_groups (id, name, created_at, updated_at, deleted_at)
          VALUES (?, ?, ?, ?, ?)
          """,
        arguments: [
          group.id, group.name, DatabaseTimestamp.seconds(group.createdAt),
          DatabaseTimestamp.seconds(group.updatedAt), group.deletedAt.map(DatabaseTimestamp.seconds),
        ])
    }
  }
}

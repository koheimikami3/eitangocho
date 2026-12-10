import Foundation
import GRDB

/// 登録単語(`words` テーブルの 1 行)。
///
/// 列の名前と型は Flutter 版(drift)の `Words` テーブルと同じ。同じ DB ファイルを
/// 両方の版が開けるよう、列を変えるときは追加だけにする(docs/design.md「データ・同期」)。
public struct Word: Identifiable, Hashable, Sendable {
  public var id: Int64
  public var word: String
  public var ipa: String

  /// 訳語(必須)。言語は利用者の訳の言語で、多くは日本語。
  ///
  /// **SQL の列名は `japanese` のまま**。iCloud 同期の JSON・既存端末の DB と
  /// 名前をそろえ続けるため、多言語化では列を言語ごとに増やさず使い回している
  /// (docs/design.md「多言語化」)。Swift 側の名前だけを中立にしている。
  public var meaning: String
  public var partsOfSpeech: [PartOfSpeech]
  public var exampleEn: String

  /// 英例文の訳。`meaning` と同じ理由で SQL の列名は `example_ja` のまま。
  public var exampleTranslation: String

  /// `meaning` / `exampleTranslation` の言語(TranslationLanguage の storageCode)。
  /// 知らない値も書き換えずに持つ(新しい版が足した言語を古い版で消さないため)。
  public var translationLanguage: String

  /// 辞書 API の発音 mp3 URL。取得をやめて常に空だが、既存データと
  /// iCloud 同期の JSON フォーマットを壊さないため残している。
  public var audioUrl: String
  public var isLearned: Bool

  /// クイズで最後に出題した日時。出題順(selectQuizQuestions)に使う。
  public var lastReviewedAt: Date?
  public var correctCount: Int
  public var createdAt: Date

  /// 内容を編集した日時。同期の競合解決に使うため、内容の変更では必ず更新する
  /// (クイズの回答では更新しない。WordDao.recordQuizResult)。
  public var updatedAt: Date

  /// 単語が属するグループの ID(並びは付けた順)。ブックマークは固定の ID のグループ(`WordGroup.bookmarkID`)。
  /// 知らない ID も書き換えずに持つ(新しい版が足したグループを古い版で消さないため)。
  public var groupIds: [String]

  /// 利用者が自由に書くメモ(覚え方など)。自動入力の対象にしない。
  public var note: String

  /// ブックマークか(ブックマークのグループに属するか)。
  public var isBookmarked: Bool { groupIds.contains(WordGroup.bookmarkID) }

  public init(
    id: Int64,
    word: String,
    ipa: String = "",
    meaning: String,
    partsOfSpeech: [PartOfSpeech] = [],
    exampleEn: String = "",
    exampleTranslation: String = "",
    translationLanguage: String = "ja",
    audioUrl: String = "",
    isLearned: Bool = false,
    lastReviewedAt: Date? = nil,
    correctCount: Int = 0,
    createdAt: Date,
    updatedAt: Date,
    groupIds: [String] = [],
    note: String = ""
  ) {
    self.id = id
    self.word = word
    self.ipa = ipa
    self.meaning = meaning
    self.partsOfSpeech = partsOfSpeech
    self.exampleEn = exampleEn
    self.exampleTranslation = exampleTranslation
    self.translationLanguage = translationLanguage
    self.audioUrl = audioUrl
    self.isLearned = isLearned
    self.lastReviewedAt = lastReviewedAt
    self.correctCount = correctCount
    self.createdAt = createdAt
    self.updatedAt = updatedAt
    self.groupIds = groupIds
    self.note = note
  }
}

/// 単語を分けるグループ(`word_groups` テーブルの 1 行。利用者が作るもの)。
///
/// ブックマークは、最初からある消せないグループとして扱う(写真アプリのお気に入りアルバムと同じ考え方)。
/// ブックマークはこの表に行を持たず、固定の ID(`bookmarkID`)だけで表す。
/// 単語の側はどちらも同じ `group_ids` の列で持つ。
public struct WordGroup: Identifiable, Hashable, Sendable {
  /// ブックマークのグループの ID。同期の JSON にも書くので変えない。
  public static let bookmarkID = "bookmark"

  /// 名前の最大の文字数(前後の空白を除いた長さ)。
  public static let maxNameLength = 20

  /// 端末をまたいで同じグループを指す ID(UUID の文字列)。消したグループの ID は再利用しない。
  public var id: String
  public var name: String
  public var createdAt: Date

  /// 名前の変更・削除の日時。同期では ID ごとにこれが新しい方を採る。
  public var updatedAt: Date

  /// 削除した日時。消したことを同期で伝えるため、行は消さずに残す(トゥームストーン)。
  public var deletedAt: Date?

  public init(id: String, name: String, createdAt: Date, updatedAt: Date, deletedAt: Date? = nil) {
    self.id = id
    self.name = name
    self.createdAt = createdAt
    self.updatedAt = updatedAt
    self.deletedAt = deletedAt
  }

  /// `group_ids` の列の値(CSV)を ID の並びにする。品詞の列と同じ形。
  public static func decodeIds(_ csv: String) -> [String] {
    csv.split(separator: ",").map(String.init)
  }

  /// ID の並びを `group_ids` の列の値(CSV)にする。
  public static func encodeIds(_ ids: [String]) -> String {
    ids.joined(separator: ",")
  }

  /// 名前の重複の判定に使うキー(前後の空白を除き、大文字小文字を区別しない)。
  public static func nameKey(_ name: String) -> String {
    name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
  }
}

extension WordGroup: FetchableRecord {
  public init(row: Row) {
    let deletedAt: Int64? = row["deleted_at"]
    self.init(
      id: row["id"],
      name: row["name"],
      createdAt: DatabaseTimestamp.date(row["created_at"]),
      updatedAt: DatabaseTimestamp.date(row["updated_at"]),
      deletedAt: deletedAt.map(DatabaseTimestamp.date))
  }
}

extension Word: FetchableRecord {
  public init(row: Row) {
    let lastReviewedAt: Int64? = row["last_reviewed_at"]
    self.init(
      id: row["id"],
      word: row["word"],
      ipa: row["ipa"],
      meaning: row["japanese"],
      partsOfSpeech: PartOfSpeech.decodeList(row["parts_of_speech"]),
      exampleEn: row["example_en"],
      exampleTranslation: row["example_ja"],
      translationLanguage: row["translation_language"],
      audioUrl: row["audio_url"],
      isLearned: row["is_learned"],
      lastReviewedAt: lastReviewedAt.map(DatabaseTimestamp.date),
      correctCount: row["correct_count"],
      createdAt: DatabaseTimestamp.date(row["created_at"]),
      updatedAt: DatabaseTimestamp.date(row["updated_at"]),
      groupIds: WordGroup.decodeIds((row["group_ids"] as String?) ?? ""),
      note: (row["note"] as String?) ?? ""
    )
  }
}

/// 削除済み単語のログ(トゥームストーン、`deleted_words` テーブルの 1 行)。
///
/// スナップショット同期は「相手にあって自分に無い単語は追加」でマージするため、
/// words から消しただけでは、次の同期で相手のスナップショットから復活する。
/// 削除した事実をここに残し、`deletedAt` と相手の updatedAt を比べて判断する。
public struct DeletedWord: Hashable, Sendable {
  /// 削除された単語。trim + 小文字化したキーで持つ(WordDao.matchKey)。
  public var word: String
  public var deletedAt: Date

  public init(word: String, deletedAt: Date) {
    self.word = word
    self.deletedAt = deletedAt
  }
}

extension DeletedWord: FetchableRecord {
  public init(row: Row) {
    self.init(word: row["word"], deletedAt: DatabaseTimestamp.date(row["deleted_at"]))
  }
}

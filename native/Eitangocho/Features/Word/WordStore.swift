import EitangochoData
import Foundation
import Observation
import OSLog

/// 登録単語と利用者が作ったグループの一覧を DB から見張り、画面に配る(Flutter 版の wordListProvider)。
/// 学習済みの切り替え・編集・削除、グループの作成・変更もここから DB に書く(画面から DB を直接触らない)。
///
/// グループを別の Store にしないのは、使う画面(全単語・編集・登録・クイズ)がどれも単語の一覧と一緒に使い、
/// 語数もここの単語から数えるため。
@Observable
final class WordStore {
  /// 登録日の新しい順の全件。
  private(set) var words: [Word] = []

  /// 利用者が作ったグループ(削除したものを除く、作った順)。ブックマークは含まない。
  private(set) var groups: [WordGroup] = []

  /// 初回の読み込みが終わったか。終わる前に空の状態(「単語がまだありません」)を
  /// 一瞬出さないよう、画面はこれが false の間は読み込み中の表示を出す。
  private(set) var isLoaded = false
  /// 一覧を読めずに終わったか(起動の画面を閉じる判定に使う)。
  private(set) var loadFailed = false

  @ObservationIgnored let dao: WordDao
  @ObservationIgnored private let groupDao: WordGroupDao
  @ObservationIgnored private let analytics: AnalyticsLogger
  @ObservationIgnored private var observation: Task<Void, Never>?
  @ObservationIgnored private var groupObservation: Task<Void, Never>?

  @ObservationIgnored private var hasLoggedCardFlip = false

  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "words")

  init(dao: WordDao, groupDao: WordGroupDao, analytics: AnalyticsLogger) {
    self.dao = dao
    self.groupDao = groupDao
    self.analytics = analytics
  }

  /// 見張りを始める。アプリが生きている間ずっと続ける。
  func start() {
    guard observation == nil else { return }
    let values = dao.observeAll()
    observation = Task { [weak self] in
      do {
        for try await words in values {
          self?.words = words
          self?.isLoaded = true
        }
      } catch {
        Self.logger.error("単語の一覧を読めない: \(String(describing: error), privacy: .public)")
        self?.loadFailed = true
      }
    }
    let groupValues = groupDao.observeAll()
    groupObservation = Task { [weak self] in
      do {
        for try await groups in groupValues { self?.groups = groups }
      } catch {
        Self.logger.error("グループの一覧を読めない: \(String(describing: error), privacy: .public)")
      }
    }
  }

  // MARK: - グループ

  /// 絞り込み・出題元に選んでいるグループの ID を、今もあるものに限る(ほかの端末で消されたら nil)。
  /// ブックマークは消えないのでそのまま返す。
  func liveGroupFilter(_ groupId: String?) -> String? {
    guard let groupId else { return nil }
    if groupId == WordGroup.bookmarkID || groups.contains(where: { $0.id == groupId }) { return groupId }
    return nil
  }

  /// グループの名前を確かめる。前後の空白を除いて空・長すぎ・ほかのグループと重複なら理由を返す。
  /// `excluding` は名前を変えるグループ自身(自分の名前と重複扱いにしない)。
  func validateGroupName(_ name: String, excluding id: String? = nil) -> GroupNameError? {
    let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.isEmpty { return .empty }
    if trimmed.count > WordGroup.maxNameLength { return .tooLong }
    let key = WordGroup.nameKey(trimmed)
    if groups.contains(where: { $0.id != id && WordGroup.nameKey($0.name) == key }) { return .duplicate }
    return nil
  }

  /// 利用者のグループに 1 つでも入っている単語の数(計測用。消したグループの ID は単語に残るので数えない)。
  var groupedWordCount: Int {
    let ids = Set(groups.map(\.id))
    return words.count { !ids.isDisjoint(with: $0.groupIds) }
  }

  /// 未購入の人がグループを作ろうとして、Pro の案内を出すとき(計測用)。`screen` は押した画面。
  func groupCreateLocked(screen: GroupScreen) {
    analytics.logGroupCreateLockedTapped(screen: screen)
  }

  /// グループを作る。作れたらそのグループ(名前は呼び出し側が `validateGroupName` で確かめておく)。
  /// `screen` は作った画面(計測用)。
  func createGroup(named name: String, screen: GroupScreen) async -> WordGroup? {
    do {
      let group = try await groupDao.insert(name: name)
      analytics.logGroupCreated(screen: screen)
      return group
    } catch {
      Self.logger.error("グループを作れない: \(String(describing: error), privacy: .public)")
      return nil
    }
  }

  func renameGroup(_ group: WordGroup, to name: String) async -> Bool {
    await perform { try await groupDao.rename(id: group.id, to: name) }
  }

  /// グループを消す。単語は消さない(単語に残る ID は WordGroupDao.delete の説明のとおり書き換えない)。
  func deleteGroup(_ group: WordGroup) async {
    await perform { try await groupDao.delete(id: group.id) }
  }

  /// 一覧・カードの「覚えた」チェックの操作(Flutter 版の toggleWordLearned)。
  ///
  /// 学習中・全単語の画面が同じことをするため 1 つにまとめる(計測の送り忘れを防ぐ)。
  /// クイズの「忘れていた」による学習中への戻しはユーザーの操作ではないので、ここを通さない。
  /// `isUndo` は学習中のカードの「元に戻す」から呼んだか(計測用)。
  @discardableResult
  func setLearned(_ word: Word, _ isLearned: Bool, isUndo: Bool = false) async -> Bool {
    analytics.logWordLearnedToggled(word, isLearned: isLearned, isUndo: isUndo)
    return await perform { try await dao.setLearned(id: word.id, isLearned) }
  }

  /// 学習中のカードを裏返したとき(計測用)。何度も裏返すものなので、起動ごとに最初の 1 回だけ送る。
  func cardFlipped() {
    guard !hasLoggedCardFlip else { return }
    hasLoggedCardFlip = true
    analytics.logCardFlipped()
  }

  /// カード・一覧の 🔖 の操作。学習中・全単語の画面が同じことをするため 1 つにまとめる(`setLearned` と同じ)。
  /// `view` は押した画面(計測用)。
  func setBookmarked(_ word: Word, _ isBookmarked: Bool, screen: BookmarkScreen) async {
    analytics.logWordBookmarkToggled(isBookmarked: isBookmarked, screen: screen)
    await perform { try await dao.setBookmarked(id: word.id, isBookmarked) }
  }

  /// 同じ単語が他に登録されていれば返す(編集で単語名を既存の単語に書き換えさせないため)。
  func duplicate(of word: String, excluding id: Int64? = nil) async -> Word? {
    do {
      return try await dao.findByWord(word, excludingId: id)
    } catch {
      Self.logger.error("重複の確認に失敗: \(String(describing: error), privacy: .public)")
      return nil
    }
  }

  /// 編集を保存する。書けなかったら false(編集ダイアログは入力を残して開いたままにする)。
  func update(_ word: Word, _ edit: WordEdit) async -> Bool {
    let saved = await perform { try await dao.updateWord(id: word.id, edit) }
    if saved, let groupIds = edit.groupIds { logGroupChange(from: word.groupIds, to: groupIds) }
    return saved
  }

  /// 編集で単語のグループを変えたことを送る。今ある利用者のグループだけで比べる
  /// (ブックマークと、消したグループの残った ID を、付け外しに数えないため)。
  private func logGroupChange(from before: [String], to after: [String]) {
    let ids = Set(groups.map(\.id))
    let before = ids.intersection(before)
    let after = ids.intersection(after)
    if !after.isSubset(of: before) { analytics.logWordGroupChanged(.added, screen: .wordEdit) }
    if !before.isSubset(of: after) { analytics.logWordGroupChanged(.removed, screen: .wordEdit) }
  }

  /// 削除の確認ダイアログで「削除」を押したとき。
  func delete(_ word: Word) async {
    analytics.logWordDeleted(word)
    await perform { try await dao.deleteWord(id: word.id) }
  }

  /// 書き込みを行い、できたかを返す。失敗はログに残す。
  @discardableResult
  private func perform(_ operation: () async throws -> Void) async -> Bool {
    do {
      try await operation()
      return true
    } catch {
      Self.logger.error("単語の書き込みに失敗: \(String(describing: error), privacy: .public)")
      return false
    }
  }
}

/// グループの名前が使えない理由。
enum GroupNameError: Equatable, Sendable {
  case empty
  case tooLong
  case duplicate
}

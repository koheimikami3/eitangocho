import EitangochoData
import EitangochoWordInfo
import Foundation
import Observation
import OSLog

/// 単語セット(CEFR レベル別)から、よく使う順に次の `batchSize` 語を学習中に足す(iOS の 0 語の画面から開く)。
///
/// 訳・IPA・品詞・例文は同梱の事前生成辞書から引くので、通信しない。辞書が訳を持つ言語
/// (`PrebuiltDictionary.covers`)でしか入口を出さない。
/// 「次の語」は、登録済みの語・削除ログにある語(消した語をセットから戻さない)・足すときに印を外した語を
/// 除いた先頭から取る。
@Observable
final class WordSetModel {
  /// 1 回に足す語数(無料のクイズ 2 回分。一度に多く入れて学習中の一覧を埋めないため)。
  static let batchSize = 20
  /// UserDefaults のキー。足すときに印を外した語(知っている語)の同一判定キーを [String] で持つ。
  /// 端末にだけ置き、iCloud では同期しない(外した語が次から出ないだけで、単語のデータではないため)。
  static let skippedKey = "wordSetSkipped"

  /// レベルごとの、まだ足していない語数。`load()` が終わるまでは空。
  private(set) var remaining: [WordSetLevel: Int] = [:]

  @ObservationIgnored private let dao: WordDao
  @ObservationIgnored private let catalog: WordSetCatalog
  @ObservationIgnored private let dictionary: PrebuiltDictionary
  @ObservationIgnored private let analytics: AnalyticsLogger
  @ObservationIgnored private let currentLanguage: () -> TranslationLanguage
  @ObservationIgnored private let defaults: UserDefaults
  @ObservationIgnored private var busy = false

  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "word-sets")

  init(
    dao: WordDao, analytics: AnalyticsLogger, catalog: WordSetCatalog = .bundled,
    dictionary: PrebuiltDictionary = .bundled, defaults: UserDefaults = .standard,
    currentLanguage: @escaping () -> TranslationLanguage
  ) {
    self.dao = dao
    self.analytics = analytics
    self.catalog = catalog
    self.dictionary = dictionary
    self.currentLanguage = currentLanguage
    self.defaults = defaults
  }

  /// 単語セットを出せる訳の言語か(辞書が訳を持つ言語だけ)。
  static func isAvailable(for language: TranslationLanguage) -> Bool {
    PrebuiltDictionary.covers(language)
  }

  /// レベルごとの残りの語数を数える。
  func load() async {
    guard let excluded = await excludedKeys() else { return }
    var counts: [WordSetLevel: Int] = [:]
    for level in WordSetLevel.allCases {
      counts[level] = await catalog.words(level).count { !excluded.contains($0) }
    }
    remaining = counts
  }

  /// `level` の次の語を足し、足した語数を返す(足せなかったら 0)。
  @discardableResult
  func add(_ level: WordSetLevel, now: Date = .now) async -> Int {
    await add(level, words: nextWords(level), now: now)
  }

  /// シートでレベルを開いたときの、次に入る語(`nextWords`)。出せる語があれば開いたことを送る。
  func open(_ level: WordSetLevel) async -> [NewWord] {
    let next = await nextWords(level)
    if !next.isEmpty { analytics.logWordSetLevelOpened(level) }
    return next
  }

  /// `level` の次に入る `batchSize` 語(辞書から引いた登録内容)。よく使う順。読めなければ空。
  func nextWords(_ level: WordSetLevel) async -> [NewWord] {
    guard let excluded = await excludedKeys() else { return [] }
    let language = currentLanguage()
    var news: [NewWord] = []
    for word in await catalog.words(level) where !excluded.contains(word) {
      // 見出しはすべて辞書にあるが、韓国語のように語によって訳の無い言語では引けないことがあるので、飛ばして次で埋める
      guard let entry = await dictionary.lookup(word, language: language) else { continue }
      news.append(
        NewWord(
          word: word, meaning: entry.meaning, ipa: entry.ipa,
          partsOfSpeech: entry.partsOfSpeech.isEmpty ? [.other] : entry.partsOfSpeech,
          exampleEn: entry.exampleEn, exampleTranslation: entry.exampleTranslation,
          translationLanguage: language.storageCode))
      if news.count == Self.batchSize { break }
    }
    return news
  }

  /// `nextWords` で出した語のうち、選んだもの(`words`)を足し、足した語数を返す(足せなかったら 0)。
  /// `skipped`(印を外した語)は覚えておき、次から出さない。足せなかったときは覚えない。
  @discardableResult
  func add(_ level: WordSetLevel, words news: [NewWord], skipped: [String] = [], now: Date = .now) async -> Int {
    guard !busy, !news.isEmpty else { return 0 }
    busy = true
    defer { busy = false }
    do {
      // 一覧は登録日時の新しい順(同時刻は後に足した語が先)なので、逆順に足していちばんよく使う語を先頭に出す
      try await dao.insertWords(news.reversed(), now: now)
    } catch {
      Self.logger.error("単語セットを足せない: \(String(describing: error), privacy: .public)")
      return 0
    }
    if !skipped.isEmpty {
      let keys = Set(defaults.stringArray(forKey: Self.skippedKey) ?? []).union(skipped.map(WordDao.matchKey))
      defaults.set(keys.sorted(), forKey: Self.skippedKey)
    }
    analytics.logWordSetAdded(level: level, count: news.count, skipped: skipped.count)
    await load()
    return news.count
  }

  /// 足さない語の同一判定キー(登録済み + 削除ログ + 印を外した語)。読めなければ nil(足さない)。
  private func excludedKeys() async -> Set<String>? {
    do {
      let registered = try await dao.getAll().map { WordDao.matchKey($0.word) }
      let deleted = try await dao.getDeletions().map(\.word)
      let skipped = defaults.stringArray(forKey: Self.skippedKey) ?? []
      return Set(registered).union(deleted).union(skipped)
    } catch {
      Self.logger.error("登録済みの単語を読めない: \(String(describing: error), privacy: .public)")
      return nil
    }
  }
}

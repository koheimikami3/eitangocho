import EitangochoData
import Foundation
import OSLog

/// 同梱の事前生成辞書(`Resources/prebuilt-dictionary.json`)の 1 語。
public struct PrebuiltEntry: Equatable, Sendable {
  /// 辞書の見出し。固有名詞(Japan・New York)は大文字を含む表記で、それ以外は小文字。
  public var headword: String
  public var ipa: String
  public var partsOfSpeech: [PartOfSpeech]
  public var meaning: String
  public var exampleEn: String
  public var exampleTranslation: String
}

/// 同梱の事前生成辞書。頻出語の IPA・品詞・訳・例文(訳付き)を開発時に作って同梱したもの。
///
/// 中身は tool/dictgen の build_bundle.py が書き出す(作り方と範囲は tool/dictgen を参照)。
/// 訳と例文の訳は日本語・繁体字・韓国語を持つ。それ以外の訳の言語では引かない。
/// 韓国語は全語には無いので省略可で読み、無い語は載っていない語と同じに扱う(今の取得経路に任せる)。
///
/// 見出しは小文字だが、固有名詞は大文字を含む表記のまま持つ(Guinea と guinea のように、同じ綴りの小文字の語と
/// 意味が違うものがあるため)。引くときは入力の表記 → 小文字 → 大文字・小文字を区別しない、の順に探す。
///
/// 約 8 MB あるので起動時には読まず、最初に引いたときに読み込んで持ち続ける。
public actor PrebuiltDictionary {
  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "prebuilt-dictionary")

  /// 読める形の版(build_bundle.py の VERSION)。違う版のファイルは読まない。
  static let supportedVersion = 1

  private let load: @Sendable () throws -> Data
  private var words: [String: Word]?
  /// 大文字を含む見出しの、小文字 → 見出し(japan → Japan)。辞書と一緒に作る。
  private var casedHeadwords: [String: String] = [:]

  /// アプリに同梱した辞書。
  public static let bundled = PrebuiltDictionary {
    guard let url = Bundle.module.url(forResource: "prebuilt-dictionary", withExtension: "json") else {
      throw CocoaError(.fileNoSuchFile)
    }
    return try Data(contentsOf: url)
  }

  /// `load` は最初に引いたときに 1 回だけ呼ぶ(テストでは JSON を直接渡す)。
  public init(load: @escaping @Sendable () throws -> Data) {
    self.load = load
  }

  /// 見出し語(trim 済み。大文字・小文字はどちらでもよい)の値を `language` で返す。辞書に無い語・対象外の言語は nil。
  public func lookup(_ word: String, language: TranslationLanguage) -> PrebuiltEntry? {
    // 対象外の言語では、使わない辞書(約 8 MB)を読み込まない
    guard Self.covers(language), let headword = resolve(word), let entry = loadedWords()[headword],
      let translation = entry.translation(language)
    else {
      return nil
    }
    return PrebuiltEntry(
      headword: headword,
      ipa: entry.ipa,
      partsOfSpeech: entry.pos.compactMap(PartOfSpeech.init(rawValue:)),
      meaning: translation.meaning,
      exampleEn: entry.exampleEn,
      exampleTranslation: translation.exampleTranslation)
  }

  /// 辞書が訳を持つ言語か(韓国語は語によって無いが、辞書の対象の言語に含める)。
  public static func covers(_ language: TranslationLanguage) -> Bool {
    switch language {
    case .ja, .zhHant, .ko: true
    case .es, .fr, .enDefinition: false
    }
  }

  /// 見出しがあるか(言語を問わない)。綴りの候補を出すかを決めるのに使う。
  public func contains(_ word: String) -> Bool {
    resolve(word) != nil
  }

  /// 辞書の見出しの表記(言語を問わない)。無ければ nil。発音の音声は見出しごとに作ってあるので、そのファイルを引くのに使う。
  public func headword(for word: String) -> String? {
    resolve(word)
  }

  /// 入力の表記 → 小文字 → 大文字・小文字を区別しない、の順に探した見出し。無ければ nil。
  /// 小文字を先に見るのは、Turkey と入力しても小文字の turkey(七面鳥 / トルコ)を引くため。
  /// 大文字の見出しだけの語(Japan)は、japan と入力しても引ける。
  private func resolve(_ word: String) -> String? {
    let words = loadedWords()
    if words[word] != nil { return word }
    let lowercased = word.lowercased()
    if words[lowercased] != nil { return lowercased }
    return casedHeadwords[lowercased]
  }

  /// 綴りが近い見出し(空白を含まない語だけ)を、近い順に最大 `limit` 語返す。綴りの誤りの候補に使う。
  ///
  /// 許す違いは 5 文字以下の語で 1 文字、6 文字以上で 2 文字まで(短い語に 2 文字違いを許すと、
  /// 関係のない語ばかりになるため)。同じ近さなら先頭の文字が同じ語を先にする(打ち間違いは
  /// 先頭より途中に起きやすいため)。
  public func nearestHeadwords(to word: String, limit: Int) -> [String] {
    let target = Array(word)
    let maxDistance = target.count <= 5 ? 1 : 2
    var found: [(word: String, distance: Int, sameFirst: Bool)] = []
    for headword in loadedWords().keys where !headword.contains(" ") && headword.lowercased() != word {
      // 大文字の見出し(Japan)も小文字で比べる(大文字・小文字の違いを綴りの違いに数えない)
      let candidate = Array(headword.lowercased())
      guard abs(candidate.count - target.count) <= maxDistance else { continue }
      let distance = Self.editDistance(target, candidate)
      if distance <= maxDistance {
        found.append((headword, distance, candidate.first == target.first))
      }
    }
    return found
      .sorted { ($0.distance, $0.sameFirst ? 0 : 1, $0.word) < ($1.distance, $1.sameFirst ? 0 : 1, $1.word) }
      .prefix(limit)
      .map(\.word)
  }

  /// 文字の挿入・削除・置換と、隣り合う 2 文字の入れ替えを 1 と数える編集距離。
  /// 入れ替え(recieve → receive)は打ち間違いでよく起きるので、2 ではなく 1 と数える。
  static func editDistance(_ a: [Character], _ b: [Character]) -> Int {
    if a.isEmpty { return b.count }
    if b.isEmpty { return a.count }
    var table = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
    for i in 0...a.count { table[i][0] = i }
    for j in 0...b.count { table[0][j] = j }
    for i in 1...a.count {
      for j in 1...b.count {
        let cost = a[i - 1] == b[j - 1] ? 0 : 1
        table[i][j] = min(table[i - 1][j] + 1, table[i][j - 1] + 1, table[i - 1][j - 1] + cost)
        if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] {
          table[i][j] = min(table[i][j], table[i - 2][j - 2] + 1)
        }
      }
    }
    return table[a.count][b.count]
  }

  /// 読めなかったら空の辞書として扱う(自動入力は今までの取得経路で続けられる)。
  private func loadedWords() -> [String: Word] {
    if let words { return words }
    var loaded: [String: Word] = [:]
    do {
      let file = try JSONDecoder().decode(File.self, from: try load())
      if file.version == Self.supportedVersion {
        loaded = file.words
      } else {
        Self.logger.error("事前生成辞書の版が違う: \(file.version)")
      }
    } catch {
      Self.logger.error("事前生成辞書を読めない: \(String(describing: error), privacy: .public)")
    }
    words = loaded
    for headword in loaded.keys where headword != headword.lowercased() {
      casedHeadwords[headword.lowercased()] = headword
    }
    return loaded
  }

  private struct File: Decodable {
    let version: Int
    let words: [String: Word]
  }

  private struct Word: Decodable {
    let ipa: String
    let pos: [String]
    let exampleEn: String
    let ja: Translation
    let zhHant: Translation
    let ko: Translation?

    func translation(_ language: TranslationLanguage) -> Translation? {
      switch language {
      case .ja: ja
      case .zhHant: zhHant
      case .ko: ko
      case .es, .fr, .enDefinition: nil
      }
    }
  }

  private struct Translation: Decodable {
    let meaning: String
    let exampleTranslation: String
  }
}

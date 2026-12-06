import Foundation
import OSLog

/// 単語セットのレベル(CEFR)。`rawValue` は word-sets.json のキーで、計測の値にも使う。
public enum WordSetLevel: String, CaseIterable, Sendable {
  case a1, a2, b1, b2, c1, c2
}

/// 同梱の単語セット(`Resources/word-sets.json`)。CEFR のレベルごとの見出しを、よく使う順に並べたもの。
///
/// 中身は tool/dictgen の build_word_sets.py が書き出す(範囲・並べ方はそちらを参照)。
/// 見出しはすべて事前生成辞書にある語で、訳・IPA・例文は `PrebuiltDictionary` から引く。
/// 単語セットを開いたときにだけ要るので、起動時には読まず、最初に引いたときに読み込んで持ち続ける。
public actor WordSetCatalog {
  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "word-sets")

  /// 読める形の版(build_word_sets.py の VERSION)。違う版のファイルは読まない。
  static let supportedVersion = 1

  private let load: @Sendable () throws -> Data
  private var levels: [String: [String]]?

  /// アプリに同梱した単語セット。
  public static let bundled = WordSetCatalog {
    guard let url = Bundle.module.url(forResource: "word-sets", withExtension: "json") else {
      throw CocoaError(.fileNoSuchFile)
    }
    return try Data(contentsOf: url)
  }

  /// `load` は最初に引いたときに 1 回だけ呼ぶ(テストでは JSON を直接渡す)。
  public init(load: @escaping @Sendable () throws -> Data) {
    self.load = load
  }

  /// `level` の見出し(trim・小文字化済み)をよく使う順に返す。読めなかったときは空。
  public func words(_ level: WordSetLevel) -> [String] {
    loadedLevels()[level.rawValue] ?? []
  }

  /// 読めなかったら空として扱う(単語セットから足せないだけで、ほかの機能は続けられる)。
  private func loadedLevels() -> [String: [String]] {
    if let levels { return levels }
    var loaded: [String: [String]] = [:]
    do {
      let file = try JSONDecoder().decode(File.self, from: try load())
      if file.version == Self.supportedVersion {
        loaded = file.levels
      } else {
        Self.logger.error("単語セットの版が違う: \(file.version)")
      }
    } catch {
      Self.logger.error("単語セットを読めない: \(String(describing: error), privacy: .public)")
    }
    levels = loaded
    return loaded
  }

  private struct File: Decodable {
    let version: Int
    let levels: [String: [String]]
  }
}

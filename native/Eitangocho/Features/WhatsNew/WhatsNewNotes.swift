import Foundation
import OSLog

/// アップデート後に出す変更点の文面(同梱の `WhatsNew.json`)。
///
/// 中身はストアのリリースノートと同じ文面で、リリース作業で版ごとに足す(docs/release.md)。
/// xcstrings にしないのは、版が増えるたびに文言のキーとそれを読むコードを足さずに済ませるため。
///
/// 形は「版 → OS → 言語 → 行」。版・OS・言語のどれかが無ければ、その組み合わせでは出さない。
/// 不具合の修正だけの版・言語(3.2.0 の英・西・仏など)は、リリース作業で入れないことで出さないようにする。
struct WhatsNewNotes: Equatable {
  /// 文面を分ける OS。ストアの文面が OS で違う版があるため(docs/release-notes.md)。
  enum Platform: String, CaseIterable {
    case ios
    case macos

    static var current: Platform {
      #if os(iOS)
        .ios
      #else
        .macos
      #endif
    }
  }

  /// 版 → OS(`Platform` の rawValue)→ 言語(`AppLocale.Language` の rawValue)→ 行。
  let entries: [String: [String: [String: [String]]]]

  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "whatsNew")

  /// 同梱の文面。読めなければ nil(変更点を出さないだけで、アプリは止めない)。
  static let bundled: WhatsNewNotes? = {
    guard let url = Bundle.main.url(forResource: "WhatsNew", withExtension: "json") else {
      logger.error("WhatsNew.json が見つかりません")
      return nil
    }
    do {
      return try decode(Data(contentsOf: url))
    } catch {
      logger.error("WhatsNew.json を読めませんでした: \(String(describing: error), privacy: .public)")
      return nil
    }
  }()

  static func decode(_ data: Data) throws -> WhatsNewNotes {
    WhatsNewNotes(entries: try JSONDecoder().decode([String: [String: [String: [String]]]].self, from: data))
  }

  /// その版・OS・言語の行。無い・空なら nil。
  func lines(version: String, platform: Platform, language: AppLocale.Language) -> [String]? {
    guard let lines = entries[version]?[platform.rawValue]?[language.rawValue], !lines.isEmpty else { return nil }
    return lines
  }

  /// いちばん新しい版(診断画面から今すぐ出すときに使う)。
  var latestVersion: String? {
    entries.keys.max { $0.compare($1, options: .numeric) == .orderedAscending }
  }
}

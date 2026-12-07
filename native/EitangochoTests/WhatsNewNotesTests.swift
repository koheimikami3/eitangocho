import Foundation
import Testing

@testable import Eitangocho

/// 同梱の変更点の文面(WhatsNew.json)。リリース作業で手で足すので、書き損じをここで拾う。
struct WhatsNewNotesTests {
  @Test func 同梱の文面が読める() throws {
    #expect(try #require(WhatsNewNotes.bundled).latestVersion != nil)
  }

  @Test func 版_OS_言語の名前がすべて読める値で行が空でない() throws {
    let notes = try #require(WhatsNewNotes.bundled)
    for (version, platforms) in notes.entries {
      let parts = version.split(separator: ".")
      #expect(parts.count == 3 && parts.allSatisfy { Int($0) != nil }, "\(version)")
      for (platform, languages) in platforms {
        #expect(WhatsNewNotes.Platform(rawValue: platform) != nil, "\(version) \(platform)")
        for (language, lines) in languages {
          #expect(AppLocale.Language(rawValue: language) != nil, "\(version) \(platform) \(language)")
          #expect(!lines.isEmpty && lines.allSatisfy { !$0.isEmpty }, "\(version) \(platform) \(language)")
        }
      }
    }
  }

  @Test func いちばん新しい版は数の大きさで選ぶ() {
    let notes = WhatsNewNotes(entries: ["3.9.0": [:], "3.10.0": [:], "3.2.0": [:]])
    #expect(notes.latestVersion == "3.10.0")
  }
}

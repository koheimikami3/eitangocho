import EitangochoData
import Foundation
import Testing

@testable import Eitangocho

/// アップデート後の最初の起動で変更点を出すかの判定(ProPrompterTests と同じ組み方)。
@MainActor
final class WhatsNewPrompterTests {
  private let suiteName = "WhatsNewPrompterTests-\(UUID().uuidString)"
  private let defaults: UserDefaults

  private let notes = WhatsNewNotes(entries: [
    "3.3.0": ["ios": ["ja": ["リマインダーを追加しました。", "細かな不具合を修正しました。"]]]
  ])

  init() {
    defaults = UserDefaults(suiteName: suiteName)!
  }

  deinit {
    UserDefaults().removePersistentDomain(forName: suiteName)
  }

  private func makePrompter(version: String = "3.3.0", language: AppLocale.Language = .ja) -> WhatsNewPrompter {
    WhatsNewPrompter(notes: notes, defaults: defaults, currentVersion: version, platform: .ios, language: language)
  }

  /// この起動で引き継いだ・新規として始めたときの結果。記録の型は外から作れないので JSON から作る。
  private func performed(_ kind: DatabaseImportRecord.Kind) throws -> DatabaseImportOutcome {
    let json = #"{"kind":"\#(kind.rawValue)","importedAt":0,"sourceSidecars":[]}"#
    return .performed(try JSONDecoder().decode(DatabaseImportRecord.self, from: Data(json.utf8)))
  }

  @Test func 新規インストールでは出さずに版を記録する() throws {
    let prompter = makePrompter()
    #expect(prompter.linesToShow(importOutcome: try performed(.freshInstall)) == nil)
    #expect(prompter.lastVersion == "3.3.0")
  }

  @Test func 記録が無くても前の起動までに使っていれば出す() {
    #expect(makePrompter().linesToShow(importOutcome: .alreadyImported(nil))?.count == 2)
  }

  @Test func Flutter版から引き継いだ起動でも出す() throws {
    #expect(makePrompter().linesToShow(importOutcome: try performed(.imported)) != nil)
  }

  @Test func 同じ版では2回目を出さない() {
    let prompter = makePrompter()
    #expect(prompter.linesToShow(importOutcome: .alreadyImported(nil)) != nil)
    #expect(prompter.linesToShow(importOutcome: .alreadyImported(nil)) == nil)
  }

  @Test func 前の版の記録があれば新規として始めた結果でも出す() throws {
    defaults.set("3.2.0", forKey: WhatsNewPrompter.lastVersionKey)
    #expect(makePrompter().linesToShow(importOutcome: try performed(.freshInstall)) != nil)
  }

  @Test func 文面の無い版では出さずに版を記録する() {
    defaults.set("3.3.0", forKey: WhatsNewPrompter.lastVersionKey)
    let prompter = makePrompter(version: "3.3.1")
    #expect(prompter.linesToShow(importOutcome: .alreadyImported(nil)) == nil)
    #expect(prompter.lastVersion == "3.3.1")
  }

  @Test func その言語の文面が無ければ出さない() {
    // 不具合の修正だけの言語は入れない決まり。英語で代わりに出すと、その文面を出すことになる。
    #expect(makePrompter(language: .en).linesToShow(importOutcome: .alreadyImported(nil)) == nil)
  }
}

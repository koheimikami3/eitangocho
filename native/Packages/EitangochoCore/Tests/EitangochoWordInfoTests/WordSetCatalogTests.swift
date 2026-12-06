import EitangochoData
import Foundation
import Testing

@testable import EitangochoWordInfo

/// 同梱の単語セット(Resources/word-sets.json)が読めることを確かめる。
/// 並び・範囲の良し悪しは tool/dictgen の build_word_sets.py で見ているので、ここでは形と辞書との対応だけを見る。
struct WordSetCatalogTests {
  @Test("同梱の単語セットは全レベルに語があり、すべて事前生成辞書で引ける")
  func bundledLevelsAreInDictionary() async throws {
    for level in WordSetLevel.allCases {
      let words = await WordSetCatalog.bundled.words(level)
      #expect(!words.isEmpty, "\(level.rawValue) が空")
      for word in words {
        #expect(await PrebuiltDictionary.bundled.lookup(word, language: .ja) != nil, "\(word) を引けない")
      }
    }
  }

  @Test("同じ語は 2 つのレベルに入らない")
  func noDuplicatesAcrossLevels() async {
    var seen = Set<String>()
    for level in WordSetLevel.allCases {
      for word in await WordSetCatalog.bundled.words(level) {
        #expect(seen.insert(word).inserted, "\(word) が重複")
      }
    }
  }

  @Test("版が違う・壊れたファイルは空として扱う")
  func unreadableIsEmpty() async {
    let otherVersion = WordSetCatalog { Data(#"{"version":2,"levels":{"a1":["time"]}}"#.utf8) }
    #expect(await otherVersion.words(.a1).isEmpty)
    let broken = WordSetCatalog { Data("{".utf8) }
    #expect(await broken.words(.a1).isEmpty)
  }

  @Test("ファイルの並びのまま返す")
  func keepsOrder() async {
    let catalog = WordSetCatalog { Data(#"{"version":1,"levels":{"b1":["season","general","service"]}}"#.utf8) }
    #expect(await catalog.words(.b1) == ["season", "general", "service"])
    #expect(await catalog.words(.c2).isEmpty)
  }
}

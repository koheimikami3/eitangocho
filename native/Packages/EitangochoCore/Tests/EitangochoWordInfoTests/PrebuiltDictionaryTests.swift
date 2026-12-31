import EitangochoData
import Foundation
import Testing

@testable import EitangochoWordInfo

/// 同梱の事前生成辞書(Resources/prebuilt-dictionary.json)が読めることを確かめる。
/// 中身の良し悪しは tool/dictgen の検査で見ているので、ここでは形だけを見る。
struct PrebuiltDictionaryTests {
  @Test("同梱の辞書から単語と句動詞を日本語・繁体字で引ける")
  func bundledLookup() async throws {
    for word in ["the", "give up"] {
      for language in [TranslationLanguage.ja, .zhHant] {
        let entry = try #require(await PrebuiltDictionary.bundled.lookup(word, language: language))
        #expect(!entry.meaning.isEmpty)
        #expect(!entry.exampleEn.isEmpty)
        #expect(!entry.exampleTranslation.isEmpty)
        #expect(!entry.partsOfSpeech.isEmpty)
      }
    }
    #expect(await PrebuiltDictionary.bundled.lookup("the", language: .ja)?.ipa.isEmpty == false)
  }

  @Test("訳を持たない言語と、載っていない語は nil")
  func notCovered() async {
    #expect(await PrebuiltDictionary.bundled.lookup("the", language: .es) == nil)
    #expect(await PrebuiltDictionary.bundled.lookup("the", language: .enDefinition) == nil)
    #expect(await PrebuiltDictionary.bundled.lookup("floccinaucinihilipilification", language: .ja) == nil)
  }

  @Test("同梱の辞書から、綴りの誤りに近い見出しを近い順に返す")
  func bundledNearestHeadwords() async {
    #expect(await PrebuiltDictionary.bundled.nearestHeadwords(to: "acommodate", limit: 3).first == "accommodate")
    #expect(await PrebuiltDictionary.bundled.nearestHeadwords(to: "recieve", limit: 3).first == "receive")
    #expect(await PrebuiltDictionary.bundled.contains("give up"))
  }

  @Test("同じ近さの候補は、よく使う語を先に出す")
  func bundledNearestHeadwordsByFrequency() async {
    let dictionary = PrebuiltDictionary.bundled
    #expect(await dictionary.nearestHeadwords(to: "vist", limit: 3).first == "visit")
    #expect(await dictionary.nearestHeadwords(to: "realy", limit: 3).first == "really")
  }

  @Test("句の綴りの誤りには句を返し、辞書に無いだけの正しい句には別の句を返さない")
  func bundledNearestPhrases() async {
    let dictionary = PrebuiltDictionary.bundled
    #expect(await dictionary.nearestHeadwords(to: "look foward to", limit: 3).first == "look forward to")
    #expect(await dictionary.nearestHeadwords(to: "take care off", limit: 3).first == "take care of")
    #expect(await dictionary.nearestHeadwords(to: "ice creem", limit: 3).first == "ice cream")
    // 正しい語どうしの置き換え(walk → talk)は誤りとみなさない
    #expect(!(await dictionary.nearestHeadwords(to: "walk out", limit: 10).contains("talk out")))
  }

  @Test("空白の有無だけが違う見出しを返す")
  func bundledHeadwordIgnoringSpaces() async {
    let dictionary = PrebuiltDictionary.bundled
    #expect(await dictionary.headwordIgnoringSpaces(for: "icecream") == "ice cream")
    #expect(await dictionary.headwordIgnoringSpaces(for: "note book") == "notebook")
    #expect(await dictionary.headwordIgnoringSpaces(for: "every day") == "everyday")
    #expect(await dictionary.headwordIgnoringSpaces(for: "qwertyzxcv") == nil)
  }

  @Test("珍しい綴りには、先頭が同じで 1 文字違いのよく使う語だけを返す")
  func bundledCommonHeadwords() async {
    let dictionary = PrebuiltDictionary.bundled
    #expect(await dictionary.commonHeadwordsOneLetterOff(from: "costal", limit: 3) == ["coastal"])
    #expect(await dictionary.commonHeadwordsOneLetterOff(from: "withness", limit: 3) == ["witness"])
    // vogue は 1 文字違いだが、よく使う見出しの範囲に入らない
    #expect(await dictionary.commonHeadwordsOneLetterOff(from: "vouge", limit: 3).isEmpty)
  }

  @Test("見出しは大文字・小文字の違いを寄せ、別の見出しがある綴りは分ける")
  func headword() async {
    #expect(await PrebuiltDictionary.bundled.headword(for: "Give Up") == "give up")
    #expect(await PrebuiltDictionary.bundled.headword(for: "Polish") == "Polish")
    #expect(await PrebuiltDictionary.bundled.headword(for: "polish") == "polish")
    #expect(await PrebuiltDictionary.bundled.headword(for: "floccinaucinihilipilification") == nil)
  }

  @Test("編集距離は隣り合う 2 文字の入れ替えを 1 と数える")
  func editDistance() {
    #expect(PrebuiltDictionary.editDistance(Array("recieve"), Array("receive")) == 1)
    #expect(PrebuiltDictionary.editDistance(Array("acommodate"), Array("accommodate")) == 1)
    #expect(PrebuiltDictionary.editDistance(Array("cat"), Array("dog")) == 3)
    #expect(PrebuiltDictionary.editDistance(Array(""), Array("ab")) == 2)
  }

  @Test("訳を持たない言語では辞書を読み込まない")
  func notCoveredDoesNotLoad() async {
    let dictionary = PrebuiltDictionary {
      Issue.record("辞書を読み込んだ")
      return Data()
    }
    for language in [TranslationLanguage.es, .fr, .enDefinition] {
      #expect(await dictionary.lookup("the", language: language) == nil)
    }
  }

  @Test("韓国語は省略可で読み、無い語は nil で、ほかの言語は引ける")
  func optionalKorean() async {
    let dictionary = PrebuiltDictionary {
      Data(
        #"""
        {"version":1,"words":{
        "a":{"ipa":"","pos":[],"exampleEn":"e","ja":{"meaning":"日","exampleTranslation":"日例"},
        "zhHant":{"meaning":"繁","exampleTranslation":"繁例"},"ko":{"meaning":"한","exampleTranslation":"한예"}},
        "b":{"ipa":"","pos":[],"exampleEn":"e","ja":{"meaning":"日","exampleTranslation":"日例"},
        "zhHant":{"meaning":"繁","exampleTranslation":"繁例"}}}}
        """#.utf8)
    }
    #expect(await dictionary.lookup("a", language: .ko)?.meaning == "한")
    #expect(await dictionary.lookup("a", language: .ko)?.exampleTranslation == "한예")
    #expect(await dictionary.lookup("b", language: .ko) == nil)
    #expect(await dictionary.lookup("b", language: .ja)?.meaning == "日")
  }

  @Test("大文字の見出しは入力の表記・小文字のどちらでも引け、同じ綴りの小文字の見出しとは別に引く")
  func casedHeadwords() async {
    let dictionary = PrebuiltDictionary {
      Data(
        #"""
        {"version":1,"words":{
        "Japan":{"ipa":"","pos":[],"exampleEn":"e","ja":{"meaning":"日本","exampleTranslation":""},
        "zhHant":{"meaning":"日本","exampleTranslation":""}},
        "Guinea":{"ipa":"","pos":[],"exampleEn":"e","ja":{"meaning":"ギニア","exampleTranslation":""},
        "zhHant":{"meaning":"幾內亞","exampleTranslation":""}},
        "guinea":{"ipa":"","pos":[],"exampleEn":"e","ja":{"meaning":"ギニー","exampleTranslation":""},
        "zhHant":{"meaning":"基尼","exampleTranslation":""}}}}
        """#.utf8)
    }
    #expect(await dictionary.lookup("Japan", language: .ja)?.headword == "Japan")
    #expect(await dictionary.lookup("japan", language: .ja)?.headword == "Japan")
    #expect(await dictionary.lookup("JAPAN", language: .ja)?.meaning == "日本")
    #expect(await dictionary.lookup("Guinea", language: .ja)?.meaning == "ギニア")
    #expect(await dictionary.lookup("guinea", language: .ja)?.meaning == "ギニー")
    #expect(await dictionary.lookup("GUINEA", language: .ja)?.meaning == "ギニー")
    #expect(await dictionary.contains("japan"))
    #expect(await dictionary.nearestHeadwords(to: "japon", limit: 3) == ["Japan"])
  }

  @Test("版が違うファイルは空の辞書として扱う")
  func unsupportedVersion() async {
    let dictionary = PrebuiltDictionary {
      Data(#"{"version":2,"words":{"x":{"ipa":"","pos":[],"exampleEn":"","ja":{"meaning":"x","exampleTranslation":""},"zhHant":{"meaning":"x","exampleTranslation":""}}}}"#.utf8)
    }
    #expect(await dictionary.lookup("x", language: .ja) == nil)
  }
}

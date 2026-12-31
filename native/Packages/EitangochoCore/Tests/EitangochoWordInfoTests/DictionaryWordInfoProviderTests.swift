import EitangochoData
import Foundation
import Testing

@testable import EitangochoWordInfo

/// kaikki の JSONL(1 行 1 品詞)。実レスポンスから必要な形だけ抜き出したもの。
/// - sounds は方言タグ付きが複数、異音表記 `[...]` も混ざる
/// - examples には collocation の断片と、派生語しか含まない文が混ざる
private let kaikkiFixture = """
  {"word":"serendipity","pos":"noun","sounds":[{"tags":["Received-Pronunciation"],"ipa":"/ˌsɛɹənˈdɪpɪti/"},{"tags":["US"],"ipa":"/ˌsɛɹənˈdɪpɪɾi/"},{"tags":["US"],"ipa":"[ˌsɛɹənˈdɪpɪɾi]"}],"senses":[{"examples":[{"text":"serendipity value","type":"example","tags":["collocation"]},{"text":"It was serendipity that brought them together.","type":"example"},{"text":"Their meeting was pure serendipity, unplanned and unexpected.","type":"example"}]}]}
  {"word":"serendipity","pos":"name","sounds":[],"senses":[]}

  """

/// 句動詞の実レスポンス(`give up`)から translations だけ抜き出したもの。
/// 「諦める」は語義違いで 2 件来る(畳んで 1 つにする)。
private let giveUpJsonl = """
  {"word":"give up","pos":"verb","senses":[],"translations":[{"lang":"Japanese","code":"ja","lang_code":"ja","sense":"surrender","alt":"こうふくする","roman":"kōfuku suru","word":"降服する"},{"lang":"Japanese","code":"ja","lang_code":"ja","sense":"stop, quit, desist","roman":"akirameru","word":"諦める"},{"lang":"Japanese","code":"ja","lang_code":"ja","sense":"abandon","alt":"あきらめる","roman":"akirameru","word":"諦める"},{"lang":"Japanese","code":"ja","lang_code":"ja","sense":"abandon","roman":"yameru","word":"やめる"}]}

  """

/// `achieve` の訳語(日本語と北京語)。北京語は「繁体字 /簡体字」の形で、
/// 両者が同じ字なら 1 つだけ来る。閩南語(nan-hbl)など他の中国語は使わない。
private let achieveJsonl = """
  {"word":"achieve","pos":"verb","senses":[],"translations":[{"lang":"Japanese","code":"ja","lang_code":"ja","word":"達成する"},{"lang":"Chinese Mandarin","code":"cmn","lang_code":"cmn","word":"實現 /实现"},{"lang":"Chinese","code":"nan-hbl","lang_code":"nan-hbl","word":"達成"},{"lang":"Chinese Mandarin","code":"cmn","lang_code":"cmn","word":"達到 /达到"},{"lang":"Chinese Mandarin","code":"cmn","lang_code":"cmn","word":"完成"}]}

  """

/// `achieve` の訳語(スペイン語とフランス語)。スペイン語の同じ訳語が語義ごとに重複して来る。
private let achieveEsFrJsonl = """
  {"word":"achieve","pos":"verb","senses":[],"translations":[{"lang":"French","code":"fr","lang_code":"fr","word":"accomplir"},{"lang":"French","code":"fr","lang_code":"fr","word":"réaliser"},{"lang":"Spanish","code":"es","lang_code":"es","word":"conseguir"},{"lang":"Spanish","code":"es","lang_code":"es","word":"lograr"},{"lang":"Spanish","code":"es","lang_code":"es","word":"conseguir"},{"lang":"Spanish","code":"es","lang_code":"es","word":"lograr"}]}

  """

/// `commute` の実レスポンスから語義の形だけ抜き出したもの。品詞ごとに語義が
/// 並び、廃用(obsolete)や活用形の参照(form-of)のタグが付く語義が混ざる。
/// 下位の語義は glosses が [上位, この語義] の順で来る。
private let commuteDefinitionJsonl = """
  {"word":"commute","pos":"verb","senses":[{"glosses":["To exchange."],"tags":["obsolete"]},{"glosses":["To reduce a sentence.","To reduce the sentence previously given."],"tags":["transitive"]}],"translations":[{"lang":"Japanese","code":"ja","lang_code":"ja","word":"減刑する"}]}
  {"word":"commute","pos":"noun","senses":[{"glosses":["A regular journey between two places, typically home and work."]}]}
  {"word":"commute","pos":"verb","senses":[{"glosses":["To regularly travel from one's home to one's workplace."]}]}
  {"word":"commuted","pos":"verb","senses":[{"glosses":["simple past of commute"],"tags":["form-of"]}]}

  """

/// 事前生成辞書(build_bundle.py が書く形)。
private let prebuiltFixture = """
  {"version":1,"words":{"give up":{"ipa":"/ˌɡɪv ˈʌp/","pos":["verb"],"exampleEn":"Don't give up before you try.",\
  "ja":{"meaning":"諦める / …をやめる","exampleTranslation":"やってみる前に諦めないで。"},\
  "zhHant":{"meaning":"放棄 / 戒掉","exampleTranslation":"試之前別放棄。"},\
  "ko":{"meaning":"포기하다 / 그만두다","exampleTranslation":"해 보기도 전에 포기하지 마."}},\
  "run":{"ipa":"/ɹʌn/","pos":["verb","noun"],"exampleEn":"I run in the park every morning.",\
  "ja":{"meaning":"走る / …を経営する","exampleTranslation":"私は毎朝公園を走る。"},\
  "zhHant":{"meaning":"跑 / 經營","exampleTranslation":"我每天早上在公園跑步。"}},\
  "ping-pong":{"ipa":"/ˈpɪŋ ˌpɔŋ/","pos":["noun"],"exampleEn":"We played ping-pong after school.",\
  "ja":{"meaning":"卓球","exampleTranslation":"放課後に卓球をした。"},\
  "zhHant":{"meaning":"乒乓球","exampleTranslation":"我們放學後打了乒乓球。"}},\
  "email":{"ipa":"/ˈiˌmeɪl/","pos":["noun","verb"],"exampleEn":"I sent her an email this morning.",\
  "ja":{"meaning":"電子メール","exampleTranslation":"今朝、彼女にメールを送った。"},\
  "zhHant":{"meaning":"電子郵件","exampleTranslation":"我今天早上寄了一封電子郵件給她。"}},\
  "go to":{"ipa":"/ˈɡoʊ tu/","pos":["verb"],"exampleEn":"We go to the beach every summer.",\
  "ja":{"meaning":"…へ行く","exampleTranslation":"私たちは毎年夏に海へ行く。"},\
  "zhHant":{"meaning":"去……","exampleTranslation":"我們每年夏天都去海邊。"}},\
  "keep one's word":{"ipa":"","pos":["verb"],"exampleEn":"She kept her word and came back on time.",\
  "ja":{"meaning":"約束を守る","exampleTranslation":"彼女は約束を守って時間どおりに戻ってきた。"},\
  "zhHant":{"meaning":"守信","exampleTranslation":"她守信準時回來了。"}},\
  "potato chips":{"ipa":"","pos":["noun"],"exampleEn":"We bought potato chips for the party.",\
  "ja":{"meaning":"ポテトチップス","exampleTranslation":"パーティー用にポテトチップスを買った。"},\
  "zhHant":{"meaning":"洋芋片","exampleTranslation":"我們買了洋芋片要在派對上吃。"}}}}
  """

/// `ran` の実レスポンスから語義の形だけ抜き出したもの。活用形の語義は run と rin(古語)を指し、
/// 自分の意味(名詞)も混ざる。
private let ranJsonl = """
  {"word":"ran","pos":"verb","senses":[{"glosses":["simple past of run"],"tags":["form-of","past"],"form_of":[{"word":"run"}]},{"glosses":["simple past of rin"],"tags":["form-of","past"],"form_of":[{"word":"rin"}]}]}
  {"word":"ran","pos":"noun","senses":[{"glosses":["Yarns coiled on a spun-yarn winch."],"tags":["uncountable"]}]}

  """

/// `run` の韓国語の訳語。事前生成辞書に韓国語の無い語の取得経路を確かめる。
private let runKoJsonl = """
  {"word":"run","pos":"verb","senses":[],"translations":[{"lang":"Korean","code":"ko","lang_code":"ko","word":"달리다"}]}

  """

/// Tatoeba のヒット 1 件分のレスポンス。
private func tatoebaHit(_ en: String, _ ja: String) -> String {
  json(["data": [["text": en, "translations": [["lang": "jpn", "text": ja]]]]])
}

/// Flutter 版の test/features/word_registration/data/dictionary_word_info_provider_test.dart の移植。
struct DictionaryWordInfoProviderTests {
  typealias Respond = @Sendable () -> StubURLProtocol.Response

  let database: AppDatabase
  let kaikkiCalls = Recorder()
  let tatoebaCalls = Recorder()
  let deeplCalls = Recorder()

  init() throws {
    database = try AppDatabase.inMemory()
  }

  /// kaikki / Tatoeba / DeepL のレスポンスを差し替えて組み立てる。
  /// 事前生成辞書は既定で空にする(同梱の辞書に載る語で、取得経路の振る舞いを確かめられるように)。
  private func makeProvider(
    prebuilt: PrebuiltDictionary = .init { Data(#"{"version":1,"words":{}}"#.utf8) },
    kaikki: Respond? = nil,
    tatoeba: Respond? = nil,
    deepl: Respond? = nil,
    deeplApiKey: String = "",
    language: TranslationLanguage = .ja
  ) -> DictionaryWordInfoProvider {
    let (kaikkiCalls, tatoebaCalls, deeplCalls) = (kaikkiCalls, tatoebaCalls, deeplCalls)
    return DictionaryWordInfoProvider(
      prebuiltDictionary: prebuilt,
      kaikkiClient: KaikkiClient(
        session: StubURLProtocol.session { request, _ in
          kaikkiCalls.append(request)
          return kaikki?() ?? .init(status: 404, body: "not found")
        }),
      tatoebaClient: TatoebaClient(
        session: StubURLProtocol.session { request, _ in
          tatoebaCalls.append(request)
          return tatoeba?() ?? .init(status: 200, body: #"{"data":[]}"#)
        }),
      deeplClient: DeeplClient(
        session: StubURLProtocol.session { request, _ in
          deeplCalls.append(request)
          return deepl?() ?? .init(status: 403, body: "forbidden")
        }),
      cacheDao: database.dictionaryCacheDao,
      ejdictDao: database.ejdictDao,
      ensureEjdictImported: {},
      getDeeplApiKey: { deeplApiKey },
      getTranslationLanguage: { language }
    )
  }

  private func seedEjdict(_ entries: [String: String]) async throws {
    try await database.ejdictDao.bulkInsert(entries.map { ($0.key, $0.value) })
  }

  private func ok(_ body: String) -> Respond { { .init(status: 200, body: body) } }

  @Test("事前生成辞書に載る語は、通信せず辞書の値だけを返す")
  func prebuiltDictionaryHit() async throws {
    try await seedEjdict(["give up": "あきらめる(EJDict 側)"])
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(giveUpJsonl))

    let info = try #require(try await provider.fetch(" Give Up "))

    #expect(info == WordInfo(
      word: "give up", ipa: "/ˌɡɪv ˈʌp/", partsOfSpeech: [.verb], meaning: "諦める / …をやめる",
      exampleEn: "Don't give up before you try.", exampleTranslation: "やってみる前に諦めないで。"))
    #expect(kaikkiCalls.count == 0)
    #expect(tatoebaCalls.count == 0)
  }

  @Test("繁体字では事前生成辞書の繁体字の訳を返す")
  func prebuiltDictionaryTraditionalChinese() async throws {
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, language: .zhHant)

    let info = try #require(try await provider.fetch("give up"))

    #expect(info.meaning == "放棄 / 戒掉")
    #expect(info.exampleTranslation == "試之前別放棄。")
    #expect(info.translationLanguage == .zhHant)
  }

  @Test("韓国語の訳がある語は、通信せず辞書の値を返す")
  func prebuiltDictionaryKorean() async throws {
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, language: .ko)
    let info = try #require(try await provider.fetch("give up"))
    #expect(info.meaning == "포기하다 / 그만두다")
    #expect(info.exampleTranslation == "해 보기도 전에 포기하지 마.")
    #expect(info.translationLanguage == .ko)
    #expect(info.prebuiltDictionaryMiss == false)
    #expect(kaikkiCalls.count == 0)
  }

  @Test("韓国語の訳が無い語は取得経路に任せ、辞書に無かった語に数える")
  func prebuiltDictionaryWithoutKorean() async throws {
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(runKoJsonl), language: .ko)
    let info = try #require(try await provider.fetch("run"))
    #expect(info.meaning == "달리다")
    #expect(info.prebuiltDictionaryMiss == true)
    #expect(kaikkiCalls.count == 1)
  }

  @Test("活用形の原形に韓国語の訳が無ければ、原形に寄せず取得経路に任せる")
  func inflectionWithoutKorean() async throws {
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(ranJsonl), language: .ko)
    #expect(try await provider.fetch("ran")?.word == "ran")
  }

  // 事前生成辞書はスペイン語・フランス語・英語の語義を持たない。
  @Test("スペイン語・英語の語義では事前生成辞書を使わない")
  func prebuiltDictionaryOnlyForCoveredLanguages() async throws {
    for language in [TranslationLanguage.es, .enDefinition] {
      let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(giveUpJsonl), language: language)
      let info = try await provider.fetch("give up")
      #expect(info?.exampleEn != "Don't give up before you try.")
    }
    #expect(kaikkiCalls.count == 1)  // 2 回目はキャッシュから読む
  }

  @Test("事前生成辞書が読めなくても、取得経路で自動入力を続ける")
  func unreadablePrebuiltDictionary() async throws {
    let provider = makeProvider(prebuilt: .init { Data("broken".utf8) }, kaikki: ok(giveUpJsonl))
    #expect(try await provider.fetch("give up")?.meaning == "降服する / 諦める / やめる")
  }

  @Test("空白とハイフンの書き方違いでも事前生成辞書を引き、見出しは入力のまま返す")
  func prebuiltDictionarySpellingVariants() async throws {
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) })

    let pingPong = try #require(try await provider.fetch("ping pong"))
    #expect(pingPong.word == "ping pong")
    #expect(pingPong.meaning == "卓球")
    #expect(try await provider.fetch("e-mail")?.meaning == "電子メール")
    #expect(kaikkiCalls.count == 0)
  }

  @Test("3 語以上の句をハイフンでつないだ入力は、空白にして引き、見出しは入力のまま返す")
  func prebuiltDictionarySplitsHyphenatedPhrase() async throws {
    let info = try #require(
      try await makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }).fetch("keep-one's-word"))

    #expect(info.word == "keep-one's-word")
    #expect(info.meaning == "約束を守る")
    #expect(kaikkiCalls.count == 0)
  }

  @Test("2 語ではハイフンを空白にした綴りで引かない(go-to が go to に当たらない)")
  func prebuiltDictionaryDoesNotSplitHyphen() async throws {
    let info = try await makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }).fetch("go-to")

    #expect(info?.meaning != "…へ行く")
  }

  @Test("丸い引用符・代名詞・記号・単数で入力しても、辞書の句の書き方で引き、見出しは入力のまま返す")
  func prebuiltDictionaryPhraseVariants() async throws {
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) })

    #expect(try await provider.fetch("Keep One’s Word")?.meaning == "約束を守る")
    let keepMyWord = try #require(try await provider.fetch("keep my word"))
    #expect(keepMyWord.word == "keep my word")
    #expect(keepMyWord.meaning == "約束を守る")
    #expect(try await provider.fetch("keep sb's word")?.meaning == "約束を守る")
    #expect(try await provider.fetch("potato chip")?.meaning == "ポテトチップス")
  }

  @Test("代名詞・記号の読み替えは、辞書の句の書き方に替えた候補を替えた語が少ない順に返す")
  func placeholderVariants() {
    #expect(DictionaryWordInfoProvider.placeholderVariants(of: "put ~ in perspective")
      == ["put something in perspective", "put someone in perspective"])
    #expect(DictionaryWordInfoProvider.placeholderVariants(of: "keep my word") == ["keep one's word", "keep someone's word"])
    #expect(DictionaryWordInfoProvider.placeholderVariants(of: "behave yourself") == ["behave oneself"])
    #expect(DictionaryWordInfoProvider.placeholderVariants(of: "apple").isEmpty)
  }

  @Test("単数・複数の読み替えは、句の末尾の語だけを入れ替える")
  func pluralVariants() {
    #expect(DictionaryWordInfoProvider.pluralVariants(of: "potato chip") == ["potato chips"])
    #expect(DictionaryWordInfoProvider.pluralVariants(of: "onion rings") == ["onion ring"])
    #expect(DictionaryWordInfoProvider.pluralVariants(of: "pencil box") == ["pencil boxes"])
    #expect(DictionaryWordInfoProvider.pluralVariants(of: "jelly candies") == ["jelly candy"])
    #expect(DictionaryWordInfoProvider.pluralVariants(of: "kidney") == [])
  }

  @Test("kaikki が綴りの誤りとして記録した語は、正しい綴りを候補に返す(キャッシュに alt_of が残る)")
  func spellingSuggestionsFromKaikkiMisspelling() async throws {
    let independant = """
      {"word":"independant","pos":"adj","senses":[\
      {"glosses":["Obsolete form of independent."],"tags":["alt-of","obsolete"],"alt_of":[{"word":"independent"}]},\
      {"glosses":["Misspelling of independent."],"tags":["alt-of","misspelling"],"alt_of":[{"word":"independent"}]}]}
      """
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(independant))

    _ = try await provider.fetch("independant")

    #expect(await provider.spellingSuggestions(for: "independant") == ["independent"])
    #expect(kaikkiCalls.count == 1)
  }

  @Test("kaikki に普通の語義がある語・事前生成辞書に当たる語には、綴りの候補を出さない")
  func noSpellingSuggestionsForRealWords() async throws {
    let loose = """
      {"word":"loose","pos":"adj","senses":[{"glosses":["Not fixed in place."],"tags":[]},\
      {"glosses":["Misspelling of lose."],"tags":["alt-of","misspelling"],"alt_of":[{"word":"lose"}]}]}
      """
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(loose))
    _ = try await provider.fetch("loose")

    #expect(await provider.spellingSuggestions(for: "loose").isEmpty)
    #expect(await provider.spellingSuggestions(for: "ping pong").isEmpty)
  }

  @Test("kaikki にも EJDict にも無い 1 語は、事前生成辞書の綴りが近い見出しを候補に返す")
  func spellingSuggestionsFromNearHeadwords() async throws {
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) })

    #expect(await provider.spellingSuggestions(for: "emial") == ["email"])
    #expect(await provider.spellingSuggestions(for: "potato chipz") == ["potato chips"])
    // 短すぎる語は近い綴りを探さない
    #expect(await provider.spellingSuggestions(for: "rnu").isEmpty)
    // EJDict に見出しがある語は誤りとみなさない
    try await seedEjdict(["emial": "(テスト用の見出し)"])
    #expect(await provider.spellingSuggestions(for: "emial").isEmpty)
  }

  @Test("空白の有無だけが違う語は、辞書の見出しに置き換えて値を返し、候補は出さない")
  func fillsSpacingVariant() async throws {
    let variant = #"{"word":"potatochips","pos":"noun","senses":[{"glosses":["Alternative form of potato chips."],"tags":["alt-of"],"alt_of":[{"word":"potato chips"}]}]}"#
    for kaikki in [nil, ok(variant)] {
      let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: kaikki)
      let info = try #require(try await provider.fetch("potatochips"))
      #expect(info.word == "potato chips")
      #expect(info.meaning == "ポテトチップス")
      #expect(await provider.spellingSuggestions(for: "potatochips").isEmpty)
    }
  }

  @Test("空白の有無だけが違う見出しに訳の言語の値が無ければ、置き換えずに候補に出す")
  func suggestsSpacingVariantWithoutTranslation() async throws {
    for language in [TranslationLanguage.es, .ko] {
      let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, language: language)
      #expect(try await provider.fetch("potatochips") == nil)
      #expect(await provider.spellingSuggestions(for: "potatochips") == ["potato chips"])
    }
  }

  @Test("kaikki に自分の語義がある語は、空白の有無だけが違う見出しに置き換えない")
  func keepsRealWordOverSpacingVariant() async throws {
    let giveup = #"{"word":"giveup","pos":"noun","senses":[{"glosses":["An act of giving up."]}]}"#
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(giveup))

    #expect(try await provider.fetch("giveup")?.word == "giveup")
  }

  @Test("珍しい語として実在する綴りにも、1 文字違いのよく使う語を候補に返す。活用形には出さない")
  func suggestsCommonWordForRareWord() async throws {
    let common = """
      {"version":1,"words":{"coastal":{"rank":5,"ipa":"","pos":["adjective"],"exampleEn":"e",\
      "ja":{"meaning":"沿岸の","exampleTranslation":""},"zhHant":{"meaning":"沿海的","exampleTranslation":""}},\
      "costar":{"rank":20000,"ipa":"","pos":["noun"],"exampleEn":"e",\
      "ja":{"meaning":"共演者","exampleTranslation":""},"zhHant":{"meaning":"合演者","exampleTranslation":""}}}}
      """
    let costal = #"{"word":"costal","pos":"adj","senses":[{"glosses":["Pertaining to a rib."]}]}"#
    let provider = makeProvider(prebuilt: .init { Data(common.utf8) }, kaikki: ok(costal))
    #expect(try await provider.fetch("costal")?.word == "costal")
    #expect(await provider.spellingSuggestions(for: "costal") == ["coastal"])

    let inflected = #"{"word":"coastals","pos":"noun","senses":[{"glosses":["plural of coastal"],"tags":["form-of"],"form_of":[{"word":"coastal"}]}]}"#
    let other = makeProvider(prebuilt: .init { Data(common.utf8) }, kaikki: ok(inflected))
    _ = try await other.fetch("coastals")
    #expect(await other.spellingSuggestions(for: "coastals").isEmpty)
  }

  @Test("活用形は、事前生成辞書に載る原形の値を原形の見出しで返す(キャッシュから読んでも同じ)")
  func mapsInflectionToPrebuiltHeadword() async throws {
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(ranJsonl))

    let first = try #require(try await provider.fetch("ran"))
    let second = try #require(try await provider.fetch("ran"))

    #expect(first.word == "run")
    #expect(first.meaning == "走る / …を経営する")
    #expect(second == first)
    #expect(kaikkiCalls.count == 1)
    #expect(tatoebaCalls.count == 0)
  }

  @Test("句動詞の活用形も原形に寄せる")
  func mapsPhrasalVerbInflection() async throws {
    let gaveUp = #"{"word":"gave up","pos":"verb","senses":[{"glosses":["simple past of give up"],"tags":["form-of"],"form_of":[{"word":"give up"}]}]}"#
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(gaveUp))

    #expect(try await provider.fetch("gave up")?.word == "give up")
  }

  @Test("原形のハイフンの書き方が辞書と違っても引き、見出しは原形にする")
  func mapsInflectionToHyphenVariant() async throws {
    let emails = #"{"word":"e-mails","pos":"noun","senses":[{"glosses":["plural of e-mail"],"tags":["form-of","plural"],"form_of":[{"word":"e-mail"}]}]}"#
    let provider = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) }, kaikki: ok(emails))

    let info = try #require(try await provider.fetch("e-mails"))
    #expect(info.word == "e-mail")
    #expect(info.meaning == "電子メール")
  }

  @Test("原形が事前生成辞書に無ければ、入力のまま今までの経路で返す")
  func keepsInflectionWithoutPrebuiltBase() async throws {
    let info = try #require(try await makeProvider(kaikki: ok(ranJsonl)).fetch("ran"))

    #expect(info.word == "ran")
    #expect(tatoebaCalls.count == 1)
  }

  private static let spellingFixture = """
    {"version":1,"words":{"maximize":{"ipa":"/ˈmæksəˌmaɪz/","pos":["verb"],"exampleEn":"We maximize space.",\
    "ja":{"meaning":"最大にする","exampleTranslation":"空間を最大限に使う。"},\
    "zhHant":{"meaning":"最大化","exampleTranslation":"我們把空間最大化。"}},\
    "Japan":{"ipa":"/dʒəˈpæn/","pos":["noun"],"exampleEn":"We visited Japan.",\
    "ja":{"meaning":"日本","exampleTranslation":"日本を訪れた。"},"zhHant":{"meaning":"日本","exampleTranslation":"我們去了日本。"}},\
    "Guinea":{"ipa":"/ˈɡɪni/","pos":["noun"],"exampleEn":"She lives in Guinea.",\
    "ja":{"meaning":"ギニア","exampleTranslation":"彼女はギニアに住んでいる。"},"zhHant":{"meaning":"幾內亞","exampleTranslation":"她住在幾內亞。"}},\
    "guinea":{"ipa":"/ˈɡɪni/","pos":["noun"],"exampleEn":"It cost a guinea.",\
    "ja":{"meaning":"ギニー","exampleTranslation":"1 ギニーかかった。"},"zhHant":{"meaning":"基尼","exampleTranslation":"花了一基尼。"}}}}
    """
  private static let maximiseJsonl = #"{"word":"maximise","pos":"verb","senses":[{"glosses":["Non-Oxford British English standard spelling of maximize."],"tags":["UK","alt-of","nonstandard"],"alt_of":[{"word":"maximize"}]}]}"#

  @Test("英綴り(語義がすべて綴り違い)は、米綴りの見出しの値を入力の見出しのまま返す")
  func mapsBritishSpellingToPrebuiltEntry() async throws {
    let provider = makeProvider(prebuilt: .init { Data(Self.spellingFixture.utf8) }, kaikki: ok(Self.maximiseJsonl))

    let info = try #require(try await provider.fetch("maximise"))

    #expect(info.word == "maximise")
    #expect(info.meaning == "最大にする")
    #expect(tatoebaCalls.count == 0)
  }

  @Test("英綴りの活用形は、英綴りの原形の綴り違いをたどって引き、見出しは英綴りの原形にする")
  func mapsInflectedBritishSpelling() async throws {
    let maximising = #"{"word":"maximising","pos":"verb","senses":[{"glosses":["present participle of maximise"],"tags":["form-of"],"form_of":[{"word":"maximise"}]}]}"#
    try await database.dictionaryCacheDao.save("maximise", responseJson: "[\(Self.maximiseJsonl)]")
    let provider = makeProvider(prebuilt: .init { Data(Self.spellingFixture.utf8) }, kaikki: ok(maximising))

    let info = try #require(try await provider.fetch("maximising"))

    #expect(info.word == "maximise")
    #expect(info.meaning == "最大にする")
  }

  @Test("誤りの語義を持つ語は、綴り違いの行き先の値を返さない")
  func keepsMisspellingOutOfSpellingVariants() {
    let entries = KaikkiClient.parseJsonl(
      #"{"word":"maximize","pos":"verb","senses":[{"glosses":["Misspelling of maximize."],"tags":["alt-of","misspelling"],"alt_of":[{"word":"maximize"}]}]}"#)
    let colour = KaikkiClient.parseJsonl(
      #"{"word":"colour","pos":"noun","senses":[{"glosses":["Commonwealth standard spelling of color."],"tags":["countable"]}]}"#)

    #expect(DictionaryWordInfoProvider.spellingVariantTargets(entries, of: "maximse").isEmpty)
    #expect(DictionaryWordInfoProvider.spellingVariantTargets(colour, of: "colour").isEmpty)
  }

  @Test("固有名詞は小文字で入力しても辞書の表記で返し、同じ綴りの小文字の見出しとは入力の表記で引き分ける")
  func returnsCasedHeadword() async throws {
    let provider = makeProvider(prebuilt: .init { Data(Self.spellingFixture.utf8) })

    #expect(try await provider.fetch("japan")?.word == "Japan")
    #expect(try await provider.fetch(" Japan ")?.word == "Japan")
    #expect(try await provider.fetch("Guinea")?.meaning == "ギニア")
    #expect(try await provider.fetch("guinea")?.word == "guinea")
    #expect(kaikkiCalls.count == 0)
  }

  @Test("辞書に無かった語に数えるのは、日本語・繁体字・韓国語で kaikki か EJDict に見出しがある語だけ")
  func prebuiltDictionaryMissFlag() async throws {
    try await seedEjdict(["milksop": "意気地なし"])
    #expect(try await makeProvider().fetch("milksop")?.prebuiltDictionaryMiss == true)
    #expect(try await makeProvider(kaikki: ok(achieveJsonl), language: .zhHant).fetch("achieve")?.prebuiltDictionaryMiss == true)
    // 対象外の言語・Tatoeba だけで埋まった語・辞書に載る語は数えない
    #expect(try await makeProvider(kaikki: ok(achieveEsFrJsonl), language: .es).fetch("achieve")?.prebuiltDictionaryMiss == false)
    let tatoebaOnly = makeProvider(tatoeba: ok(tatoebaHit("We've run out of soap.", "石鹸がないです。")))
    #expect(try await tatoebaOnly.fetch("run out of")?.prebuiltDictionaryMiss == false)
    let prebuilt = makeProvider(prebuilt: .init { Data(prebuiltFixture.utf8) })
    #expect(try await prebuilt.fetch("give up")?.prebuiltDictionaryMiss == false)
  }

  @Test("kaikki・EJDict 両ヒット: 全項目をマッピングし DeepL で例文を訳す")
  func mapsAllFields() async throws {
    try await seedEjdict(["serendipity": "思わぬ発見"])
    let provider = makeProvider(
      kaikki: ok(kaikkiFixture),
      deepl: ok(#"{"translations":[{"text":"二人を巡り合わせたのは偶然だった。"}]}"#),
      deeplApiKey: "key")

    let info = try #require(try await provider.fetch("serendipity"))

    #expect(info.word == "serendipity")
    #expect(info.meaning == "思わぬ発見")
    // name は other に落ちる
    #expect(info.partsOfSpeech == [.noun, .other])
    #expect(info.exampleTranslation == "二人を巡り合わせたのは偶然だった。")
  }

  @Test("IPA は米音(US / General-American)を優先し、音素表記だけを使う")
  func prefersUsIpa() async throws {
    let info = try await makeProvider(kaikki: ok(kaikkiFixture)).fetch("serendipity")
    #expect(info?.ipa == "/ˌsɛɹənˈdɪpɪɾi/")
  }

  @Test("方言タグが無い語は最初の IPA を使う")
  func firstIpaWithoutDialect() async throws {
    let provider = makeProvider(kaikki: ok(#"{"word":"obtain","pos":"verb","sounds":[{"ipa":"/əbˈteɪn/"}],"senses":[]}"#))
    #expect(try await provider.fetch("obtain")?.ipa == "/əbˈteɪn/")
  }

  @Test("例文は断片を避け、見出し語を含む中から最短を選ぶ")
  func picksShortestExample() async throws {
    let info = try await makeProvider(kaikki: ok(kaikkiFixture)).fetch("serendipity")
    // collocation の "serendipity value" と、より長い 2 件目は選ばれない
    #expect(info?.exampleEn == "It was serendipity that brought them together.")
  }

  @Test("見出し語を含まない例文しか無ければ例文は空")
  func emptyExampleWithoutHeadword() async throws {
    let provider = makeProvider(
      kaikki: ok(
        #"{"word":"negligible","pos":"adj","senses":[{"examples":[{"text":"He was negligent of his duties.","type":"example"}]}]}"#
      ))
    #expect(try await provider.fetch("negligible")?.exampleEn == "")
  }

  // 訳が対で付いてくるうえ、kaikki の例文より単語帳向きなため。
  @Test("Tatoeba の例文は kaikki の例文より優先される")
  func prefersTatoeba() async throws {
    let provider = makeProvider(kaikki: ok(kaikkiFixture), tatoeba: ok(tatoebaHit("What a serendipity!", "なんという偶然！")))

    let info = try #require(try await provider.fetch("serendipity"))

    #expect(info.exampleEn == "What a serendipity!")
    #expect(info.exampleTranslation == "なんという偶然！")
  }

  @Test("Tatoeba が空振りなら kaikki の例文を使い、訳は空のまま")
  func fallsBackToKaikkiExample() async throws {
    let info = try #require(try await makeProvider(kaikki: ok(kaikkiFixture)).fetch("serendipity"))

    #expect(tatoebaCalls.count == 1)
    #expect(info.exampleEn == "It was serendipity that brought them together.")
    #expect(info.exampleTranslation == "")
  }

  @Test("Tatoeba で訳が取れたら DeepL は呼ばない")
  func skipsDeeplWithTatoebaTranslation() async throws {
    let provider = makeProvider(
      kaikki: ok(kaikkiFixture), tatoeba: ok(tatoebaHit("What a serendipity!", "なんという偶然！")), deeplApiKey: "key")

    _ = try await provider.fetch("serendipity")

    #expect(deeplCalls.count == 0)
  }

  @Test("kaikki が未収録でも Tatoeba に例文があれば拾う")
  func tatoebaWithoutKaikki() async throws {
    try await seedEjdict(["serendipity": "思わぬ発見"])
    let provider = makeProvider(tatoeba: ok(tatoebaHit("What a serendipity!", "なんという偶然！")))

    let info = try #require(try await provider.fetch("serendipity"))

    #expect(info.exampleEn == "What a serendipity!")
    #expect(info.ipa == "")
  }

  @Test("kaikki 未収録・EJDict のみヒット: meaning のみの WordInfo を返す")
  func ejdictOnly() async throws {
    try await seedEjdict(["milksop": "意気地なし"])

    let info = try #require(try await makeProvider().fetch("milksop"))

    #expect(info.meaning == "意気地なし")
    #expect(info.ipa == "")
    #expect(info.exampleEn == "")
    #expect(info.partsOfSpeech.isEmpty)
  }

  // 句動詞は EJDict に無いので、ここが唯一の日本語訳の出所になる。
  @Test("EJDict が未収録なら kaikki の訳語を日本語訳に使う")
  func kaikkiTranslationsWithoutEjdict() async throws {
    let info = try await makeProvider(kaikki: ok(giveUpJsonl)).fetch("give up")
    // 語義ごとに重複する「諦める」は 1 つに畳み、EJDict と同じ区切りで繋ぐ。
    #expect(info?.meaning == "降服する / 諦める / やめる")
  }

  @Test("EJDict がヒットすれば kaikki の訳語は使わない")
  func ejdictWinsOverKaikki() async throws {
    try await seedEjdict(["give up": "あきらめる(EJDict 側)"])
    let info = try await makeProvider(kaikki: ok(giveUpJsonl)).fetch("give up")
    #expect(info?.meaning == "あきらめる(EJDict 側)")
  }

  @Test("訳語が多い語は打ち切る(必須項目の欄が長大にならないように)")
  func capsMeaningWords() async throws {
    let many = (0..<12).map { #"{"lang_code":"ja","word":"訳\#($0)"}"# }.joined(separator: ",")
    let provider = makeProvider(kaikki: ok(#"{"word":"x","pos":"verb","senses":[],"translations":[\#(many)]}"#))

    let info = try #require(try await provider.fetch("x"))

    #expect(info.meaning.components(separatedBy: " / ").count == 5)
  }

  @Test("対応外の言語の訳語はキャッシュにも訳にも残さない")
  func dropsUnsupportedLanguages() async throws {
    let provider = makeProvider(
      kaikki: ok(
        #"{"word":"x","pos":"verb","senses":[],"translations":[{"lang_code":"de","word":"aufgeben"},{"lang_code":"ja","word":"諦める"}]}"#
      ))

    let info = try #require(try await provider.fetch("x"))

    #expect(info.meaning == "諦める")
    #expect(try await database.dictionaryCacheDao.find("x")?.contains("aufgeben") == false)
  }

  @Test("kaikki・EJDict 両 miss で例文も無ければ nil(未収録)")
  func nothingFoundIsNil() async throws {
    #expect(try await makeProvider().fetch("zzzzz") == nil)
  }

  // kaikki の見出しが入力とずれる句(`run out of` は Wiktionary が `run out`)
  // では、Tatoeba だけが自動入力の出所になる。
  @Test("kaikki・EJDict 両 miss でも Tatoeba に例文があれば返す")
  func tatoebaOnly() async throws {
    let provider = makeProvider(tatoeba: ok(tatoebaHit("We've run out of soap.", "石鹸がないです。")))

    let info = try #require(try await provider.fetch("run out of"))

    #expect(info.exampleEn == "We've run out of soap.")
    #expect(info.exampleTranslation == "石鹸がないです。")
    // 埋まるのは例文だけ。訳が空なので登録フォームは警告バナーを出す。
    #expect(info.meaning == "")
    #expect(info.partsOfSpeech.isEmpty)
  }

  @Test("audioUrl は取得しない(発音は Google 翻訳リンクに一本化)")
  func noAudioUrl() async throws {
    #expect(try await makeProvider(kaikki: ok(kaikkiFixture)).fetch("serendipity")?.audioUrl == "")
  }

  @Test("大文字・空白は正規化してから検索する")
  func normalizesInput() async throws {
    try await seedEjdict(["apple": "リンゴ"])

    let info = try await makeProvider().fetch("  Apple ")

    #expect(info?.word == "apple")
    #expect(info?.meaning == "リンゴ")
  }

  @Test("成功レスポンスはキャッシュされ、2 回目は取得しない")
  func cachesSuccess() async throws {
    let provider = makeProvider(kaikki: ok(kaikkiFixture))

    _ = try await provider.fetch("serendipity")
    _ = try await provider.fetch("serendipity")

    #expect(kaikkiCalls.count == 1)
    // 生の JSONL ではなく、正規化した JSON 配列が入る
    let cached = try #require(try await database.dictionaryCacheDao.find("serendipity"))
    #expect(try KaikkiClient.parseEntries(cached).count == 2)
  }

  // キャッシュは書き出し → 読み込みを通るため、キー名がずれると 2 回目だけ
  // 訳が消える(1 回目は生レスポンスから読むので気付けない)。
  @Test("キャッシュから読んだ 2 回目も kaikki の訳語を返す")
  func cachedTranslationsSurvive() async throws {
    let provider = makeProvider(kaikki: ok(giveUpJsonl))

    _ = try await provider.fetch("give up")
    let second = try await provider.fetch("give up")

    #expect(kaikkiCalls.count == 1)
    #expect(second?.meaning == "降服する / 諦める / やめる")
  }

  @Test("未収録(404)はキャッシュしない")
  func doesNotCacheNotFound() async throws {
    _ = try await makeProvider().fetch("zzzzz")
    #expect(try await database.dictionaryCacheDao.find("zzzzz") == nil)
  }

  // Free Dictionary は common word でも 502 を返すことがあり、当時は
  // 取得失敗で登録フロー全体が失敗していた。EJDict の訳だけでも登録できる。
  @Test("kaikki が 502 でも EJDict がヒットすれば例外を投げず続行する")
  func continuesOnKaikkiFailureWithEjdict() async throws {
    try await seedEjdict(["phrase": "句、成句"])
    let provider = makeProvider(kaikki: { .init(status: 502, body: "bad gateway") })

    let info = try #require(try await provider.fetch("phrase"))

    #expect(info.meaning == "句、成句")
    #expect(info.ipa == "")
  }

  @Test("kaikki が 502 で EJDict も miss なら WordInfoError")
  func throwsOnKaikkiFailureWithoutEjdict() async {
    let provider = makeProvider(kaikki: { .init(status: 502, body: "bad gateway") })
    await #expect(throws: WordInfoError.self) { try await provider.fetch("zzzzz") }
  }

  @Test("DeepL キー未設定なら翻訳を呼ばず exampleTranslation は空")
  func noDeeplWithoutKey() async throws {
    let info = try await makeProvider(kaikki: ok(kaikkiFixture)).fetch("serendipity")

    #expect(deeplCalls.count == 0)
    #expect(info?.exampleTranslation == "")
  }

  @Test("DeepL 失敗(キー不正)でも throw せず exampleTranslation 空で続行する")
  func continuesOnDeeplFailure() async throws {
    let info = try #require(try await makeProvider(kaikki: ok(kaikkiFixture), deeplApiKey: "bad-key").fetch("serendipity"))

    #expect(deeplCalls.count == 1)
    #expect(info.exampleTranslation == "")
    #expect(info.exampleEn == "It was serendipity that brought them together.")
  }

  @Test("繁体字: EJDict は引かず、kaikki の北京語の訳語を繁体字で採る")
  func traditionalChineseMeaning() async throws {
    try await seedEjdict(["achieve": "成し遂げる"])

    let info = try #require(try await makeProvider(kaikki: ok(achieveJsonl), language: .zhHant).fetch("achieve"))

    #expect(info.meaning == "實現 / 達到 / 完成")
    #expect(info.translationLanguage == .zhHant)
  }

  @Test("繁体字: 日本語なら同じキャッシュから日本語の訳語を採る(EJDict 未収録時)")
  func japaneseFromSameCache() async throws {
    let info = try #require(try await makeProvider(kaikki: ok(achieveJsonl)).fetch("achieve"))

    #expect(info.meaning == "達成する")
    #expect(info.translationLanguage == .ja)
  }

  @Test("繁体字: Tatoeba の繁体字の訳を例文の訳にする")
  func traditionalChineseExample() async throws {
    let tatoeba = json([
      "data": [
        [
          "text": "How did you achieve that so quickly?",
          "translations": [["lang": "cmn", "script": "Hant", "text": "你怎麼這麼快就完成了？"]],
        ]
      ]
    ])
    let provider = makeProvider(kaikki: ok(achieveJsonl), tatoeba: ok(tatoeba), language: .zhHant)

    let info = try #require(try await provider.fetch("achieve"))

    #expect(info.exampleEn == "How did you achieve that so quickly?")
    #expect(info.exampleTranslation == "你怎麼這麼快就完成了？")
  }

  @Test("スペイン語: EJDict は引かず、kaikki の訳語をそのまま重複を畳んで採る")
  func spanishMeaning() async throws {
    try await seedEjdict(["achieve": "成し遂げる"])

    let info = try #require(try await makeProvider(kaikki: ok(achieveEsFrJsonl), language: .es).fetch("achieve"))

    #expect(info.meaning == "conseguir / lograr")
    #expect(info.translationLanguage == .es)
  }

  @Test("フランス語は同じキャッシュからフランス語の訳語を採る")
  func frenchMeaning() async throws {
    let info = try #require(try await makeProvider(kaikki: ok(achieveEsFrJsonl), language: .fr).fetch("achieve"))

    #expect(info.meaning == "accomplir / réaliser")
    #expect(info.translationLanguage == .fr)
  }

  @Test("スペイン語: Tatoeba のスペイン語の訳を例文の訳にする")
  func spanishExample() async throws {
    let tatoeba = json([
      "data": [
        [
          "text": "How did you achieve that so quickly?",
          "translations": [
            ["lang": "jpn", "text": "どうやってそんなに早く達成したの?"],
            ["lang": "spa", "text": "¿Cómo lo lograste tan rápido?"],
          ],
        ]
      ]
    ])
    let provider = makeProvider(kaikki: ok(achieveEsFrJsonl), tatoeba: ok(tatoeba), language: .es)

    let info = try #require(try await provider.fetch("achieve"))

    #expect(info.exampleEn == "How did you achieve that so quickly?")
    #expect(info.exampleTranslation == "¿Cómo lo lograste tan rápido?")
  }

  @Test("英語の語義: 除外タグの無い最初の語義を 1 文だけ採る")
  func englishDefinition() async throws {
    try await seedEjdict(["commute": "通勤する"])

    let info = try #require(
      try await makeProvider(kaikki: ok(commuteDefinitionJsonl), language: .enDefinition).fetch("commute"))

    // obsolete を飛ばし、下位の語義はそれ自身(最後の文)を採る。
    // 2 品詞目以降の語義は足さない。EJDict・訳語は使わない。
    #expect(info.meaning == "To reduce the sentence previously given.")
    #expect(info.translationLanguage == .enDefinition)
  }

  @Test("英語の語義: 例文は訳無しで採り、DeepL で訳さない")
  func englishDefinitionExample() async throws {
    let tatoeba = json(["data": [["text": "I commute to work by train every day.", "translations": []]]])
    let provider = makeProvider(
      kaikki: ok(commuteDefinitionJsonl), tatoeba: ok(tatoeba), deeplApiKey: "key", language: .enDefinition)

    let info = try #require(try await provider.fetch("commute"))

    #expect(info.exampleEn == "I commute to work by train every day.")
    #expect(info.exampleTranslation == "")
    #expect(deeplCalls.count == 0)
  }
}

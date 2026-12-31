import EitangochoData
import EitangochoWordInfo
import Foundation
import Testing

@testable import Eitangocho

/// Flutter 版の word_registration_notifier_test.dart と word_registration_state_test.dart を移したもの。
@MainActor
struct WordRegistrationModelTests {
  /// 自動入力のテスト用(実際の取得元を呼ばない)。
  private struct FakeWordInfoProvider: WordInfoProvider {
    let handler: @Sendable (String) async throws -> WordInfo?
    var suggestions: @Sendable (String) -> [String] = { _ in [] }
    func fetch(_ word: String) async throws -> WordInfo? { try await handler(word) }
    func spellingSuggestions(for word: String) async -> [String] { suggestions(word) }
  }

  nonisolated private final class Box<T>: @unchecked Sendable {
    var value: T
    init(_ value: T) { self.value = value }
  }

  nonisolated private static let fetchedInfo = WordInfo(
    word: "serendipity", ipa: "/ˌsɛɹənˈdɪpɪti/", partsOfSpeech: [.noun], meaning: "思わぬ発見",
    exampleEn: "It was pure serendipity.", exampleTranslation: "まったくの偶然だった。",
    audioUrl: "https://example.com/a.mp3")

  private let database: AppDatabase
  private let analytics = FakeAnalyticsClient()

  init() throws {
    database = try AppDatabase.inMemory()
  }

  private func makeModel(
    language: TranslationLanguage = .ja, resetsAfterSave: Bool = true,
    _ handler: @escaping @Sendable (String) async throws -> WordInfo? = { _ in nil }
  ) -> WordRegistrationModel {
    makeModel(language: language, resetsAfterSave: resetsAfterSave, wordInfo: FakeWordInfoProvider(handler: handler))
  }

  private func makeModel(
    language: TranslationLanguage = .ja, resetsAfterSave: Bool = true, wordInfo: FakeWordInfoProvider
  ) -> WordRegistrationModel {
    WordRegistrationModel(
      dao: database.wordDao, wordInfo: wordInfo, analytics: AnalyticsLogger(analytics),
      resetsAfterSave: resetsAfterSave,
      // インジケータの最短時間はテストでは待たない
      minimumLoading: .zero, currentLanguage: { language })
  }

  private func fill(_ model: WordRegistrationModel, word: String, meaning: String, ipa: String = "", exampleEn: String = "") {
    model.word = word
    model.meaning = meaning
    model.ipa = ipa
    model.exampleEn = exampleEn
  }

  // MARK: - 未保存の入力

  @Test func 自動入力したままなら未保存とみなさず書き換えたら未保存とみなす() async {
    let model = makeModel { _ in Self.fetchedInfo }
    model.word = "serendipity"
    #expect(!model.hasUnsavedChanges)
    await model.autoFill()
    #expect(model.step == .form)
    #expect(!model.hasUnsavedChanges)

    model.meaning = "幸運な偶然"
    #expect(model.hasEditedFields)
    #expect(model.hasUnsavedChanges)
    model.meaning = Self.fetchedInfo.meaning
    #expect(!model.hasUnsavedChanges)

    model.togglePartOfSpeech(.verb)
    #expect(model.hasEditedFields)
  }

  @Test func グループやブックマークは閉じるときだけ未保存とみなす() {
    let model = makeModel()
    model.word = "apple"
    model.skipToManual()
    #expect(!model.hasUnsavedChanges)
    model.bookmarked = true
    #expect(!model.hasEditedFields)
    #expect(model.hasUnsavedChanges)
  }

  // MARK: - 保存

  @Test func 英単語が空だとエラーになり保存されない() async throws {
    let model = makeModel()
    fill(model, word: "  ", meaning: "りんご")
    #expect(await model.save() == false)
    #expect(model.error == .requiredFields)
    #expect(try await database.wordDao.getAll().isEmpty)
  }

  @Test func 訳が空だとエラーになり保存されない() async throws {
    let model = makeModel()
    fill(model, word: "apple", meaning: " ")
    #expect(await model.save() == false)
    #expect(model.error == .requiredFields)
  }

  @Test func 保存するとDAOにinsertされ最初のステップに戻る() async throws {
    let model = makeModel()
    fill(model, word: " apple ", meaning: " りんご ", ipa: "/ˈæpəl/", exampleEn: "An apple a day.")
    #expect(await model.save())
    let words = try await database.wordDao.getAll()
    #expect(words.map(\.word) == ["apple"])
    #expect(words.first?.meaning == "りんご")
    #expect(words.first?.exampleEn == "An apple a day.")
    #expect(words.first?.translationLanguage == "ja")
    #expect(model.step == .input)
    #expect(model.word.isEmpty)
    #expect(model.registeredWord == "apple")
  }

  @Test func 戻さない設定では保存してもフォームのまま() async throws {
    let model = makeModel(resetsAfterSave: false)
    model.word = "apple"
    model.skipToManual()
    model.meaning = "りんご"
    #expect(await model.save())
    #expect(try await database.wordDao.getAll().map(\.word) == ["apple"])
    #expect(model.step == .form)
    #expect(model.word == "apple")
    #expect(model.registeredWord == nil)
  }

  @Test func 続けて登録では入力の最初に戻り欄と選択を空にして語数を数える() async throws {
    let model = makeModel(resetsAfterSave: false)
    model.word = "apple"
    model.skipToManual()
    model.meaning = "りんご"
    model.note = "メモ"
    model.bookmarked = true
    model.toggleGroup("g1")
    #expect(await model.save(continues: true))
    #expect(model.step == .input)
    #expect(model.word.isEmpty && model.meaning.isEmpty && model.note.isEmpty)
    #expect(model.bookmarked == false && model.groupIds.isEmpty)
    #expect(model.registeredWord == "apple")
    #expect(model.registeredCount == 1)

    model.word = "banana"
    model.skipToManual()
    #expect(model.registeredWord == nil, "次の単語に進んだら知らせを消す")
    model.meaning = "バナナ"
    #expect(await model.save())
    #expect(model.registeredCount == 2)
    #expect(try await database.wordDao.getAll().count == 2)
    #expect(analytics.eventsNamed("word_registered").map { $0["to"] } == ["next", "list"])
    #expect(
      analytics.eventsNamed("word_group_changed") == [["to": "added", "screen": "registration"]],
      "グループを選ばなかった 2 語目では送らない")
  }

  @Test func 続けて登録でも保存できなければ入力を残し語数に数えない() async throws {
    let model = makeModel(resetsAfterSave: false)
    model.word = "apple"
    model.skipToManual()
    model.note = "メモ"
    #expect(await model.save(continues: true) == false)
    #expect(model.step == .form)
    #expect(model.word == "apple" && model.note == "メモ")
    #expect(model.error == .requiredFields)
    #expect(model.registeredCount == 0)
  }

  @Test func 保存の途中に重ねて押しても1件だけ登録する() async throws {
    let model = makeModel()
    fill(model, word: "apple", meaning: "りんご")
    // 登録の連打。1 回目が重複の確認(DB)を待っている間に 2 回目が来る。
    let resume = holdDatabase(database)
    let first = Task { await model.save() }
    try await letTasksReachDatabase()
    let second = Task { await model.save() }
    try await letTasksReachDatabase()
    resume()
    #expect(await first.value)
    #expect(await second.value == false)
    #expect(try await database.wordDao.getAll().map(\.word) == ["apple"])
  }

  @Test func 自動入力の途中に重ねて呼んでも取得は1回だけ() async throws {
    let calls = Box(0)
    let model = makeModel { _ in
      calls.value += 1
      return Self.fetchedInfo
    }
    model.word = "serendipity"
    let resume = holdDatabase(database)
    let first = Task { await model.autoFill() }
    try await letTasksReachDatabase()
    let second = Task { await model.autoFill() }
    try await letTasksReachDatabase()
    resume()
    await first.value
    await second.value
    #expect(calls.value == 1)
    #expect(analytics.eventsNamed("autofill_result").count == 1)
  }

  @Test func 品詞を未選択のまま保存するとその他が補われる() async throws {
    let model = makeModel()
    fill(model, word: "apple", meaning: "りんご")
    await model.save()
    #expect(try await database.wordDao.getAll().first?.partsOfSpeech == [.other])
  }

  @Test func 手動で選んだ品詞はタップ順ではなく規定順で保存される() async throws {
    let model = makeModel()
    // 形容詞 → 名詞 の順に押す。
    model.togglePartOfSpeech(.adjective)
    model.togglePartOfSpeech(.noun)
    fill(model, word: "light", meaning: "光")
    await model.save()
    // 先頭の品詞でバッジ色が決まるため、押した順に引きずられないこと。
    #expect(try await database.wordDao.getAll().first?.partsOfSpeech == [.noun, .adjective])
  }

  @Test func 手動入力なら今の訳の言語で保存する() async throws {
    let model = makeModel(language: .zhHant)
    fill(model, word: "apple", meaning: "蘋果")
    await model.save()
    #expect(try await database.wordDao.getAll().first?.translationLanguage == "zh-Hant")
  }

  // MARK: - 自動入力

  @Test func 空入力はエラーを表示しinputに留まる() async {
    let model = makeModel()
    model.word = "  "
    await model.autoFill()
    #expect(model.step == .input)
    #expect(model.error == .emptyWord)
  }

  @Test func 成功するとformへ進み取得結果と品詞が入る() async {
    let model = makeModel { _ in Self.fetchedInfo }
    model.word = "serendipity"
    await model.autoFill()
    #expect(model.step == .form)
    #expect(model.fetched == Self.fetchedInfo)
    #expect(model.selectedPartsOfSpeech == [.noun])
    #expect(model.meaning == "思わぬ発見")
    #expect(model.autoFilledFields.contains(.meaning))
    #expect(!model.translationFailed)
  }

  @Test func 未収録ならformへ進みnotFoundが立つ() async {
    let model = makeModel { _ in nil }
    model.word = "zzzzz"
    await model.autoFill()
    #expect(model.step == .form)
    #expect(model.notFound)
    #expect(model.notice == .notFound)
    // 英単語はステップ 1 の入力のまま残す。
    #expect(model.word == "zzzzz")
  }

  @Test func 綴りの候補を受け取り押すとその語で自動入力し直す() async {
    let model = makeModel(
      wordInfo: FakeWordInfoProvider(
        handler: { $0 == "serendipity" ? Self.fetchedInfo : nil },
        suggestions: { $0 == "serendipty" ? ["serendipity"] : [] }))
    model.word = "serendipty"
    await model.autoFill()
    #expect(model.notice == .notFound)
    #expect(model.spellingSuggestions == ["serendipity"])

    await model.applySpellingSuggestion("serendipity")
    #expect(model.word == "serendipity")
    #expect(model.meaning == "思わぬ発見")
    #expect(model.spellingSuggestions.isEmpty)
    #expect(model.notice == nil)
  }

  @Test func 取得に失敗したらinputに戻しエラーを表示する() async {
    let model = makeModel { _ in throw WordInfoError("offline") }
    model.word = "apple"
    await model.autoFill()
    #expect(model.step == .input)
    #expect(model.error == .fetchFailed)
  }

  // DeepL のキーは条件に含めない。辞書側の例文を採って訳が無い場合に警告を出すため。
  @Test func 英例文ありなのに訳が空ならtranslationFailed() async {
    var info = Self.fetchedInfo
    info.exampleTranslation = ""
    let fetched = info
    let model = makeModel { _ in fetched }
    model.word = "serendipity"
    await model.autoFill()
    #expect(model.translationFailed)
  }

  // 英語の語義は例文の訳を持たないので、空が正常。
  @Test func 英語の語義なら訳が空でもtranslationFailedは立たない() async {
    var info = Self.fetchedInfo
    info.exampleTranslation = ""
    info.translationLanguage = .enDefinition
    let fetched = info
    let model = makeModel { _ in fetched }
    model.word = "serendipity"
    await model.autoFill()
    #expect(!model.translationFailed)
  }

  @Test func 英例文が無ければtranslationFailedは立たない() async {
    var info = Self.fetchedInfo
    info.exampleEn = ""
    info.exampleTranslation = ""
    let fetched = info
    let model = makeModel { _ in fetched }
    model.word = "serendipity"
    await model.autoFill()
    #expect(!model.translationFailed)
  }

  @Test func 自動入力後に保存するとaudioUrlと取得した言語も書き込まれる() async throws {
    var info = Self.fetchedInfo
    info.translationLanguage = .fr
    let fetched = info
    let model = makeModel(language: .ja) { _ in fetched }
    model.word = "serendipity"
    await model.autoFill()
    await model.save()
    let saved = try await database.wordDao.getAll().first
    #expect(saved?.audioUrl == "https://example.com/a.mp3")
    #expect(saved?.translationLanguage == "fr")
  }

  @Test func 自動取得の品詞順は保たれ手動で足した品詞は後ろに付く() async throws {
    // 辞書は動詞を先に返す語(run など)を想定する。
    let model = makeModel { _ in WordInfo(word: "run", ipa: "/ɹʌn/", partsOfSpeech: [.verb, .noun], meaning: "走る") }
    model.word = "run"
    await model.autoFill()
    // 動詞を外して付け直し、形容詞を足す。
    model.togglePartOfSpeech(.verb)
    model.togglePartOfSpeech(.verb)
    model.togglePartOfSpeech(.adjective)
    await model.save()
    // 辞書の主用法(動詞)が先頭のままで、バッジは動詞色になる。
    #expect(try await database.wordDao.getAll().first?.partsOfSpeech == [.verb, .noun, .adjective])
  }

  @Test func backToInputで取得結果と品詞の選択と入力が破棄される() async {
    let model = makeModel { _ in Self.fetchedInfo }
    model.word = "serendipity"
    await model.autoFill()
    model.backToInput()
    #expect(model.step == .input)
    #expect(model.fetched == nil)
    #expect(model.selectedPartsOfSpeech.isEmpty)
    #expect(model.meaning.isEmpty)
    #expect(!model.autoFilledFields.contains(.meaning))
  }

  @Test func skipToManualは取得結果なしでformへ進む() {
    let model = makeModel()
    model.skipToManual()
    #expect(model.step == .form)
    #expect(model.fetched == nil)
    #expect(!model.notFound)
    #expect(model.notice == nil)
  }

  @Test func 欄を空にすると自動で埋めた欄に数えない() async {
    let model = makeModel { _ in Self.fetchedInfo }
    model.word = "serendipity"
    await model.autoFill()
    model.ipa = ""
    #expect(!model.autoFilledFields.contains(.ipa))
    // 打ち直しても戻らない(自動入力の値ではなくなったため)。
    model.ipa = "/x/"
    #expect(!model.autoFilledFields.contains(.ipa))
  }

  // MARK: - 重複登録

  private func insertApple() async throws {
    try await database.wordDao.insertWord(NewWord(word: "apple", meaning: "りんご"))
  }

  @Test func 登録済みならautoFillは辞書を引かずinputに留まる() async throws {
    try await insertApple()
    let called = Box(false)
    let model = makeModel { _ in
      called.value = true
      return nil
    }
    model.word = "apple"
    await model.autoFill()
    #expect(!called.value)
    #expect(model.step == .input)
    #expect(model.error == .duplicate("apple"))
  }

  @Test func 大文字違いと前後空白でもautoFillは弾く() async throws {
    try await insertApple()
    let model = makeModel()
    model.word = "  Apple "
    await model.autoFill()
    #expect(model.error == .duplicate("apple"))
  }

  @Test func saveも弾き単語は増えない() async throws {
    try await insertApple()
    let model = makeModel()
    fill(model, word: "Apple", meaning: "りんご")
    #expect(await model.save() == false)
    #expect(model.error == .duplicate("apple"))
    #expect(try await database.wordDao.getAll().count == 1)
  }

  // MARK: - 活用形の原形への置き換え

  @Test func 活用形を原形に置き換えたら見出しを原形にして知らせる() async {
    let model = makeModel { _ in WordInfo(word: "run", meaning: "走る") }
    model.word = "ran"
    await model.autoFill()
    #expect(model.step == .form)
    #expect(model.word == "run")
    #expect(model.replacedInput == "ran")
    #expect(model.baseFormNotice != nil)
  }

  @Test func 大文字の入力は置き換えに数えない() async {
    let model = makeModel { _ in Self.fetchedInfo }
    model.word = "Serendipity"
    await model.autoFill()
    #expect(model.replacedInput == nil)
    #expect(model.baseFormNotice == nil)
  }

  @Test func 空白の有無だけの違いは置き換えに数えない() async {
    let model = makeModel { _ in WordInfo(word: "ice cream", meaning: "アイスクリーム") }
    model.word = "icecream"
    await model.autoFill()
    #expect(model.word == "ice cream")
    #expect(model.replacedInput == nil)
  }

  @Test func 原形が登録済みなら重複で止める() async throws {
    try await insertApple()
    let model = makeModel { _ in WordInfo(word: "apple", meaning: "りんご") }
    model.word = "apples"
    await model.autoFill()
    #expect(model.step == .input)
    #expect(model.error == .duplicate("apple"))
  }

  @Test func 戻ると置き換えの知らせを消す() async {
    let model = makeModel { _ in WordInfo(word: "run", meaning: "走る") }
    model.word = "ran"
    await model.autoFill()
    model.backToInput()
    #expect(model.replacedInput == nil)
  }

  // MARK: - 句動詞の空白の正規化

  @Test func autoFillは語間の連続空白を1つに畳んで辞書を引く() async {
    let requested = Box<String?>(nil)
    let model = makeModel { word in
      requested.value = word
      return nil
    }
    model.word = "  give   up "
    await model.autoFill()
    #expect(requested.value == "give up")
  }

  @Test func saveも畳んだ形で保存する() async throws {
    let model = makeModel()
    fill(model, word: "give   up", meaning: "あきらめる")
    await model.save()
    #expect(try await database.wordDao.getAll().first?.word == "give up")
  }

  // MARK: - 警告(word_registration_state_test)

  private func notice(_ info: WordInfo) async -> WordRegistrationModel.Notice? {
    let model = makeModel { _ in info }
    model.word = info.word
    await model.autoFill()
    return model.notice
  }

  @Test func 全部埋まっていれば警告を出さない() async {
    #expect(await notice(Self.fetchedInfo) == nil)
  }

  // EJDict は句動詞を 1 件も収録していないため、句動詞ではこれが常態になる。
  @Test func 訳が空なら他が埋まっていても訳の不足を先に伝える() async {
    var info = Self.fetchedInfo
    info.meaning = ""
    #expect(await notice(info) == .meaningNotFound)
  }

  @Test func 訳だけ取れたときはIPAと例文の不足を伝える() async {
    var info = Self.fetchedInfo
    info.ipa = ""
    info.exampleEn = ""
    #expect(await notice(info) == .onlyMeaningFound)
  }

  // MARK: - 計測

  nonisolated private static let phraseInfo = WordInfo(
    word: "give up", ipa: "/ɡɪv ʌp/", meaning: "あきらめる", exampleEn: "Never give up.")

  @Test func 自動入力の結果を送る_取得_未収録_失敗() async {
    let results = Box<[@Sendable () throws -> WordInfo?]>([
      { Self.phraseInfo }, { nil }, { throw WordInfoError("offline") },
    ])
    let model = makeModel { _ in try results.value.removeFirst()() }
    for word in ["give up", "zzzzz", "apple"] {
      model.word = word
      await model.autoFill()
      model.backToInput()
    }
    #expect(
      analytics.eventsNamed("autofill_result") == [
        ["result": "success", "notice": "none", "is_phrase": "true"],
        ["result": "not_found", "is_phrase": "false"],
        ["result": "fetch_failed", "is_phrase": "false"],
      ])
  }

  @Test func 自動入力の値から書き換えた項目を送る_前後の空白は書き換えとみなさない() async {
    let model = makeModel { _ in Self.phraseInfo }
    model.word = "give up"
    await model.autoFill()
    model.ipa = " /ɡɪv ʌp/ "
    model.meaning = "諦める"
    #expect(await model.save())
    #expect(
      analytics.eventsNamed("word_registered") == [
        ["method": "autofill", "edited_meaning": "true", "edited_example": "false", "edited_ipa": "false"]
      ])
  }

  @Test func 保存できなかったときは登録を送らない() async {
    let model = makeModel()
    fill(model, word: "apple", meaning: "")
    #expect(await model.save() == false)
    #expect(analytics.eventsNamed("word_registered").isEmpty)
  }
}

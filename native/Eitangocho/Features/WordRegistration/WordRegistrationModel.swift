import EitangochoData
import EitangochoWordInfo
import Foundation
import Observation

/// 単語登録の 2 ステップ(英単語の入力 → 自動入力 → 確認フォーム)。
/// Flutter 版の WordRegistrationNotifier / WordRegistrationState と、画面が持っていた入力欄の値。
///
/// 画面を離れたら破棄する(登録の画面に戻ると最初のステップから始まる)。
@Observable
final class WordRegistrationModel {
  enum Step: Sendable {
    /// ステップ 1: 英単語の入力(自動入力 or 手動へスキップ)
    case input
    /// 辞書データ取得中
    case loading
    /// ステップ 2: 確認・修正フォーム
    case form
  }

  /// 入力を止めるエラーの種類。文言は表示の側で組み立てる。
  enum RegistrationError: Equatable, Sendable {
    /// 既に登録済み。word は登録済みの表記(大文字小文字は保存されたまま)。
    case duplicate(String)
    /// 英単語が空。
    case emptyWord
    /// 辞書の取得に失敗した(通信など)。
    case fetchFailed
    /// 必須項目(英単語・訳)が空。
    case requiredFields
  }

  /// 確認フォームの上部に出す警告の種類(自動入力で埋まらなかった項目を伝える)。
  enum Notice: Equatable, Sendable {
    /// 辞書に見つからなかった(全項目を手入力)。
    case notFound
    /// 訳だけ見つからなかった。
    case meaningNotFound
    /// 訳だけ見つかり、発音記号・例文が見つからなかった。
    case onlyMeaningFound
  }

  /// 自動入力のバッジを出す欄。
  enum Field: Sendable {
    case ipa, meaning, partsOfSpeech, exampleEn, exampleTranslation
  }

  private(set) var step: Step = .input
  /// 自動入力の取得結果。手動入力(スキップ・未収録)のときは nil。
  /// audioUrl はフォームに出さず、保存時にここから words へ書き込む。
  private(set) var fetched: WordInfo?
  /// 自動入力したが辞書に未収録だった
  private(set) var notFound = false
  /// 英例文はあるのに訳が取れなかった(訳は空のまま続行し警告を出す)
  private(set) var translationFailed = false
  /// 自動入力で活用形を原形に置き換えたときの、元の入力(ran → run の ran)。置き換えていなければ nil。
  private(set) var replacedInput: String?
  /// 綴りを誤ったとみられる入力の、正しい綴りの候補(「もしかして」)。置き換えず、押されたらその語で引き直す。
  private(set) var spellingSuggestions: [String] = []
  private(set) var selectedPartsOfSpeech: Set<PartOfSpeech> = []
  private(set) var error: RegistrationError?
  /// 登録と同時にブックマークを付けるか(iOS の登録シートの見出しの 🔖)。登録し終えたら外す。
  var bookmarked = false
  /// 登録と同時に入れる利用者のグループの ID(押した順。ブックマークは `bookmarked` で持つ)。登録し終えたら外す。
  private(set) var groupIds: [String] = []
  /// 直前に登録した単語。ステップ 1 に「登録しました」と出すために持つ。
  /// 次の単語の取得・手動入力に進んだら消す。
  private(set) var registeredWord: String?
  /// この画面を開いてから登録した語数。iOS はシートを閉じたときの案内(レビュー依頼など)の判定に使う。
  private(set) var registeredCount = 0

  // 入力欄の値。英単語はステップ 1 とフォームで共有する。
  var word = ""
  /// フォームを開いた時点の英単語(書き換えたかの判定に使う)。
  private var formWord = ""
  var ipa = "" { didSet { clearBadgeIfEmpty(.ipa, ipa) } }
  var meaning = "" { didSet { clearBadgeIfEmpty(.meaning, meaning) } }
  var exampleEn = "" { didSet { clearBadgeIfEmpty(.exampleEn, exampleEn) } }
  var exampleTranslation = "" { didSet { clearBadgeIfEmpty(.exampleTranslation, exampleTranslation) } }
  /// メモ。自動入力の対象にしないので、バッジも付かない。
  var note = ""

  /// 「自動入力」バッジを出している欄。取得結果で埋めたときに立て、その欄を空にしたら消す。
  private(set) var autoFilledFields: Set<Field> = []

  /// 自動入力の取得・保存の途中か。連打(ボタンと Enter の重ね押しを含む)で 2 回目が
  /// 1 回目の重複の確認を待っている間に通ると、同じ単語が 2 件登録されるので止める。
  @ObservationIgnored private var busy = false

  @ObservationIgnored private let dao: WordDao
  @ObservationIgnored private let wordInfo: any WordInfoProvider
  @ObservationIgnored private let analytics: AnalyticsLogger
  @ObservationIgnored private let currentLanguage: () -> TranslationLanguage
  /// 保存できたら最初のステップへ戻すか。macOS は登録の画面に留まって続けて登録するので戻す。
  /// iOS は「登録」ではシートを閉じるので戻さない(戻すと、閉じていくシートに入力の画面と広告が出る)。
  /// iOS で続けて登録するときは `save(continues:)` で戻す。
  @ObservationIgnored private let resetsAfterSave: Bool
  /// 自動入力の読み込み中の表示を見せる最短の時間。同梱の辞書に載る語は通信せずすぐ返るため、
  /// そのままでは表示が一瞬だけ出て画面が飛んだように見える。
  @ObservationIgnored private let minimumLoading: Duration

  init(
    dao: WordDao, wordInfo: any WordInfoProvider, analytics: AnalyticsLogger,
    resetsAfterSave: Bool = true, minimumLoading: Duration = .milliseconds(500),
    currentLanguage: @escaping () -> TranslationLanguage
  ) {
    self.dao = dao
    self.wordInfo = wordInfo
    self.analytics = analytics
    self.resetsAfterSave = resetsAfterSave
    self.minimumLoading = minimumLoading
    self.currentLanguage = currentLanguage
  }

  /// 確認フォームの上部に出す警告(無ければ nil)。
  var notice: Notice? {
    if notFound { return .notFound }
    guard let fetched else { return nil }
    // 訳は必須項目なので、空なら他に何が埋まっていてもまずこれを伝える。
    // EJDict は句動詞を 1 件も収録していないため、句動詞ではこれが常態になる。
    if fetched.meaning.isEmpty { return .meaningNotFound }
    // audioUrl は画面に出さないので、文言どおり IPA と例文だけで判定する。
    if fetched.ipa.isEmpty && fetched.exampleEn.isEmpty { return .onlyMeaningFound }
    return nil
  }

  /// ステップ 1 に出すエラー。「英単語を入力してください」は、打ち始めたら消す(入力済みの欄の下に残ると事実と合わない)。
  var inputError: RegistrationError? {
    error == .emptyWord && !normalizeHeadword(word).isEmpty ? nil : error
  }

  /// 活用形を原形に置き換えたことの注意(置き換えていなければ nil)。
  var baseFormNotice: String? {
    guard let replacedInput, let base = fetched?.word else { return nil }
    return RegistrationMessages.baseForm(input: replacedInput, baseForm: base)
  }

  /// フォームの欄を、開いた時点(自動入力の結果か空)から書き換えたか。「戻る」で消える分。
  var hasEditedFields: Bool {
    guard step == .form else { return false }
    return word != formWord || ipa != fetched?.ipa ?? "" || meaning != fetched?.meaning ?? ""
      || exampleEn != fetched?.exampleEn ?? "" || exampleTranslation != fetched?.exampleTranslation ?? ""
      || !note.isEmpty || selectedPartsOfSpeech != Set(fetched?.partsOfSpeech ?? [])
  }

  /// 閉じると消える入力があるか。自動入力したままなら、1 語打ち直せば元に戻るので数えない。
  var hasUnsavedChanges: Bool {
    step == .form && (hasEditedFields || bookmarked || !groupIds.isEmpty)
  }

  /// ステップ 1 の「自動入力」。取得成功・未収録ならフォームへ、失敗ならステップ 1 に戻す。
  func autoFill() async {
    guard !busy else { return }
    let headword = normalizeHeadword(word)
    guard !headword.isEmpty else {
      error = .emptyWord
      return
    }
    busy = true
    defer { busy = false }
    // 辞書を引く前に重複を弾く(登録できない単語のために通信しない)。
    if await rejectIfDuplicate(headword) { return }
    step = .loading
    error = nil
    registeredWord = nil
    replacedInput = nil
    spellingSuggestions = []
    // 句(空白を含む見出し語)は辞書の収録が薄いので、取得率を分けて見る。
    let isPhrase = headword.contains(" ")
    do {
      guard let info = try await fetchShowingIndicator(headword) else {
        spellingSuggestions = await wordInfo.spellingSuggestions(for: headword)
        notFound = true
        enterForm(with: nil)
        analytics.logAutofillResult(.notFound, isPhrase: isPhrase)
        return
      }
      // 活用形を辞書の原形に寄せたときは、原形で重複を見直す(run が登録済みなら ran で登録させない)。
      // provider は小文字にした見出し(固有名詞は辞書の表記 Japan)を返すので、大文字・小文字の違い
      // (Apple → apple、japan → Japan)は置き換えに数えない。
      if info.word.lowercased() != headword.lowercased() {
        if await rejectIfDuplicate(info.word) {
          step = .input
          return
        }
        // 空白の有無だけの違い(icecream → ice cream)も、原形への置き換えではないので知らせない。
        if Self.spaceless(info.word) != Self.spaceless(headword) { replacedInput = headword }
      }
      spellingSuggestions = await wordInfo.spellingSuggestions(for: headword)
      notFound = false
      selectedPartsOfSpeech = Set(info.partsOfSpeech)
      // 抽象は翻訳の失敗を返せないため、「英例文はあるのに訳が空」を失敗とみなす
      // (取得成功で空になることは実質ない)。辞書側(kaikki)の例文を採ったときは
      // 対訳が無いのでここに該当する。例文の訳を持たない言語(英語の語義)では空が正常。
      translationFailed = info.translationLanguage.translatesExamples && !info.exampleEn.isEmpty && info.exampleTranslation.isEmpty
      enterForm(with: info)
      analytics.logAutofillResult(.success, isPhrase: isPhrase, notice: notice)
      if info.prebuiltDictionaryMiss {
        analytics.logAutofillDictionaryMiss(
          word: info.word, language: info.translationLanguage, isPhrase: isPhrase,
          missing: AutofillMissingField.of(info))
      }
    } catch {
      step = .input
      self.error = .fetchFailed
      analytics.logAutofillResult(.fetchFailed, isPhrase: isPhrase)
    }
  }

  private static func spaceless(_ word: String) -> String {
    word.lowercased().filter { $0 != " " && $0 != "-" }
  }

  /// 単語情報を引く。速く返っても、インジケータを minimumLoading までは出しておく(失敗も同じ)。
  private func fetchShowingIndicator(_ headword: String) async throws -> WordInfo? {
    let deadline = ContinuousClock.now + minimumLoading
    do {
      let info = try await wordInfo.fetch(headword)
      try? await Task.sleep(until: deadline, clock: .continuous)
      return info
    } catch {
      try? await Task.sleep(until: deadline, clock: .continuous)
      throw error
    }
  }

  /// 「もしかして」の候補を押した。英単語をその語にして、自動入力をやり直す。
  func applySpellingSuggestion(_ suggestion: String) async {
    word = suggestion
    await autoFill()
  }

  /// ステップ 1 の「スキップして手動で入力する」(空のフォームへ)。
  func skipToManual() {
    notFound = false
    replacedInput = nil
    spellingSuggestions = []
    translationFailed = false
    error = nil
    registeredWord = nil
    enterForm(with: nil)
  }

  /// フォームの「戻る」(ステップ 1 へ。取得結果は破棄する)。
  func backToInput() {
    step = .input
    fetched = nil
    notFound = false
    replacedInput = nil
    spellingSuggestions = []
    translationFailed = false
    error = nil
    selectedPartsOfSpeech = []
    clearFormFields()
  }

  func togglePartOfSpeech(_ pos: PartOfSpeech) {
    if selectedPartsOfSpeech.contains(pos) { selectedPartsOfSpeech.remove(pos) } else { selectedPartsOfSpeech.insert(pos) }
    error = nil
  }

  /// 保存する。保存できたら、`resetsAfterSave` のときと `continues`(iOS の「続けて登録」)のときは最初のステップへ戻す。
  @discardableResult
  func save(continues: Bool = false) async -> Bool {
    guard !busy else { return false }
    let headword = normalizeHeadword(word)
    let trimmedMeaning = meaning.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !headword.isEmpty, !trimmedMeaning.isEmpty else {
      error = .requiredFields
      return false
    }
    busy = true
    defer { busy = false }
    // 押した時点の 🔖 とグループを控え、保存と計測の両方に使う(書き込みを待つ間に 🔖 を押されても食い違わないように)。
    let bookmarked = self.bookmarked
    let userGroupIds = self.groupIds
    let groupIds = (bookmarked ? [WordGroup.bookmarkID] : []) + userGroupIds
    // フォームでも英単語を書き換えられるため、保存時にも重複を見る
    // (ステップ 1 で弾いた単語に戻された場合もここで止まる)。
    if await rejectIfDuplicate(headword) { return false }

    // 自動入力した言語。手動入力なら今の訳の言語で書いたとみなす。
    let language = fetched?.translationLanguage ?? currentLanguage()
    // 自動取得できた並び(辞書の主用法が先頭)を保ち、手動で足した品詞は規定の順で後ろに置く。
    let partsOfSpeech =
      selectedPartsOfSpeech.isEmpty
      ? [PartOfSpeech.other] : selectedPartsOfSpeech.ordered(basedOn: fetched?.partsOfSpeech ?? [])
    do {
      try await dao.insertWord(
        NewWord(
          word: headword,
          meaning: trimmedMeaning,
          ipa: ipa.trimmingCharacters(in: .whitespacesAndNewlines),
          partsOfSpeech: partsOfSpeech,
          exampleEn: exampleEn.trimmingCharacters(in: .whitespacesAndNewlines),
          exampleTranslation: exampleTranslation.trimmingCharacters(in: .whitespacesAndNewlines),
          translationLanguage: language.storageCode,
          // audioUrl はフォームに出さない。今の辞書は音声の URL を返さないため常に空になるが、
          // 経路だけ残している(docs/design.md)。
          audioUrl: fetched?.audioUrl ?? "",
          groupIds: groupIds,
          note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        ))
    } catch {
      return false
    }
    // 自動入力の値をどの項目で書き換えたか(自動入力の品質の指標)。
    // フォームには取得値がそのまま入るので、保存値(trim 後)と比べる。
    let trim = { (value: String) in value.trimmingCharacters(in: .whitespacesAndNewlines) }
    analytics.logWordRegistered(
      autoFilled: fetched != nil,
      editedMeaning: fetched.map { trim($0.meaning) != trimmedMeaning } ?? false,
      editedExample: fetched.map { trim($0.exampleEn) != trim(exampleEn) } ?? false,
      editedIpa: fetched.map { trim($0.ipa) != trim(ipa) } ?? false,
      // macOS は登録の画面に留まる形しか無く、分ける意味が無いので送らない。
      destination: resetsAfterSave ? nil : (continues ? .next : .list))
    if bookmarked { analytics.logWordBookmarkToggled(isBookmarked: true, screen: .registration) }
    if !userGroupIds.isEmpty { analytics.logWordGroupChanged(.added, screen: .registration) }
    registeredCount += 1
    if resetsAfterSave || continues {
      reset()
      registeredWord = headword
    }
    return true
  }

  /// 最初の状態(ステップ 1)へ戻す。
  private func reset() {
    backToInput()
    word = ""
    registeredWord = nil
    bookmarked = false
    groupIds = []
  }

  /// グループの付け外し。
  func toggleGroup(_ id: String) {
    if let index = groupIds.firstIndex(of: id) {
      groupIds.remove(at: index)
    } else {
      groupIds.append(id)
    }
  }

  /// 既に登録済みの単語なら、エラーを立てて true を返す。
  /// 単語帳として同じ単語が 2 件並ぶのは事故なので、登録させずに止める。
  private func rejectIfDuplicate(_ headword: String) async -> Bool {
    guard let existing = try? await dao.findByWord(headword) else { return false }
    error = .duplicate(existing.word)
    return true
  }

  /// フォームへ進み、取得結果を入力欄に入れる(英単語はステップ 1 の値をそのまま残す)。
  private func enterForm(with info: WordInfo?) {
    fetched = info
    step = .form
    guard let info else {
      formWord = word
      clearFormFields()
      return
    }
    word = info.word
    formWord = info.word
    ipa = info.ipa
    meaning = info.meaning
    exampleEn = info.exampleEn
    exampleTranslation = info.exampleTranslation
    var fields: Set<Field> = []
    if !info.ipa.isEmpty { fields.insert(.ipa) }
    if !info.meaning.isEmpty { fields.insert(.meaning) }
    if !info.partsOfSpeech.isEmpty { fields.insert(.partsOfSpeech) }
    if !info.exampleEn.isEmpty { fields.insert(.exampleEn) }
    if !info.exampleTranslation.isEmpty { fields.insert(.exampleTranslation) }
    autoFilledFields = fields
  }

  private func clearFormFields() {
    ipa = ""
    meaning = ""
    exampleEn = ""
    exampleTranslation = ""
    note = ""
    autoFilledFields = []
  }

  private func clearBadgeIfEmpty(_ field: Field, _ value: String) {
    if value.isEmpty { autoFilledFields.remove(field) }
  }
}

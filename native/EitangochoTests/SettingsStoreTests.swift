import EitangochoData
import Foundation
import Testing

@testable import Eitangocho

/// Flutter 版の test/features/settings/data/settings_notifier_test.dart を移したもの。
/// 「次回読み込みでも復元される」は、同じ UserDefaults から作り直した SettingsStore で確かめる。
@MainActor
final class SettingsStoreTests {
  private let suiteName = "SettingsStoreTests-\(UUID().uuidString)"
  private let defaults: UserDefaults

  init() {
    defaults = UserDefaults(suiteName: suiteName)!
  }

  deinit {
    UserDefaults().removePersistentDomain(forName: suiteName)
  }

  private func makeStore(languages: [String] = ["en-US"]) -> SettingsStore {
    SettingsStore(defaults: defaults, preferredLanguages: languages)
  }

  @Test func 発音の速さは並びの順に遅くなる() {
    #expect(PronunciationSpeed.allCases.map(\.rate) == [1, 0.85, 0.7])
  }

  @Test func 発音の声と速さは次回読み込みでも復元される() {
    let settings = makeStore()
    settings.setPronunciationVoice(.google)
    settings.setPronunciationSpeed(.slow)
    #expect(makeStore().pronunciationVoice == .google)
    #expect(makeStore().pronunciationSpeed == .slow)
  }

  @Test func 未設定のときは既定値を返す() {
    let settings = makeStore()
    #expect(settings.quizDirection == .enToJa)
    #expect(settings.showIpa)
    #expect(settings.deeplApiKey.isEmpty)
    #expect(settings.uiScale == AppDimensions.defaultUiScale)
    // 学習中カードの既定は 2 列。
    #expect(settings.cardLayout == .twoColumns)
    // 全単語の並びの既定は登録日の新しい順(並び替え導入前と同じ)。
    #expect(settings.wordSortOrder == .newest)
    // 訳の言語は端末の優先言語から決まる。英語だけの端末は英語の語義になる。
    #expect(settings.translationLanguage == .enDefinition)
    #expect(settings.appearance == .light)
    #expect(settings.pronunciationVoice == .female)
    #expect(settings.pronunciationSpeed == .normal)
    // 学習のリマインダーはアプリの側では既定でオン(送るのは OS の許可もあるときだけ)。
    #expect(settings.reminderEnabled)
  }

  @Test func setReminderEnabledで更新され次回読み込みでも復元される() {
    makeStore().setReminderEnabled(false)
    #expect(!makeStore().reminderEnabled)
  }

  @Test func 訳の言語が未保存なら端末の言語から決めて保存しない() {
    #expect(makeStore(languages: ["zh-Hant-TW"]).translationLanguage == .zhHant)
    #expect(makeStore(languages: ["de-DE"]).translationLanguage == .enDefinition)
    #expect(makeStore(languages: ["ko-KR"]).translationLanguage == .ko)
    #expect(defaults.object(forKey: SettingsStore.Key.translationLanguage) == nil)
  }

  @Test func setTranslationLanguageで更新され次回読み込みでも復元される() {
    makeStore().setTranslationLanguage(.zhHant)
    #expect(makeStore().translationLanguage == .zhHant)
    // Flutter 版と同じく enum の名前で保存する(DB の storageCode の zh-Hant ではない)。
    #expect(defaults.string(forKey: "translationLanguage") == "zhHant")
  }

  @Test func setWordSortOrderで更新され次回読み込みでも復元される() {
    let store = makeStore()
    store.setWordSortOrder(.mostCorrect)
    #expect(store.wordSortOrder == .mostCorrect)
    #expect(makeStore().wordSortOrder == .mostCorrect)
  }

  @Test func setCardLayoutで更新され次回読み込みでも復元される() {
    let store = makeStore()
    store.setCardLayout(.oneColumn)
    #expect(store.cardLayout == .oneColumn)
    #expect(makeStore().cardLayout == .oneColumn)
  }

  @Test func setUiScaleは範囲外の値をminとmaxに丸めて保存する() {
    let store = makeStore()
    store.setUiScale(1.3)
    #expect(store.uiScale == 1.3)
    store.setUiScale(99)
    #expect(store.uiScale == AppDimensions.maxUiScale)
    #expect(makeStore().uiScale == AppDimensions.maxUiScale)
  }

  @Test func setQuizDirectionとsetShowIpaとsetDeeplApiKeyで更新される() {
    let store = makeStore()
    store.setQuizDirection(.jaToEn)
    store.setShowIpa(false)
    store.setDeeplApiKey(" my-key ")
    #expect(store.quizDirection == .jaToEn)
    #expect(!store.showIpa)
    // 前後の空白は取り除いて保存する
    #expect(store.deeplApiKey == "my-key")
    let reloaded = makeStore()
    #expect(reloaded.quizDirection == .jaToEn)
    #expect(!reloaded.showIpa)
    #expect(reloaded.deeplApiKey == "my-key")
  }

  @Test func クイズの出題元と問題数と一巡の開始日時を保存して読み直せる() {
    let store = makeStore()
    #expect(store.quizSource == nil)
    #expect(store.quizQuestionCount == .ten)
    #expect(store.quizCycleStarts.isEmpty)
    store.setQuizSource(.bookmarks)
    store.setQuizQuestionCount(.all)
    store.setQuizCycleStart(.learned, Date(timeIntervalSince1970: 1_790_000_000.7))
    let reloaded = makeStore()
    #expect(reloaded.quizSource == .bookmarks)
    #expect(reloaded.quizQuestionCount == .all)
    #expect(reloaded.quizCycleStarts == [.learned: Date(timeIntervalSince1970: 1_790_000_000.7)])
  }

  @Test func グループの出題元と一巡の開始日時も保存して読み直せる() {
    let store = makeStore()
    store.setQuizSource(.group("g1"))
    store.setQuizCycleStart(.group("g1"), Date(timeIntervalSince1970: 1_790_000_000))
    store.setQuizCycleStart(.bookmarks, Date(timeIntervalSince1970: 1_790_000_100))
    let reloaded = makeStore()
    #expect(reloaded.quizSource == .group("g1"))
    #expect(
      reloaded.quizCycleStarts == [
        .group("g1"): Date(timeIntervalSince1970: 1_790_000_000),
        .bookmarks: Date(timeIntervalSince1970: 1_790_000_100),
      ])
  }

  /// ブックマークは 3.5.0 より前と同じ "bookmarks" で保存する(保存済みの出題元・一巡の進み具合を引き継ぐ)。
  @Test(arguments: [
    ("learning", QuizSource.learning), ("learned", .learned), ("bookmarks", .bookmarks), ("all", .all),
    ("group:g1", .group("g1")),
  ])
  func 出題元の保存名を読み書きできる(key: String, source: QuizSource) {
    #expect(QuizSource(storageKey: key) == source)
    #expect(source.storageKey == key)
  }

  @Test(arguments: ["", "group:", "unknown"])
  func 知らない保存名の出題元は読まない(key: String) {
    #expect(QuizSource(storageKey: key) == nil)
  }

  @Test func appearanceの既定はライトでsetAppearanceで切り替わり永続化される() {
    let store = makeStore()
    #expect(store.appearance == .light)
    store.setAppearance(.dark)
    #expect(store.appearance == .dark)
    #expect(makeStore().appearance == .dark)
  }

  @Test func 新規インストールでは外観の既定をシステムと同じにする() {
    let store = makeStore()
    store.adoptSystemAppearanceForNewInstall()
    #expect(store.appearance == .system)
    #expect(makeStore().appearance == .system)
  }

  @Test func 外観を保存済みなら新規インストールの既定で上書きしない() {
    let store = makeStore()
    store.setAppearance(.dark)
    store.adoptSystemAppearanceForNewInstall()
    #expect(store.appearance == .dark)
  }

  @Test func テーマカラーの既定はブルーでsetThemeColorで切り替わり永続化される() {
    let store = makeStore()
    #expect(store.themeColor == .blue)
    store.setThemeColor(.teal)
    #expect(store.themeColor == .teal)
    #expect(makeStore().themeColor == .teal)
  }

  @Test func Flutter版が保存した値を同じキーと型で読める() {
    // SharedPreferencesAsync は UserDefaults に素のキー名と素の型で書く。
    defaults.set("jaToEn", forKey: "quizDirection")
    defaults.set(false, forKey: "showIpa")
    defaults.set(1.8, forKey: "uiScale")
    defaults.set("oldest", forKey: "wordSortOrder")
    defaults.set("unknownValue", forKey: "appearance")
    let store = makeStore()
    #expect(store.quizDirection == .jaToEn)
    #expect(!store.showIpa)
    #expect(store.uiScale == 1.8)
    #expect(store.wordSortOrder == .oldest)
    // 知らない名前は既定値。
    #expect(store.appearance == .light)
  }
}

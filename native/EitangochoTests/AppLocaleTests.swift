import EitangochoData
import Foundation
import Testing

@testable import Eitangocho

/// Flutter 版の test/utils/app_locale_test.dart を移したもの。
struct AppLocaleTests {
  @Test func 日本語の端末は日本語() {
    #expect(AppLocale.resolve(["ja-JP"]) == .ja)
  }

  @Test func 文字体系が_Hant_の中国語は繁体字() {
    #expect(AppLocale.resolve(["zh-Hant-TW"]) == .zhHant)
  }

  @Test func 文字体系の無い_zhTW_zhHK_も繁体字() {
    #expect(AppLocale.resolve(["zh-TW"]) == .zhHant)
    #expect(AppLocale.resolve(["zh-HK"]) == .zhHant)
  }

  @Test func スペイン語とフランス語は地域によらず1つにまとめる() {
    #expect(AppLocale.resolve(["es-MX"]) == .es)
    #expect(AppLocale.resolve(["es-ES"]) == .es)
    #expect(AppLocale.resolve(["fr-CA"]) == .fr)
    #expect(AppLocale.resolve(["fr-FR"]) == .fr)
    #expect(AppLocale.resolve(["ko-KR"]) == .ko)
    #expect(AppLocale.resolve(["ko"]) == .ko)
  }

  @Test func 簡体字は対応言語として扱わず次の候補へ進む() {
    #expect(AppLocale.resolve(["zh-Hans-CN"]) == .en)
    #expect(AppLocale.resolve(["zh-Hans-CN", "ja"]) == .ja)
  }

  @Test func 対応外の言語は英語で優先言語の後ろに対応言語があればそれを採る() {
    #expect(AppLocale.resolve(["de-DE"]) == .en)
    #expect(AppLocale.resolve(["de", "ja"]) == .ja)
    #expect(AppLocale.resolve([]) == .en)
  }

  /// 画面の文言は OS が .lproj を選ぶので、その選び方が resolve と一致することを確かめる。
  @Test(arguments: [
    ["ja-JP"], ["en-US"], ["zh-Hant-TW"], ["zh-TW"], ["zh-HK"], ["zh-MO"], ["es-MX"], ["fr-CA"], ["ko-KR"],
    ["zh-Hans-CN"], ["zh-Hans-CN", "ja-JP"], ["de-DE"], ["de-DE", "ja-JP"], ["de-DE", "fr-FR"],
  ])
  func OSの言語解決と一致する(preferred: [String]) {
    let available = AppLocale.Language.allCases.map(\.rawValue)
    let resolved = Bundle.preferredLocalizations(from: available, forPreferences: preferred).first
    #expect(resolved == AppLocale.resolve(preferred).rawValue)
  }

  @Test func 訳の言語の既定は優先言語のうち英語以外で最初に対応している言語にする() {
    #expect(AppLocale.defaultTranslationLanguage(for: ["ja-JP"]) == .ja)
    #expect(AppLocale.defaultTranslationLanguage(for: ["zh-Hant-TW", "en-TW"]) == .zhHant)
    #expect(AppLocale.defaultTranslationLanguage(for: ["ko-KR"]) == .ko)
    #expect(AppLocale.defaultTranslationLanguage(for: ["es-MX"]) == .es)
    #expect(AppLocale.defaultTranslationLanguage(for: ["fr-CA"]) == .fr)
    // 画面が英語でも、一覧にある言語の訳にする。複数あれば上にあるもの。
    #expect(AppLocale.defaultTranslationLanguage(for: ["en-US", "ja-JP"]) == .ja)
    #expect(AppLocale.defaultTranslationLanguage(for: ["en-US", "zh-Hant-TW", "ja-JP"]) == .zhHant)
    #expect(AppLocale.defaultTranslationLanguage(for: ["en-US", "ja-JP", "zh-Hant-TW"]) == .ja)
    #expect(AppLocale.defaultTranslationLanguage(for: ["en-US", "de-DE", "ko-KR"]) == .ko)
  }

  @Test func 英語以外の対応言語が優先言語に無ければ訳の言語の既定は英語の語義() {
    #expect(AppLocale.defaultTranslationLanguage(for: ["en-US"]) == .enDefinition)
    #expect(AppLocale.defaultTranslationLanguage(for: ["de-DE", "en-DE"]) == .enDefinition)
    // 簡体字は対応言語として扱わない(resolve と同じ)。
    #expect(AppLocale.defaultTranslationLanguage(for: ["en-US", "zh-Hans-CN"]) == .enDefinition)
    #expect(AppLocale.defaultTranslationLanguage(for: []) == .enDefinition)
  }

  @Test func 英語の語義は英語の画面の端末と選んでいる利用者にだけ選択肢に出す() {
    #expect(AppLocale.translationLanguageChoices(["de-DE"], current: .ja) == TranslationLanguage.allCases)
    #expect(AppLocale.translationLanguageChoices(["en-US"], current: .ja) == TranslationLanguage.allCases)
    #expect(!AppLocale.translationLanguageChoices(["ja"], current: .ja).contains(.enDefinition))
    #expect(AppLocale.translationLanguageChoices(["ja"], current: .enDefinition).contains(.enDefinition))
  }
}

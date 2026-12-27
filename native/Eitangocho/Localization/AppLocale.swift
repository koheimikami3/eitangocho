import EitangochoData
import Foundation

/// 画面の表示言語の解決を 1 箇所に集約する(Flutter 版の AppLocale と同じ規則)。
///
/// 対応は日本語・英語・繁体字中国語・スペイン語・フランス語・韓国語。端末の優先言語を
/// 上から見て、最初に対応しているものを採る。どれも無ければ英語にする
/// (対応外の言語の端末向け)。スペイン語・フランス語は地域を区別しない。
///
/// 画面の文言そのものは OS の言語解決(Bundle の .lproj の選択)で選ばれる。
/// その結果がここの `resolve` と一致することはテストで確かめている
/// (簡体字は対応言語にせず次の候補へ進む、など)。
enum AppLocale {
  /// 表示言語。rawValue は .lproj の名前。
  enum Language: String, CaseIterable {
    case ja
    case en
    case zhHant = "zh-Hant"
    case es
    case fr
    case ko
  }

  /// `preferred`(端末の優先言語の BCP 47 の並び)から表示言語を決める。
  ///
  /// **簡体字は対応言語として扱わず、次の候補へ進む**。繁体字の画面を
  /// 簡体字の利用者に出すより、英語の方が読みやすいため。
  static func resolve(_ preferred: [String]) -> Language { supported(preferred).first ?? .en }

  /// 端末の優先言語のうち、対応しているものを上から順に返す。
  private static func supported(_ preferred: [String]) -> [Language] {
    preferred.compactMap { identifier -> Language? in
      let language = Locale.Language(identifier: identifier)
      switch language.languageCode?.identifier {
      case "ja": return .ja
      case "en": return .en
      case "zh" where isTraditional(language): return .zhHant
      case "es": return .es
      case "fr": return .fr
      case "ko": return .ko
      default: return nil
      }
    }
  }

  /// 文字体系の無い `zh-TW` / `zh-HK` も繁体字とみなす。`Locale.Language.script` は
  /// 書かれていない文字体系を地域から補う(zh-TW → Hant、zh / zh-CN → Hans)ので、
  /// Flutter 版の「文字体系が Hant か、文字体系が無く地域が TW / HK / MO」と同じ結果になる。
  private static func isTraditional(_ language: Locale.Language) -> Bool {
    language.script?.identifier == "Hant"
  }

  /// `preferred` の端末での訳の言語の既定。
  ///
  /// 端末の優先言語を上から見て、英語以外で最初に対応している言語の訳にする。
  /// 画面が英語でも、一覧にある言語なら読めるとみなす(端末を英語にしている
  /// 日本語話者や台湾の利用者など)。1 つも無ければ英語の語義にする。英語を英語に
  /// 訳すことはできず、一覧に無い言語の訳を出すより英英の方が読めるため。
  static func defaultTranslationLanguage(for preferred: [String]) -> TranslationLanguage {
    for language in supported(preferred) {
      switch language {
      case .ja: return .ja
      case .zhHant: return .zhHant
      case .es: return .es
      case .fr: return .fr
      case .ko: return .ko
      case .en: continue
      }
    }
    return .enDefinition
  }

  /// 設定に出す訳の言語の選択肢。
  ///
  /// 英語の語義は、英語の画面になる端末(英語・対応外の言語)と、すでに選んでいる
  /// 利用者にだけ出す。英語を母語とする人に合う選択肢が、ほかに無いため。英語以外の
  /// 画面の端末には、その言語の訳があるので出さない。
  static func translationLanguageChoices(
    _ preferred: [String], current: TranslationLanguage
  ) -> [TranslationLanguage] {
    TranslationLanguage.allCases.filter {
      !$0.usesDefinition || current == $0 || resolve(preferred) == .en
    }
  }

  /// この端末での訳の言語の選択肢(設定画面に出す)。
  static func deviceTranslationLanguageChoices(current: TranslationLanguage) -> [TranslationLanguage] {
    translationLanguageChoices(Locale.preferredLanguages, current: current)
  }

  /// 今の表示言語(Bundle が選んだ .lproj)。書体の和文・繁体字・韓国語の順を決めるのに使う。
  static var current: Language {
    Bundle.main.preferredLocalizations.first.flatMap(Language.init(rawValue:)) ?? .en
  }
}

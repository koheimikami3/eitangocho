import EitangochoData
import SwiftUI

extension EnvironmentValues {
  /// 漢字をどの言語の字形で出すか(AppFonts.cjkFallback の順を決める)。
  /// 既定は表示言語。訳には `translationGlyphs` で、その訳の言語を付ける。
  @Entry var glyphLanguage: AppLocale.Language = AppLocale.current
}

extension AppFonts {
  /// 画面全体の漢字の字形。漢字を使う表示言語ならその言語にし、それ以外(英・西・仏)は
  /// 訳の言語に合わせる。画面の文言に漢字が無く、漢字が出るのは訳やメモなど利用者の文字だけのため。
  static func screenGlyphLanguage(
    _ screen: AppLocale.Language, translation: TranslationLanguage
  ) -> AppLocale.Language {
    isCjk(screen) ? screen : glyphLanguage(for: translation) ?? screen
  }

  /// 訳の言語の字形。漢字を使わない言語は nil。
  static func glyphLanguage(for translation: TranslationLanguage) -> AppLocale.Language? {
    switch translation {
    case .ja: .ja
    case .zhHant: .zhHant
    case .ko: .ko
    case .es, .fr, .enDefinition: nil
    }
  }
}

extension View {
  /// 訳の文字を、その訳の言語の字形で出す。設定の訳の言語を変えても登録済みの訳は
  /// 変わらないので、設定ではなく単語が持つ言語で決める。
  func translationGlyphs(_ language: TranslationLanguage) -> some View {
    transformEnvironment(\.glyphLanguage) { value in
      if let glyphs = AppFonts.glyphLanguage(for: language) { value = glyphs }
    }
  }

  /// `translationGlyphs` に、単語が持つ保存値(storageCode)を渡す。
  func translationGlyphs(code: String) -> some View {
    translationGlyphs(TranslationLanguage.fromStorageCode(code))
  }
}

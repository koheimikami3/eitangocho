import EitangochoData
import EitangochoWordInfo
import Foundation

/// 登録・編集フォーム(iOS)で保存できなかった理由を、直す欄に結び付けたもの。
///
/// 今の入力から毎回求め直すので、欄を直せばその場で消える。
nonisolated struct WordFormError: Equatable {
  enum Field: Hashable {
    case word, meaning
  }

  enum Reason: Equatable {
    case empty
    case duplicate(String)
  }

  let field: Field
  let reason: Reason

  /// フォームの欄に出すものが無ければ nil。必須の欄が 2 つとも空なら、上の英単語を先に直してもらう。
  static func resolve(_ error: WordRegistrationModel.RegistrationError?, word: String, meaning: String) -> WordFormError? {
    let headword = normalizeHeadword(word)
    switch error {
    case .requiredFields:
      if headword.isEmpty { return WordFormError(field: .word, reason: .empty) }
      if meaning.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        return WordFormError(field: .meaning, reason: .empty)
      }
      return nil
    case .duplicate(let existing):
      guard headword.lowercased() == existing.lowercased() else { return nil }
      return WordFormError(field: .word, reason: .duplicate(existing))
    case .emptyWord, .fetchFailed, nil:
      return nil
    }
  }

  @MainActor func message(_ language: TranslationLanguage) -> String {
    switch (reason, field) {
    case (.duplicate(let word), _): String(localized: .errorDuplicate(word))
    case (.empty, .word): String(localized: .errorEmptyWord)
    case (.empty, .meaning): String(localized: .errorEmptyMeaning(String(localized: language.shortLabel)))
    }
  }
}

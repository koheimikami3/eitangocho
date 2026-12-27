import Testing

@testable import Eitangocho

struct WordFormErrorTests {
  @Test func 必須の欄が空ならその欄に出し埋めたら消える() {
    let resolve = { WordFormError.resolve(.requiredFields, word: $0, meaning: $1) }
    #expect(resolve("", "") == WordFormError(field: .word, reason: .empty))
    #expect(resolve("apple", " ") == WordFormError(field: .meaning, reason: .empty))
    #expect(resolve("apple", "りんご") == nil)
  }

  @Test func 重複は英単語の欄に出し書き換えたら消える() {
    let resolve = { WordFormError.resolve(.duplicate("Apple"), word: $0, meaning: "りんご") }
    #expect(resolve("apple") == WordFormError(field: .word, reason: .duplicate("Apple")))
    #expect(resolve("apples") == nil)
  }

  @Test func フォームの欄に関わらないエラーは出さない() {
    #expect(WordFormError.resolve(.fetchFailed, word: "", meaning: "") == nil)
    #expect(WordFormError.resolve(nil, word: "", meaning: "") == nil)
  }
}

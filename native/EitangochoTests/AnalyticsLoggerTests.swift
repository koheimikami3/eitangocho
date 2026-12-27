import EitangochoData
import Foundation
import Testing

@testable import Eitangocho

/// Flutter 版の test/features/analytics/data/analytics_logger_test.dart を移したもの。
@MainActor
struct AnalyticsLoggerTests {
  private let client = FakeAnalyticsClient()
  private var logger: AnalyticsLogger { AnalyticsLogger(client) }

  private static func word(isLearned: Bool = false, lastReviewedAt: Date? = nil) -> Word {
    let date = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026))!
    return Word(
      id: 1, word: "apple", meaning: "りんご", isLearned: isLearned, lastReviewedAt: lastReviewedAt, createdAt: date,
      updatedAt: date)
  }

  // MARK: - pronunciation_opened

  @Test func 発音は画面と聞かせ方を送り速さは音声のときだけ送る() {
    logger.logPronunciationOpened(.allWords, method: .audioFemale, speed: .normal)
    logger.logPronunciationOpened(.allWords, method: .googleNotInDictionary, speed: .normal)
    #expect(
      client.eventsNamed("pronunciation_opened") == [
        ["screen": "all_words", "method": "audio_female", "speed": "normal"],
        ["screen": "all_words", "method": "google_not_in_dictionary"],
      ])
  }

  // MARK: - autofill_result

  @Test func 取得できたときだけnoticeを送り警告が無ければnone() {
    logger.logAutofillResult(.success, isPhrase: false)
    logger.logAutofillResult(.success, isPhrase: true, notice: .meaningNotFound)
    logger.logAutofillResult(.notFound, isPhrase: false)

    #expect(
      client.eventsNamed("autofill_result") == [
        ["result": "success", "notice": "none", "is_phrase": "false"],
        ["result": "success", "notice": "meaning_not_found", "is_phrase": "true"],
        ["result": "not_found", "is_phrase": "false"],
      ])
  }

  // MARK: - autofill_dictionary_miss

  @Test func 辞書に無かった語は単語と空の欄を送る() {
    logger.logAutofillDictionaryMiss(word: "serendipity", language: .zhHant, isPhrase: false, missing: [.ipa, .exampleTranslation])
    logger.logAutofillDictionaryMiss(word: String(repeating: "a", count: 120), language: .ja, isPhrase: true, missing: [])

    #expect(
      client.eventsNamed("autofill_dictionary_miss") == [
        ["word": "serendipity", "translation_language": "zh-Hant", "is_phrase": "false", "missing": "ipa,example_translation"],
        ["word": String(repeating: "a", count: 100), "translation_language": "ja", "is_phrase": "true", "missing": "none"],
      ])
  }

  // MARK: - word_registered

  @Test func 自動入力なら書き換えの有無を送る() {
    logger.logWordRegistered(autoFilled: true, editedMeaning: true)
    #expect(
      client.eventsNamed("word_registered") == [
        ["method": "autofill", "edited_meaning": "true", "edited_example": "false", "edited_ipa": "false"]
      ])
  }

  @Test func 手動入力では比べる元が無いので書き換えの有無を送らない() {
    logger.logWordRegistered(autoFilled: false)
    #expect(client.eventsNamed("word_registered") == [["method": "manual"]])
  }

  // MARK: - word_set_added

  @Test func 単語セットはレベルと足した語数と外した語数を送る() {
    logger.logWordSetAdded(level: .b1, count: 18, skipped: 2)
    #expect(client.eventsNamed("word_set_added") == [["level": "b1", "count": 18, "skipped": 2]])
  }

  @Test func 単語セットのレベルを開いたことを送る() {
    logger.logWordSetLevelOpened(.c1)
    #expect(client.eventsNamed("word_set_level_opened") == [["level": "c1"]])
  }

  // MARK: - empty_state_choice

  @Test func 空の画面で選んだ始め方と画面を送る() {
    logger.logEmptyStateChoice(.wordSet, screen: .quiz)
    logger.logEmptyStateChoice(.register, screen: .learning)
    #expect(
      client.eventsNamed("empty_state_choice") == [
        ["choice": "word_set", "screen": "quiz"], ["choice": "register", "screen": "learning"],
      ])
  }

  // MARK: - word_learned_toggled

  private let now = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 10, day: 15, hour: 12))!

  @Test func クイズで答えてから24時間以内ならsoon_after_quiz() {
    logger.logWordLearnedToggled(
      Self.word(lastReviewedAt: now.addingTimeInterval(-23 * 3600)), isLearned: true, now: now)
    #expect(client.eventsNamed("word_learned_toggled") == [["to": "learned", "soon_after_quiz": "true"]])
  }

  @Test func 二十四時間を過ぎているか一度も答えていなければfalse() {
    logger.logWordLearnedToggled(
      Self.word(lastReviewedAt: now.addingTimeInterval(-24 * 3600)), isLearned: true, now: now)
    logger.logWordLearnedToggled(Self.word(), isLearned: false, now: now)
    #expect(
      client.eventsNamed("word_learned_toggled") == [
        ["to": "learned", "soon_after_quiz": "false"],
        ["to": "learning", "soon_after_quiz": "false"],
      ])
  }

  @Test func 元に戻すで学習中に戻したときだけtriggerを付ける() {
    logger.logWordLearnedToggled(Self.word(), isLearned: false, isUndo: true, now: now)
    #expect(
      client.eventsNamed("word_learned_toggled") == [
        ["to": "learning", "soon_after_quiz": "false", "trigger": "undo"]
      ])
  }

  @Test func ブックマークの付け外しと絞り込みは画面と向きを送る() {
    logger.logWordBookmarkToggled(isBookmarked: true, screen: .wordEdit)
    logger.logWordBookmarkToggled(isBookmarked: false, screen: .allWords)
    logger.logBookmarksFilterToggled(true)
    #expect(
      client.eventsNamed("word_bookmark_toggled") == [
        ["to": "bookmarked", "screen": "word_edit"],
        ["to": "none", "screen": "all_words"],
      ])
    #expect(client.eventsNamed("bookmarks_filter_toggled") == [["to": "on"]])
  }

  // MARK: - グループ

  @Test func グループの操作は名前を送らず画面と向きだけを送る() {
    logger.logGroupCreateLockedTapped(screen: .groups)
    logger.logGroupCreated(screen: .wordEdit)
    logger.logWordGroupChanged(.added, screen: .registration)
    logger.logGroupFilterToggled(true)
    #expect(client.eventsNamed("group_create_locked_tapped") == [["screen": "groups"]])
    #expect(client.eventsNamed("group_created") == [["screen": "word_edit"]])
    #expect(client.eventsNamed("word_group_changed") == [["to": "added", "screen": "registration"]])
    #expect(client.eventsNamed("group_filter_toggled") == [["to": "on"]])
  }

  // MARK: - quiz_option_locked_tapped

  @Test func クイズの入口の鍵付きの項目をsnake_caseで送る() {
    logger.logQuizOptionLockedTapped(.sourceGroup)
    logger.logQuizOptionLockedTapped(.countAll)
    #expect(
      client.eventsNamed("quiz_option_locked_tapped") == [["option": "source_group"], ["option": "count_all"]])
  }

  // MARK: - 学習のリマインダー

  @Test func リマインダーの許可の答えと通知を押したことを送る() {
    logger.logReminderPromptAnswered(granted: true)
    logger.logReminderPromptAnswered(granted: false)
    logger.logReminderOpened(day: 2)

    #expect(client.eventsNamed("reminder_prompt_answered") == [["choice": "allow"], ["choice": "deny"]])
    #expect(client.eventsNamed("reminder_opened") == [["day": 2]])
  }
}

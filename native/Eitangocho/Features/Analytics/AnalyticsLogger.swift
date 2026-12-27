import EitangochoData
import EitangochoSync
import EitangochoWordInfo
import Foundation

/// 独自イベントの送信口(Flutter 版の AnalyticsLogger)。イベント名とパラメータの組み立てをここに集約し、
/// 呼び出し側は 1 行で済むようにする。
///
/// 各イベントは「値によってどの判断が変わるか」で絞り込んだもの(docs/design.md「計測」)。
/// **ユーザーが入力した中身(単語・訳・検索語・例文)は送らない**。送るのは区分と件数だけ。
/// 例外は autofill_dictionary_miss の単語だけ(事前生成辞書に足す語を集めるため。docs/design.md「計測」)。
/// 名前と値は Flutter 版と同じ(変えると過去のデータとつながらない)。
struct AnalyticsLogger {
  /// soon_after_quiz の判定に使う、クイズで答えてからの時間。
  static let soonAfterQuiz: TimeInterval = 24 * 60 * 60

  private let client: any AnalyticsClient

  init(_ client: any AnalyticsClient) {
    self.client = client
  }

  private func log(_ name: String, _ parameters: [String: AnyHashable] = [:]) {
    client.logEvent(name, parameters: parameters)
  }

  func logScreenView(_ screen: String) {
    client.logScreenView(screen)
  }

  /// ユーザープロパティ。送り分けは AnalyticsReporter が決める。
  func setUserProperty(_ name: String, value: String?) {
    client.setUserProperty(name, value: value)
  }

  /// 自動入力の結果。`notice` は取得できたとき(success)だけ意味を持つ。
  func logAutofillResult(_ result: AutofillResult, isPhrase: Bool, notice: WordRegistrationModel.Notice? = nil) {
    var parameters: [String: AnyHashable] = [
      "result": snakeCase(result.rawValue),
      "is_phrase": boolValue(isPhrase),
    ]
    if result == .success {
      parameters["notice"] = notice.map { snakeCase(String(describing: $0)) } ?? "none"
    }
    log("autofill_result", parameters)
  }

  /// 自動入力で事前生成辞書に無かった語(`WordInfo.prebuiltDictionaryMiss`)。次の版で辞書に足す語を選ぶのに使う。
  /// `missing` は自動入力の後も空だった欄で、取得経路で埋まらない語ほど先に足す。
  func logAutofillDictionaryMiss(
    word: String, language: TranslationLanguage, isPhrase: Bool, missing: [AutofillMissingField]
  ) {
    log(
      "autofill_dictionary_miss",
      [
        // GA4 のパラメータの値は 100 文字まで
        "word": String(word.prefix(100)),
        "translation_language": language.storageCode,
        "is_phrase": boolValue(isPhrase),
        "missing": missing.isEmpty ? "none" : missing.map(\.rawValue).joined(separator: ","),
      ])
  }

  /// 単語の登録。自動入力の値を書き換えたかは自動入力のときだけ送る(手動入力では比べる元が無い)。
  /// `destination` は iOS だけ。「続けて登録」が使われるかを見て、ボタンを残すか・位置を変えるかを決める。
  func logWordRegistered(
    autoFilled: Bool, editedMeaning: Bool = false, editedExample: Bool = false, editedIpa: Bool = false,
    destination: RegistrationDestination? = nil
  ) {
    var parameters: [String: AnyHashable] = ["method": autoFilled ? "autofill" : "manual"]
    if autoFilled {
      parameters["edited_meaning"] = boolValue(editedMeaning)
      parameters["edited_example"] = boolValue(editedExample)
      parameters["edited_ipa"] = boolValue(editedIpa)
    }
    if let destination { parameters["to"] = destination.rawValue }
    log("word_registered", parameters)
  }

  /// 0 語の画面のタイル(「自分で登録」「単語セットから」)を押した(iOS)。`screen` は学習中かクイズか。
  /// 新規の人がどちらで始めるか、クイズの 0 語の画面の入口が使われているかを見て、2 択の見せ方と入口の置き場所を決める。
  func logEmptyStateChoice(_ choice: EmptyStateChoice, screen: MainView) {
    log("empty_state_choice", ["choice": snakeCase(choice.rawValue), "screen": screenName(screen)])
  }

  /// 単語セットのレベルを開いた(次に入る語の一覧を出した。iOS)。word_set_added と比べ、語の一覧で足さずに
  /// 戻る人が多ければ、一覧を挟まずにすぐ足す形へ戻すかを決める。
  func logWordSetLevelOpened(_ level: WordSetLevel) {
    log("word_set_level_opened", ["level": level.rawValue])
  }

  /// 単語セットから足した(iOS)。word_registered とは分けて送る(1 語ずつの登録の指標に混ぜないため)。
  /// どのレベルが選ばれるかを見てセットの範囲を決める。`skipped` は印を外した(知っている)語数で、
  /// ほとんど外されないなら語の一覧を挟む意味が薄い(すぐ足す形へ戻すかの判断に使う)。
  func logWordSetAdded(level: WordSetLevel, count: Int, skipped: Int) {
    log("word_set_added", ["level": level.rawValue, "count": count, "skipped": skipped])
  }

  /// 「覚えた」の付け外し(ユーザーの操作だけ。クイズの「忘れていた」による自動の戻しは送らない)。
  ///
  /// soon_after_quiz は、クイズで答えてから `soonAfterQuiz` 以内の操作か。「忘れていた」で学習中に
  /// 戻された単語をすぐ付け直しているかを見て、自動で戻す仕様の要否を判断するためのもの。
  ///
  /// `isUndo` は学習中のカードの「元に戻す」から戻したか(trigger=undo を付ける)。一覧で学習中に戻した操作と分け、
  /// 押し間違いが多ければ「覚えた」のボタンの位置や大きさを見直す。
  func logWordLearnedToggled(_ word: Word, isLearned: Bool, isUndo: Bool = false, now: Date = .now) {
    let soon = word.lastReviewedAt.map { now.timeIntervalSince($0) < Self.soonAfterQuiz } ?? false
    var parameters: [String: AnyHashable] = [
      "to": isLearned ? "learned" : "learning", "soon_after_quiz": boolValue(soon),
    ]
    if isUndo { parameters["trigger"] = "undo" }
    log("word_learned_toggled", parameters)
  }

  /// 学習中のカードを裏返した(起動ごとに最初の 1 回だけ。WordStore.cardFlipped)。裏返せることに気づかれているかを
  /// 人数で見て、少なければカードに案内を足す。
  func logCardFlipped() {
    log("card_flipped")
  }

  /// ブックマークの付け外し。`screen` は押した画面(全単語の一覧・編集・登録・右クリックのメニュー)。
  /// ブックマークが使われるか、どの画面から付けられるかを見て、グループ(Pro)へ広げるかの判断に使う。
  func logWordBookmarkToggled(isBookmarked: Bool, screen: BookmarkScreen) {
    log("word_bookmark_toggled", ["to": isBookmarked ? "bookmarked" : "none", "screen": snakeCase(screen.rawValue)])
  }

  /// 全単語のブックマークの絞り込みの切り替え。絞り込みが使われるか(🔖 を付けるだけで終わっていないか)を見る。
  func logBookmarksFilterToggled(_ isOn: Bool) {
    log("bookmarks_filter_toggled", ["to": isOn ? "on" : "off"])
  }

  /// 未購入の人がグループを作ろうとして Pro の案内が出た。テーマカラー・クイズの鍵と同じく pro_purchase の
  /// source=group と並べて、グループが購入の動機になっているか、どこで作ろうとするかを見る。
  func logGroupCreateLockedTapped(screen: GroupScreen) {
    log("group_create_locked_tapped", ["screen": snakeCase(screen.rawValue)])
  }

  /// グループを作った。名前は送らない。どの入口から作られるかを見て、編集・登録の欄の「＋ 新しいグループ」を残すかを決める。
  func logGroupCreated(screen: GroupScreen) {
    log("group_created", ["screen": snakeCase(screen.rawValue)])
  }

  /// 単語を利用者のグループに入れた・外した(1 回の保存につき向きごとに 1 回。ブックマークは word_bookmark_toggled)。
  /// 編集の画面で 1 語ずつ入れる人が多ければ、まとめて入れる操作を足す。
  func logWordGroupChanged(_ change: WordGroupChange, screen: GroupScreen) {
    log("word_group_changed", ["to": change.rawValue, "screen": snakeCase(screen.rawValue)])
  }

  /// 全単語を利用者のグループで絞った(別のグループへの切り替えも on)・外した。
  /// 分けるだけでなく見返すのに使われているかを見る(クイズでの利用は quiz_started の source=group)。
  func logGroupFilterToggled(_ isOn: Bool) {
    log("group_filter_toggled", ["to": isOn ? "on" : "off"])
  }

  func logWordDeleted(_ word: Word) {
    log("word_deleted", ["was_learned": boolValue(word.isLearned)])
  }

  /// 発音を聞いた。`method` で、男性の声・Google 翻訳の選択肢を残すか、辞書の語や配信を見直すかを決める。
  /// `speed` は音声を鳴らしたときだけ送り(Google 翻訳では選べない)、既定の速さが合っているか・3 段階とも要るかを見る。
  func logPronunciationOpened(_ view: MainView, method: PronunciationMethod, speed: PronunciationSpeed) {
    var parameters: [String: AnyHashable] = ["screen": screenName(view), "method": snakeCase(method.rawValue)]
    if method.playsAudio { parameters["speed"] = speed.rawValue }
    log("pronunciation_opened", parameters)
  }

  func logSearchUsed(_ view: MainView) {
    log("search_used", ["screen": screenName(view)])
  }

  /// クイズを始めた。`source` は出題元(nil は「忘れた単語だけもう一度」で forgotten)、`count` は問題数
  /// (やり直しの回は送らない)。出題元・問題数の選択肢を残すか、Pro で解放する項目が使われているかの判断用(2.18.0)。
  func logQuizStarted(
    trigger: QuizTrigger, questions: [Word], source: QuizSource?, count: QuizQuestionCount?, now: Date = .now
  ) {
    var parameters: [String: AnyHashable] = [
      "trigger": quizTriggerValue(trigger),
      "review_gap_bucket": reviewGapBucket(questions.map(\.lastReviewedAt), now: now),
      "source": source?.analyticsValue ?? "forgotten",
    ]
    if let count { parameters["question_count"] = quizQuestionCountValue(count) }
    log("quiz_started", parameters)
  }

  func logQuizEmptyShown() {
    log("quiz_empty_shown")
  }

  func logQuizCompleted(okCount: Int, forgotCount: Int) {
    log("quiz_completed", ["ok_count": okCount, "forgot_count": forgotCount])
  }

  /// 同期の失敗。OS が返す説明(SyncFailure.detail)はパスが混ざりうるので送らない。
  func logSyncFailed(_ reason: CloudFailureReason) {
    log("sync_failed", ["reason": syncFailureValue(reason)])
  }

  func logDataExported() {
    log("data_exported")
  }

  func logDataImported(succeeded: Bool) {
    log("data_imported", ["result": succeeded ? "success" : "failed"])
  }

  /// 作者の他のアプリ(iOS の設定画面だけ。Phase 6 で呼ぶ)。`app` は Flutter 版の AuthorApp の名前。
  func logAuthorAppTapped(_ app: String) {
    log("author_app_tapped", ["app": app])
  }

  func logStoreListingOpened() {
    log("store_listing_opened")
  }

  /// Pro の購入(iOS だけ)。`source` は購入を始めた場所で、テーマカラーの案内から買われているかを見る
  /// (2.14.0 のねらいの、色で Pro を増やせたかの判断用)。
  func logProPurchase(_ stage: ProPurchaseStage, source: ProPurchaseSource) {
    log("pro_purchase", ["stage": stage.rawValue, "source": snakeCase(source.rawValue)])
  }

  /// Pro の案内を開いた(自動で出した分も含む)。`source` は pro_purchase と同じ値で、開いた人のうち
  /// 購入に進む人の割合を入口ごとに見る(購入が減ったときに、開かれていないのか、開いても買われないのかを分ける)。
  func logProOfferShown(source: ProPurchaseSource) {
    log("pro_offer_shown", ["source": snakeCase(source.rawValue)])
  }

  /// 未購入の人が鍵付きのテーマカラーを押した(iOS だけ)。pro_purchase の source と並べて、
  /// 押す人が少ない(色が購入の動機になっていない)のか、押しても買われない(案内や価格の問題)のかを分ける。
  func logThemeColorLockedTapped() {
    log("theme_color_locked_tapped")
  }

  /// 未購入の人がクイズの入口の鍵付きの項目を押した(2.18.0)。テーマカラーと同じく、
  /// pro_purchase の source=quiz と並べて、どの項目が購入の動機になっているかを見る。
  func logQuizOptionLockedTapped(_ option: QuizLockedOption) {
    log("quiz_option_locked_tapped", ["option": snakeCase(option.rawValue)])
  }

  /// Pro の案内を自動で出した(iOS だけ。ProPrompter)。契機ごとに pro_purchase の source=pro_prompt・launch_prompt と
  /// 並べて、出した人のうち購入まで進む人の割合を見る(案内を続けるか・出し直すかの判断用)。
  /// 出し直したときもイベント名は変えず、日付で分ける。
  func logProPromptShown(_ trigger: ProPromptTrigger) {
    log("pro_prompt_shown", ["trigger": snakeCase(trigger.rawValue)])
  }

  /// クイズ結果の広告の下にある Pro への導線を押した(iOS だけ。Phase 6 で呼ぶ)。導線を残すか外すかの
  /// 判断に使う(pro_purchase と並べて、導線経由で購入まで進む人がいるかを見る)。
  func logProLinkTapped() {
    log("pro_link_tapped")
  }

  /// OS のレビュー依頼を呼んだ。実際に表示されたかは OS が教えてくれないため、
  /// 「依頼を試みた回数」の目安として見る(契機ごとの条件が厳しすぎないかの判断用)。
  func logReviewRequested(_ trigger: ReviewTrigger) {
    log("review_requested", ["trigger": snakeCase(trigger.rawValue)])
  }

  /// 単語を足した直後の案内に続く、OS の通知の許可のダイアログに答えた(iOS だけ。ReminderPrompter)。
  /// 許可しない人が多ければ、案内の文言や出す時機を見直す(reminder_status は設定から変えた人も混ざるため、
  /// 案内の効き目はこちらで見る)。
  func logReminderPromptAnswered(granted: Bool) {
    log("reminder_prompt_answered", ["choice": granted ? "allow" : "deny"])
  }

  /// 学習のリマインダーの通知を押してアプリを開いた(iOS だけ)。`day` は何回目の通知か(1 始まり)。
  /// 2 回目以降がほとんど開かれなければ、予約する回数(ReminderConfig.count)を減らす。
  func logReminderOpened(day: Int) {
    log("reminder_opened", ["day": day])
  }
}

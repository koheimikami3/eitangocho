import Foundation

/// ユーザープロパティと主画面の screen_view を送る(Flutter 版の analyticsReporterProvider)。
///
/// 元の状態の変化は `AnalyticsReporting`(画面の修飾子)が拾って渡す。ユーザープロパティは
/// それ以降に送るイベントに付く。値が変わったときだけ送り、単語の追加のたびに同じ区間を送り直さない。
/// 名前と値は Flutter 版と同じ。
final class AnalyticsReporter {
  private let logger: AnalyticsLogger

  /// 送った値。同じ値を送り直さないために持つ。
  private var sent: [String: String?] = [:]

  init(_ logger: AnalyticsLogger) {
    self.logger = logger
    // Android 版を出せば android。
    #if os(macOS)
      setProperty("app_platform", "macos")
    #else
      setProperty("app_platform", "ios")
    #endif
  }

  /// 設定から作るユーザープロパティ。OS ごとの出し分けは Flutter 版と同じ
  /// (表示倍率は macOS だけ、外観とカードの並びは iOS だけ)。
  static func settingsProperties(_ settings: SettingsStore) -> [String: String] {
    var properties = [
      "translation_language": settings.translationLanguage.storageCode,
      "quiz_direction": quizDirectionValue(settings.quizDirection),
      "show_ipa": boolValue(settings.showIpa),
      "word_sort_order": snakeCase(settings.wordSortOrder.rawValue),
    ]
    #if os(macOS)
      properties["ui_scale"] = String(format: "%.1f", settings.uiScale)
    #else
      properties["appearance"] = settings.appearance.rawValue
      properties["card_layout"] = snakeCase(settings.cardLayout.rawValue)
    #endif
    return properties
  }

  func reportSettings(_ properties: [String: String]) {
    for (name, value) in properties {
      setProperty(name, value)
    }
  }

  /// 登録単語数。初回の読み込みが終わる前は呼ばない(0 語と区別がつかないため)。
  func reportWordCount(_ count: Int) {
    setProperty("word_count_bucket", wordCountBucket(count))
  }

  /// ブックマークの単語数(登録単語数と同じ区間)。ブックマークを使っている人の数と、付けている数の分布を見る。
  /// 初回の読み込みが終わる前は呼ばない(0 語と区別がつかないため)。
  func reportBookmarkCount(_ count: Int) {
    setProperty("bookmark_count_bucket", wordCountBucket(count))
  }

  /// 作ったグループの数(ブックマークは含めない。登録単語数と同じ区間)。グループ(Pro の目玉機能)が使われているかを見る。
  /// 初回の読み込みが終わる前は呼ばない(0 個と区別がつかないため)。
  func reportGroupCount(_ count: Int) {
    setProperty("group_count_bucket", wordCountBucket(count))
  }

  /// 利用者のグループに入っている単語数(登録単語数と同じ区間)。グループを作っただけで単語を入れていない人を見分ける。
  /// 名前を `_count_bucket` に揃えないのは、ユーザープロパティの名前が 24 文字までで、揃えると 25 文字になるため。
  func reportGroupedWordCount(_ count: Int) {
    setProperty("grouped_words_bucket", wordCountBucket(count))
  }

  /// 同期の有効 / 無効。Flutter 版は保存値の復元を待ってから送るが、Swift 版の SyncController は
  /// 生成時に保存値を読み終えているので待たない。
  func reportSyncEnabled(_ enabled: Bool) {
    setProperty("sync_enabled", boolValue(enabled))
  }

  /// Pro を購入済みか(macOS は 2.18.0 から)。購入状態が分かってから呼ぶ(それまでは未購入に見えるため)。
  func reportPro(_ unlocked: Bool) {
    setProperty("is_pro", boolValue(unlocked))
  }

  /// 画面に出ているテーマカラー(ThemeColor の rawValue。macOS は 2.18.0 から)。購入状態が分かってから呼ぶ。
  /// Pro の人がどの色を選んでいるかを `is_pro` と並べて見て、色を外す・足す判断に使う。
  func reportThemeColor(_ color: ThemeColor) {
    setProperty("theme_color", color.rawValue)
  }

  /// トラッキング許可の状態(iOS だけ。TrackingClient.statusName の値)。許可は ATT のダイアログか
  /// 設定アプリでしか変わらず、どちらもアプリがアクティブに戻るのを挟むので、アクティブになるたびに呼ぶ。
  func reportTrackingStatus(_ status: String) {
    setProperty("att_status", status)
  }

  /// 学習のリマインダーの状態(iOS だけ)。OS の許可は設定アプリでも変わるので、アクティブになるたびと、
  /// 設定のトグルを変えたときに呼ぶ。許可される割合が低ければ、許可を求める時機や案内の文言を見直す。
  func reportReminderStatus(enabled: Bool, authorization: NotificationAuthorization) {
    setProperty("reminder_status", Self.reminderStatusValue(enabled: enabled, authorization: authorization))
  }

  /// `on`(届く)/ `off`(許可済みで設定をオフ)/ `denied`(OS で拒否)/ `not_determined`(まだ聞いていない)。
  static func reminderStatusValue(enabled: Bool, authorization: NotificationAuthorization) -> String {
    switch authorization {
    case .notDetermined: "not_determined"
    case .denied: "denied"
    case .authorized: enabled ? "on" : "off"
    }
  }

  func reportScreen(_ view: MainView) {
    logger.logScreenView(screenName(view))
  }

  private func setProperty(_ name: String, _ value: String?) {
    if let previous = sent[name], previous == value { return }
    sent[name] = value
    logger.setUserProperty(name, value: value)
  }
}

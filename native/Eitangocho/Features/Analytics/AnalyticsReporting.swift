import EitangochoSync
import SwiftUI

/// 計測の元になる状態の変化を拾って `AnalyticsReporter` に渡す(起動に成功した後の画面に付ける)。
///
/// Flutter 版は Provider を listen していた。Swift には iOS 18 で使える変化の流れが無いので、
/// RootView が外観を拾うのと同じく `onChange(of:initial:)` で拾う。
struct AnalyticsReporting: ViewModifier {
  let reporter: AnalyticsReporter
  let shell: MainShellModel
  let settings: SettingsStore
  let session: AppModel.Session
  let purchase: PurchaseModel
  let trackingClient: any TrackingClient

  @Environment(\.scenePhase) private var scenePhase

  func body(content: Content) -> some View {
    content
      // 購入状態は RevenueCat から届くまで未購入に見えるので、分かってから送る(Flutter 版と同じ。macOS も 2.18.0 から)。
      .onChange(of: purchase.isProUnlockedKnown ? purchase.proUnlocked : nil, initial: true) { _, unlocked in
        if let unlocked { reporter.reportPro(unlocked) }
      }
      // テーマカラーは画面に出ている色を送る(未購入ならブルー)。購入状態が分かるまでは決まらないので待つ。
      .onChange(
        of: purchase.isProUnlockedKnown
          ? ThemeColor.displayed(selected: settings.themeColor, proUnlocked: purchase.proUnlocked) : nil,
        initial: true
      ) { _, color in
        if let color { reporter.reportThemeColor(color) }
      }
      #if os(iOS)
        // トラッキング許可は起動時とアクティブに戻るたびに読む。状態を読むだけで、ダイアログは出さない
        // (出すのは TrackingAuthorizer)。
        .onChange(of: scenePhase, initial: true) { _, phase in
          if phase == .active { reporter.reportTrackingStatus(trackingClient.statusName()) }
        }
        // 学習のリマインダーも同じく、OS の許可を読むのはアクティブになったとき(許可のダイアログ・設定アプリの後は
        // アクティブに戻る)。設定のトグルは画面の中で変わるので、変わったときにも送る。
        .onChange(of: ReminderStatusTrigger(phase: scenePhase, enabled: settings.reminderEnabled), initial: true) {
          _, trigger in
          guard trigger.phase == .active else { return }
          Task {
            reporter.reportReminderStatus(
              enabled: trigger.enabled, authorization: await session.notificationClient.authorization())
          }
        }
      #endif
      .onChange(of: shell.view, initial: true) { _, view in
        reporter.reportScreen(view)
      }
      .onChange(of: AnalyticsReporter.settingsProperties(settings), initial: true) { _, properties in
        reporter.reportSettings(properties)
      }
      // 初回の読み込みが終わるまでは nil(Flutter 版も一覧の値が届いてから送る)。
      .onChange(of: session.words.isLoaded ? session.words.words.count : nil, initial: true) { _, count in
        if let count { reporter.reportWordCount(count) }
      }
      .onChange(of: session.words.isLoaded ? session.words.words.count(where: \.isBookmarked) : nil, initial: true) {
        _, count in
        if let count { reporter.reportBookmarkCount(count) }
      }
      .onChange(of: session.words.isLoaded ? session.words.groups.count : nil, initial: true) { _, count in
        if let count { reporter.reportGroupCount(count) }
      }
      .onChange(of: session.words.isLoaded ? session.words.groupedWordCount : nil, initial: true) { _, count in
        if let count { reporter.reportGroupedWordCount(count) }
      }
      .onChange(of: session.sync.enabled, initial: true) { _, enabled in
        reporter.reportSyncEnabled(enabled)
      }
  }
}

/// リマインダーの状態を送り直すきっかけ(アクティブになった・設定のトグルが変わった)。
private struct ReminderStatusTrigger: Equatable {
  let phase: ScenePhase
  let enabled: Bool
}

#if os(macOS)
  import EitangochoSync
  import SwiftUI

  /// macOS 版の設定画面。変更は即保存。欄と行の並びは iOS(SettingsViewMobile)と同じにする。
  /// クイズの出題の向きは 2.18.0 でクイズの入口へ移した(iOS と同じ)。
  /// Flutter 版の SettingsView。
  struct SettingsView: View {
    let settings: SettingsStore
    let sync: SyncController
    let exportService: WordExportService
    /// 通知の許可の状態と、学習のリマインダーの予約。
    let notificationClient: any NotificationClient
    let reminderScheduler: ReminderScheduler

    @Environment(\.uiScale) private var px
    @Environment(\.openURL) private var openURL
    @Environment(\.appOverlay) private var overlay
    @Environment(\.analytics) private var analytics
    @Environment(\.purchase) private var purchase

    var body: some View {
      // スクロール領域はビューの全幅に広げ、中身だけを左に寄せる。スクロール領域ごと寄せると、
      // スクロールバーがカードのすぐ横に出る(全単語の表と同じく、ビューの右端に出す)。
      ScrollView {
        VStack(alignment: .leading, spacing: px(22)) {
          // iOS と同じく先頭に置く。課金を扱えない環境(SDK キーが未設定・初期化の失敗)では欄ごと出さない。
          if let purchase, purchase.available {
            ProSection(purchase: purchase)
          }
          learning
          display
          // iCloud 同期と書き出し / 読み込みは、どちらも単語帳そのものの持ち出しを扱うため 1 枚のカードにまとめる。
          SettingsSection(title: String(localized: .sectionData)) {
            SettingsCard {
              SyncRows(sync: sync)
              DataBackupRows(service: exportService)
            }
          }
          SettingsSection(title: String(localized: .sectionInfo)) {
            SettingsCard {
              // 自分から書きたい人の受け皿。OS のレビュー依頼は年 3 回の上限で出ないことがあるため、
              // 常設の導線を別に置く。
              SettingsLinkRow(label: String(localized: .writeReview)) {
                analytics.logStoreListingOpened()
                openURL(ReviewConfig.writeReviewURL)
              }
              SettingsValueRow(label: String(localized: .version), value: AppVersion.display)
              SettingsLinkRow(label: String(localized: .licenses)) {
                overlay?.present { dismiss in LicenseDialog(dismiss: dismiss) }
              }
            }
          }
        }
        .frame(width: px(560), alignment: .leading)
        .padding(px(28))
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }

    private var learning: some View {
      SettingsSection(title: String(localized: .sectionLearning)) {
        SettingsCard {
          SettingsMenuRow(
            label: String(localized: .sectionTranslation),
            options: AppLocale.deviceTranslationLanguageChoices(current: settings.translationLanguage),
            selected: settings.translationLanguage, title: { $0.label }
          ) { settings.setTranslationLanguage($0) }
          SettingsMenuRow(
            label: String(localized: .sectionPronunciation), options: PronunciationVoice.allCases,
            selected: settings.pronunciationVoice, title: { $0.label }
          ) { settings.setPronunciationVoice($0) }
          // 速さは音声を鳴らすときだけ効くので、Google 翻訳を選んでいる間は出さない。
          if settings.pronunciationVoice.audioFolder != nil {
            SettingsMenuRow(
              label: String(localized: .pronunciationSpeed), options: PronunciationSpeed.allCases,
              selected: settings.pronunciationSpeed, title: { $0.label }
            ) { settings.setPronunciationSpeed($0) }
          }
          SettingsToggleRow(label: String(localized: .showIpa), value: settings.showIpa) {
            settings.setShowIpa($0)
          }
          ReminderRow(client: notificationClient, scheduler: reminderScheduler, settings: settings)
        }
      }
    }

    private var display: some View {
      SettingsSection(title: String(localized: .sectionDisplay)) {
        SettingsCard {
          SettingsMenuRow(
            label: String(localized: .appearanceMode), options: AppAppearance.allCases, selected: settings.appearance,
            title: { $0.label }
          ) { settings.setAppearance($0) }
          ThemeColorPicker(settings: settings)
          // 表示サイズは macOS 専用。iOS では OS の文字サイズ設定に委ねるため出さない。
          UiScaleSlider(value: settings.uiScale) { settings.setUiScale($0) }
        }
      }
    }
  }
#endif

#if os(iOS)
  import EitangochoSync
  import SwiftUI

  /// iOS 版の設定画面。変更は即保存(Flutter 版の SettingsViewMobile)。
  ///
  /// 選択肢から選ぶ項目(外観モード・テーマカラー・カードの並び・クイズの出題・訳の言語)は次の階層の画面へ移し、
  /// トップの行の右端に今の値を出す。トグルと操作(同期・書き出し・読み込みなど)は 1 タップのままトップに残す。
  ///
  /// macOS 版との違い:
  /// - 選ぶ項目を次の階層に分ける(macOS は横幅に余裕があるので 1 画面に並べたまま)
  /// - テーマカラー・学習中カードの並びを持つ(macOS は課金が無く、カードの並びは 1 種類のため無い)
  /// - 「表示サイズ」(uiScale)を持たない。iOS は OS の文字サイズの設定に委ねる
  ///
  /// 並びは「(Pro)→ 表示 → 学習 → 通知 → データ → サポート → (作者の他のアプリ)→ 情報」。
  /// 「表示」はアプリ全体(外観モード・テーマカラー)→ 一覧のレイアウト → 表示する項目(IPA)の順にする。
  struct SettingsViewMobile: View {
    let session: AppModel.Session
    let settings: SettingsStore

    @Environment(\.openURL) private var openURL
    @Environment(\.purchase) private var purchase
    @Environment(\.appOverlay) private var overlay
    @Environment(\.analytics) private var analytics
    @Environment(\.palette) private var palette
    @Environment(\.mobileSheetLayout) private var sheetLayout

    var body: some View {
      ScrollView {
        VStack(spacing: 22) {
          // 課金を扱えない環境(SDK キーが未設定・iOS 以外・初期化の失敗)では欄ごと出さない
          // (VStack の spacing なので、欄を置かなければ余白も残らない)。
          if let purchase, purchase.available {
            MobileProSection(purchase: purchase)
          }
          display
          learning
          MobileReminderRows(
            client: session.notificationClient, scheduler: session.reminderScheduler, settings: settings)
          // iCloud 同期と書き出し / 読み込みは、どちらも単語帳そのものの持ち出しを扱うため 1 枚のカードにまとめる。
          MobileSettingsSection(title: String(localized: .sectionData)) {
            MobileSyncRows(sync: session.sync)
            MobileDataBackupRows(service: WordExportService(database: session.database))
          }
          MobileSettingsSection(title: String(localized: .sectionSupport)) {
            // 自分から書きたい人の受け皿。OS のレビュー依頼は年 3 回の上限で出ないことがあるため、常設の導線を別に置く。
            MobileSettingsLinkRow(label: String(localized: .writeReview)) {
              analytics.logStoreListingOpened()
              openURL(ReviewConfig.writeReviewURL)
            }
          }
          // 紹介先がどちらも日本語だけのアプリなので、日本語の画面でだけ出す(他の言語の利用者に薦めても使えないため)。
          if AppLocale.current == .ja {
            MobileSettingsSection(title: String(localized: .sectionAuthorApps)) {
              ForEach(AuthorApp.all) { app in
                MobileAuthorAppRow(app: app)
              }
            }
          }
          MobileSettingsSection(title: String(localized: .sectionInfo)) {
            MobileSettingsValueRow(label: String(localized: .version), value: AppVersion.display)
            MobileSettingsLinkRow(label: String(localized: .licenses)) {
              overlay?.push { LicenseViewMobile() }
            }
            #if DEBUG
              // Dev ビルドだけ、引き継ぎ・同期の診断画面へ進む(macOS はメニューの「Debug」から開く)。
              MobileSettingsLinkRow(label: "データの診断") {
                overlay?.push {
                  MobilePushPage(title: "データの診断", backLabel: String(localized: .navSettings)) {
                    DiagnosticsView(session: session)
                  }
                }
              }
            #endif
          }
        }
        // 最後のカードが画面の下端に近づきすぎないよう、下を余分に空ける。シートは画面の下端まで届き、
        // ホームインジケータの分のセーフエリアが無いので、その高さも足す。
        .padding(
          EdgeInsets(
            top: AppDimensions.mobilePadding, leading: AppDimensions.mobilePadding,
            bottom: AppDimensions.mobilePadding * 2 + sheetLayout.bottomSafeArea,
            trailing: AppDimensions.mobilePadding))
      }
    }

    private var display: some View {
      MobileSettingsSection(title: String(localized: .sectionDisplay)) {
        MobileSettingsLinkRow(
          label: String(localized: .appearanceMode), value: String(localized: settings.appearance.label)
        ) { overlay?.push { AppearanceViewMobile(settings: settings) } }
        // 値は画面に出ている色(未購入ならブルー)。保存した色ではない。
        MobileSettingsLinkRow(label: String(localized: .themeColor), valueColor: palette.accent) {
          overlay?.push { ThemeColorViewMobile(settings: settings) }
        }
        MobileSettingsLinkRow(
          label: String(localized: .cardLayout), value: String(localized: settings.cardLayout.label)
        ) { overlay?.push { CardLayoutViewMobile(settings: settings) } }
        MobileSettingsToggleRow(label: String(localized: .showIpa), value: settings.showIpa) {
          settings.setShowIpa($0)
        }
      }
    }

    private var learning: some View {
      // クイズの出題方向は 2.18.0 でクイズの入口へ移した(クイズの条件を 1 か所にまとめるため)。
      MobileSettingsSection(title: String(localized: .sectionLearning)) {
        MobileSettingsLinkRow(
          label: String(localized: .sectionTranslation), value: String(localized: settings.translationLanguage.label)
        ) { overlay?.push { TranslationLanguageViewMobile(settings: settings) } }
        MobileSettingsLinkRow(
          label: String(localized: .sectionPronunciation), value: String(localized: settings.pronunciationVoice.label)
        ) { overlay?.push { PronunciationViewMobile(settings: settings) } }
      }
    }
  }
#endif

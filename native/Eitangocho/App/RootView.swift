import EitangochoSync
import StoreKit
import SwiftUI

/// 起動の段階に応じて画面を出し分ける。配色と表示倍率はここで設定から配る。
struct RootView: View {
  let model: AppModel

  @Environment(\.requestReview) private var requestReview
  /// OS の今の配色。外観が「端末の設定と同じ」のときに使う(ライト / ダークを指定している間は見ない)。
  @Environment(\.colorScheme) private var systemColorScheme
  #if os(iOS)
    /// 起動の画面が消えたか。全画面の広告で根の画面が出直しても、もう一度は出さない。
    @State private var splashFinished = false
    /// OS の文字サイズ。Flutter 版と同じ倍率に直して配る(TextScale)。
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// シートの下端のバナーの先読み。シートは重ね層(AppOverlayHost)に出るので、タブの殻ではなくここで持つ。
    @State private var sheetBannerPreloader = MobileAdPreloader(
      adUnitId: AdUnitIds.sheetBanner, resolveSize: MobileSheetBannerAd.adSize(sheetWidth:))
    /// 登録シートの入力の段階のレクタングルの先読み(シートのバナーと同じく、ここで持つ)。
    @State private var registrationRectanglePreloader = MobileAdPreloader(
      adUnitId: AdUnitIds.registrationRectangle, resolveSize: MobileQuizRectangleAd.adSize(width:))
    /// クイズ結果のレクタングルの先読み。「続ける」で回をまたいでも使い回すので、クイズの画面より長く持つ。
    @State private var quizRectanglePreloader = MobileAdPreloader(
      adUnitId: AdUnitIds.quizRectangle, resolveSize: MobileQuizRectangleAd.adSize(width:))
  #endif

  var body: some View {
    content
      #if os(iOS)
        // シート・ダイアログを出している間は、後ろの画面を読み上げの対象から外す(標準の sheet・alert と同じ)。
        .accessibilityHidden(model.overlay.sheet != nil || !model.overlay.dialogs.isEmpty)
      #endif
      .overlay { AppOverlayHost(overlay: model.overlay) }
      #if os(iOS)
        .overlay {
          if !splashFinished {
            MobileSplashView(isReady: isReadyToShow) {
              splashFinished = true
              model.splashFinished.fire()
            }
          }
        }
      #endif
      .environment(\.appOverlay, model.overlay)
      .environment(\.analytics, model.analytics)
      .environment(\.purchase, model.purchase)
      .environment(\.ads, model.ads)
      // レビュー依頼の口は画面からしか取れないので、ここで ReviewPrompter のクライアントに渡す。
      .onAppear { model.reviewClient.action = requestReview }
      .environment(\.colors, AppColors(isDark: isDark, theme: themeColor))
      .environment(
        \.glyphLanguage,
        AppFonts.screenGlyphLanguage(AppLocale.current, translation: model.settings.translationLanguage))
      .environment(\.openPronunciation, openPronunciation)
      .environment(\.pronunciation, model.pronunciation)
      #if os(iOS)
        .environment(\.palette, AppPalette(isDark: isDark, theme: themeColor))
        .environment(\.textScale, TextScale.factor(for: dynamicTypeSize))
        .environment(\.sheetBannerPreloader, sheetBannerPreloader)
        .environment(\.registrationRectanglePreloader, registrationRectanglePreloader)
        .environment(\.quizRectanglePreloader, quizRectanglePreloader)
        .environment(\.quizInterstitial, model.quizInterstitial)
      #endif
      #if os(macOS)
        .environment(\.uiScale, UIScale(factor: model.settings.uiScale))
        .frame(minWidth: WindowAppearance.minimumSize.width, minHeight: WindowAppearance.minimumSize.height)
        .onChange(of: model.settings.appearance, initial: true) { _, appearance in
          WindowAppearance.apply(appearance)
        }
      #endif
      .preferredColorScheme(model.settings.appearance.colorScheme)
  }

  #if os(iOS)
    /// 起動の画面の下に、見せられる画面ができたか。
    private var isReadyToShow: Bool {
      switch model.phase {
      case .loading: false
      case .failed: true
      // 一覧を読めなかったときも(原因はログに残す)、起動の画面のまま止まらないようにする。
      case .ready(let session): session.words.isLoaded || session.words.loadFailed
      }
    }
  #endif

  private var isDark: Bool { model.settings.appearance.isDark(system: systemColorScheme) }

  /// 画面に使うテーマカラー(決め方は ThemeColor.displayed)。
  private var themeColor: ThemeColor {
    ThemeColor.displayed(selected: model.settings.themeColor, proUnlocked: model.purchase.likelyProUnlocked)
  }

  /// 発音を聞かせる(設定の声で鳴らすか、Google 翻訳を開く)。
  private func openPronunciation(_ word: String) {
    // ボタンは主画面(学習中・全単語・クイズ)にしか無いので、今の主画面がそのまま押された場所になる。
    // 音声を取っている間に画面を移っても変わらないよう、押した時点で控える。
    let view = model.shell.view
    let settings = model.settings
    let speed = settings.pronunciationSpeed
    model.pronunciation.tap(
      word, voice: settings.pronunciationVoice, speed: speed,
      openGoogle: { openGoogleTranslate(word) },
      log: { [analytics = model.analytics] in analytics.logPronunciationOpened(view, method: $0, speed: speed) })
  }

  /// Google 翻訳を開く。macOS は別ウィンドウ(ページもアプリと同じ拡大率で出す)、iOS はシート。
  private func openGoogleTranslate(_ word: String) {
    // 開いた時点の訳の言語で引く(開いている間に変わることはない)。
    let url = GoogleTranslateURL.make(word, language: model.settings.translationLanguage)
    #if os(macOS)
      PronunciationWindowController.shared.open(url: url, title: word, zoom: model.settings.uiScale)
    #else
      model.overlay.presentSheet { dismiss in
        MobilePronunciationSheet(word: word, url: url, dismiss: dismiss)
      }
    #endif
  }

  @ViewBuilder
  private var content: some View {
    switch model.phase {
    case .loading:
      #if os(iOS)
        MobileLoadingIndicator()
      #else
        MacStartupMark()
      #endif
    case .failed(let failure):
      StartupFailureView(failure: failure, model: model)
    case .ready(let session):
      readyContent(session)
        .modifier(
          AnalyticsReporting(
            reporter: model.analyticsReporter, shell: model.shell, settings: model.settings, session: session,
            purchase: model.purchase, trackingClient: model.trackingClient))
        .modifier(
          PronunciationPrefetching(
            prefetcher: session.pronunciationPrefetcher, words: session.words, settings: model.settings))
    }
  }

  /// 起動に成功した後の画面。
  @ViewBuilder
  private func readyContent(_ session: AppModel.Session) -> some View {
    #if os(macOS)
      MacMainShell(
        shell: model.shell, settings: model.settings, words: session.words,
        learningCount: WordListing.learning(session.words.words).count,
        wordCount: session.words.words.count,
        onEnterQuiz: { session.quiz.enterFromTab() }
      ) { view in
        mainContent(view, session: session)
      }
      // アップデート後の最初の起動なら、その版の変更点を出す(条件は WhatsNewPrompter)。
      // macOS には広告・ATT の判定が無いので、iOS と違って待たずに出す。版を記録済みなので 2 回は出ない。
      .task {
        guard let lines = session.whatsNew.linesToShow(importOutcome: session.importOutcome) else { return }
        WhatsNewDialog.present(version: session.whatsNew.currentVersion, lines: lines, overlay: model.overlay)
      }
    #else
      MobileTabShell(model: model, session: session)
    #endif
  }
}

#if os(macOS)
  extension RootView {
    /// シェルの中身(表示中の画面)。
    @ViewBuilder
    fileprivate func mainContent(_ view: MainView, session: AppModel.Session) -> some View {
      switch view {
      case .learning:
        LearningWordsView(
          store: session.words, shell: model.shell, settings: model.settings,
          onAddWordSet: wordSetAction(session: session))
      case .allWords:
        AllWordsView(store: session.words, shell: model.shell, settings: model.settings)
      case .registration:
        WordRegistrationView(
          shell: model.shell, settings: model.settings, words: session.words, dao: session.database.wordDao, wordInfo: session.wordInfo,
          analytics: model.analytics
        ) {
          // 登録単語数の節目でのレビュー依頼(条件は ReviewPrompter が判定する)。
          Task { await session.review.onWordRegistered() }
          Task { await promptReminderIfNeeded(session: session) }
        }
      case .quiz:
        QuizView(
          quiz: session.quiz, settings: model.settings, onRegister: { model.shell.selectView(.registration) },
          onAddWordSet: wordSetAction(session: session))
      case .settings:
        SettingsView(
          settings: model.settings, sync: session.sync, exportService: WordExportService(database: session.database),
          notificationClient: session.notificationClient, reminderScheduler: session.reminderScheduler)
      }
    }

    /// 0 語の画面の「単語セットから」。訳の言語を辞書が持たないときは nil にして出さない(iOS の MobileTabShell と同じ)。
    fileprivate func wordSetAction(session: AppModel.Session) -> (() -> Void)? {
      guard WordSetModel.isAvailable(for: model.settings.translationLanguage) else { return nil }
      return { openWordSets(session: session) }
    }

    /// 単語セットのダイアログを開く(主画面の切り替えに現れないので、開いたことをここで送る。iOS と同じ)。
    fileprivate func openWordSets(session: AppModel.Session) {
      model.analytics.logScreenView("word_sets")
      let settings = model.settings
      let wordSets = WordSetModel(
        dao: session.database.wordDao, analytics: model.analytics,
        currentLanguage: { settings.translationLanguage })
      WordSetDialog.present(model: wordSets, overlay: model.overlay) {
        // 足せたらダイアログは閉じる。閉じてから案内を重ねる。
        Task { await promptReminderIfNeeded(session: session) }
      }
    }

    /// 単語を足した直後に、条件を満たせばリマインダーの許可の案内を 1 回だけ出す(条件は ReminderPrompter。iOS と同じ)。
    /// ほかのダイアログが出ていれば出さず、次に足したときに回す。
    fileprivate func promptReminderIfNeeded(session: AppModel.Session) async {
      await session.reminderPrompter.onWordsAdded { [model] in
        let overlay = model.overlay
        guard overlay.sheet == nil, overlay.pages.isEmpty, overlay.dialogs.isEmpty else { return false }
        await ReminderPromptDialog.show(overlay: overlay)
        return true
      }
    }
  }
#endif

#if os(macOS)
  /// 起動の読み込みが長引いたときだけ出す印。ふだんは一瞬で終わるので、すぐには出さない(ちらついて見えるため)。
  /// macOS のアプリは起動画面を出さないのがふつうなので、iOS のように見せるための待ちは入れない。
  private struct MacStartupMark: View {
    @Environment(\.colors) private var colors
    @State private var isVisible = false

    var body: some View {
      WordCardsMark(size: 150, color: colors.accent)
        .opacity(isVisible ? 1 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
          try? await Task.sleep(for: .milliseconds(400))
          withAnimation(.easeOut(duration: 0.2)) { isVisible = true }
        }
    }
  }
#endif

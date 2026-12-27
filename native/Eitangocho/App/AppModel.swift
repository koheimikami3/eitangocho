import EitangochoData
import EitangochoSync
import EitangochoWordInfo
import Foundation
import Observation
import OSLog
import UserNotifications

#if os(iOS)
  import UIKit
#endif

/// 起動の流れ(Flutter 版の DB の引き継ぎ → DB を開く → 同期を始める)と、その結果を持つ。
///
/// 引き継ぎに失敗したら空の DB では始めず、失敗の画面を出す
/// (docs/design.md「データ・同期」)。
@Observable
final class AppModel {
  enum Phase {
    case loading
    case ready(Session)
    case failed(StartupFailure)
  }

  /// 起動に成功した後に画面が使うもの。
  struct Session {
    let database: AppDatabase
    let sync: SyncController
    let importOutcome: DatabaseImportOutcome
    let locations: DriftDatabaseImporter.Locations
    let words: WordStore
    let wordInfo: any WordInfoProvider
    let quiz: QuizModel
    let review: ReviewPrompter
    /// 登録の保存直後に 1 回だけ出す Pro の案内の判定(呼ぶのは iOS だけ。macOS は課金が無く、条件を満たさない)。
    let proPrompter: ProPrompter
    /// 通知の許可の状態(学習のリマインダー。設定画面のトグルが読む)。
    let notificationClient: any NotificationClient
    /// 学習のリマインダーの予約。
    let reminderScheduler: ReminderScheduler
    /// 単語を足した直後に 1 回だけ出す、リマインダーの許可の案内の判定。
    let reminderPrompter: ReminderPrompter
    /// 登録した単語の発音の音声を裏で取っておく。
    let pronunciationPrefetcher: PronunciationPrefetcher
    /// アップデート後の最初の起動で出す変更点の判定。
    let whatsNew: WhatsNewPrompter
  }

  /// 起動の失敗。
  enum StartupFailure: Error {
    /// App Group のコンテナを取れない(entitlements・プロビジョニングの不備)。
    case appGroupUnavailable
    /// Flutter 版の DB を引き継げなかった。元ファイルは無傷なので、やり直せる。
    case importFailed(DatabaseImportError)
    /// 引き継いだ DB を開けなかった。元ファイルから引き継ぎ直せる。
    case openFailed(String)
  }

  private(set) var phase: Phase = .loading

  /// 起動の流れを進めている間か(`start` を重ねて走らせないため)。
  @ObservationIgnored private var isStarting = false

  /// 設定。DB に依存しないので、起動の流れより先に読む(配色・倍率を最初の画面から効かせるため)。
  let settings = SettingsStore()

  /// 表示中の画面と検索語。メニューからも触るので、DB を開く前から持つ。
  let shell: MainShellModel

  /// 画面の上に重ねるメニューとダイアログ。
  let overlay: AppOverlay

  /// 独自イベントの送信口。DB に依存しないので最初に作る(Firebase の初期化もここで行う)。
  let analytics: AnalyticsLogger

  /// ユーザープロパティと screen_view。送った値を起動から終了まで覚えておくため、画面ではなくここで持つ。
  @ObservationIgnored private(set) lazy var analyticsReporter = AnalyticsReporter(analytics)

  /// レビュー依頼の実体。依頼の口(`requestReview`)は画面から渡す(RootView)。
  let reviewClient = StoreReviewClient()

  /// 課金(iOS だけ。macOS では SDK に触れない)。DB に依存しないので最初に作る。
  let purchase: PurchaseModel

  /// ATT の許可の状態(要求は `tracking` が行う。計測の att_status もここから読む)。
  let trackingClient: any TrackingClient = SystemTrackingClient()

  /// ATT の要求の時機(iOS だけ)。
  let tracking: TrackingAuthorizer

  /// リマインダーの通知を押されたことの受け口。
  @ObservationIgnored private let reminderDelegate = ReminderNotificationDelegate()

  /// 起動の流れが終わる前にリマインダーの通知が押されたか。終わったらクイズを開く。
  @ObservationIgnored private var opensLearningWhenReady = false

  /// 発音の音声の保存と取得。
  @ObservationIgnored private let pronunciationStore: PronunciationAudioStore

  /// 発音ボタンの動き(音声を鳴らす・Google 翻訳を開く)。
  let pronunciation: PronunciationController

  /// 広告を出してよいか(iOS だけ)。
  let ads: AdsController

  #if os(iOS)
    /// 起動の画面(MobileSplashView)が消えた合図。案内や変更点のダイアログを、その上に重ねて出さないために待つ。
    let splashFinished: OneShotSignal

    /// クイズを解き終えたときのインタースティシャル。出した回はレビュー依頼を見送るので、ここで持つ。
    let quizInterstitial = QuizInterstitialAd()
  #endif

  init() {
    let overlay = AppOverlay()
    self.overlay = overlay
    analytics = AnalyticsLogger(FirebaseAnalyticsClient.start())
    shell = MainShellModel(analytics: analytics)
    let audioSession = URLSession(configuration: .ephemeral)
    pronunciationStore = PronunciationAudioStore(
      directory: PronunciationAudioStore.defaultDirectory, appVersion: AppVersion.display,
      headword: { await PrebuiltDictionary.bundled.headword(for: $0) },
      download: { url in
        let (data, response) = try await audioSession.data(from: url)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
      })
    pronunciation = PronunciationController(store: pronunciationStore, player: PronunciationPlayer())
    purchase = PurchaseModel(client: RevenueCatPurchasesClient(), analytics: analytics)
    #if os(iOS)
      let splashFinished = OneShotSignal()
      self.splashFinished = splashFinished
      tracking = TrackingAuthorizer(
        client: trackingClient, isActive: { UIApplication.shared.applicationState == .active },
        explain: {
          await splashFinished.wait()
          await MobileTrackingPromptDialog.show(overlay: overlay)
        })
      ads = AdsController(purchase: purchase, tracking: tracking, sdk: GoogleMobileAdsSDK(), platformSupported: true)
    #else
      // macOS には広告が無いので、ATT も聞かない(AdsController が iOS 以外では呼ばない)。
      tracking = TrackingAuthorizer(client: trackingClient) { true }
      ads = AdsController(purchase: purchase, tracking: tracking, sdk: NoAdsSDK(), platformSupported: false)
    #endif
    // 押された通知でアプリが起きたときにも受け取れるよう、起動を終える前に設定する。
    reminderDelegate.onOpen = { [weak self] day in
      self?.analytics.logReminderOpened(day: day)
      self?.openLearningFromReminder()
    }
    UNUserNotificationCenter.current().delegate = reminderDelegate
  }

  nonisolated private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "startup")
  /// 引き継ぎ(DriftDatabaseImporter)と同じ category。元ファイルのログを並べて読めるようにする。
  nonisolated private static let migrationLogger = Logger(
    subsystem: "com.kohei.mikami.eitangocho", category: "migration")

  /// App Group の ID。Bundle ID に `group.` を付けたもの(Debug は .dev 付きで本番と分かれる)。
  static var appGroupIdentifier: String {
    "group." + (Bundle.main.bundleIdentifier ?? "com.kohei.mikami.eitangocho")
  }

  /// 起動の流れを最初から行う(失敗の画面の「再試行」もこれを呼ぶ)。起動済み・起動中なら何もしない。
  ///
  /// 画面の `.task` から呼ぶが、iOS で全画面の広告(インタースティシャル)のように全画面で出るものが
  /// 上に出て閉じると、根の画面が一度消えて `.task` がもう一度走る。そのたびに DB を開き直して
  /// セッションを作り直すと、途中のクイズなど画面の状態がすべて消えるため、ここで止める。
  func start() async {
    if case .ready = phase { return }
    guard !isStarting else { return }
    isStarting = true
    defer { isStarting = false }
    // 課金は DB に依存しないので、引き継ぎを待たずに始める(2 回目以降は何もしない)。
    purchase.start()
    await open { importer in try importer.run() }
  }

  /// 引き継いだ DB を別名で残し、Flutter 版の DB から引き継ぎ直す(失敗の画面から呼ぶ)。
  func reimport() async {
    await open { importer in try importer.reimport() }
  }

  private func open(
    _ runImport: @escaping @Sendable (DriftDatabaseImporter) throws -> DatabaseImportOutcome
  ) async {
    phase = .loading
    guard let locations = DriftDatabaseImporter.Locations.standard(appGroupIdentifier: Self.appGroupIdentifier)
    else {
      phase = .failed(.appGroupUnavailable)
      return
    }
    Self.logger.info("DB: \(locations.destination.path, privacy: .public)")

    // ファイルのコピーと検証は主スレッドの外で行う。
    let result = await Task.detached { () -> Result<(DatabaseImportOutcome, AppDatabase), StartupFailure> in
      let outcome: DatabaseImportOutcome
      do {
        outcome = try runImport(DriftDatabaseImporter(locations: locations))
      } catch DatabaseImportError.destinationEmpty {
        // 引き継いだ DB を開けないのと同じ扱いにし、失敗の画面に「引き継ぎ直す」を出す。
        return .failure(.openFailed(String(describing: DatabaseImportError.destinationEmpty)))
      } catch let error as DatabaseImportError {
        return .failure(.importFailed(error))
      } catch {
        return .failure(.importFailed(.copyFailed(String(describing: error))))
      }
      do {
        return .success((outcome, try AppDatabase.open(at: locations.destination)))
      } catch {
        return .failure(.openFailed(String(describing: error)))
      }
    }.value

    switch result {
    case .failure(let failure):
      Self.logger.error("起動に失敗: \(String(describing: failure), privacy: .public)")
      phase = .failed(failure)
    case .success(let (outcome, database)):
      // 新規インストールだと分かるのはここ(引き継ぎの結果)だけなので、外観の既定もここで決める。
      // 起動の画面の色は端末の外観で決まるので、それまでライトでも見た目は変わらない(macOS は読み込み中の一瞬だけ)。
      if case .performed(let record) = outcome, record.kind == .freshInstall {
        settings.adoptSystemAppearanceForNewInstall()
      }
      // 元ファイルは引き継いだ後も変えない決まり。Release ビルドには診断画面が無いので、
      // 起動のたびに状態を出し、引き継ぎのときのログ(サイズ・日時)と比べられるようにする。
      let source = DriftDatabaseImporter.sourceFileState(at: locations.source)
      Self.migrationLogger.info(
        """
        元ファイル: exists=\(source.exists) size=\(source.size ?? -1) \
        modified=\(source.modifiedAt?.description ?? "-", privacy: .public) \
        sidecars=\(source.sidecars.joined(separator: ","), privacy: .public)
        """)
      // 前面に戻るたびに必ず同期する(ほかの端末の変更を戻ったその場で見られるように。両 OS とも。
      // Flutter 版は最短 60 秒おき)。書き戻しが増える分、iCloud の競合版はできやすくなるが、次の同期で取り込んで片付ける。
      let resumeMinInterval: TimeInterval = 0
      let sync = SyncController(
        service: SyncService(store: ICloudFileStore(), database: database), database: database,
        resumeMinInterval: resumeMinInterval)
      sync.onFailure = { [analytics] reason in analytics.logSyncFailed(reason) }
      let words = WordStore(dao: database.wordDao, groupDao: database.wordGroupDao, analytics: analytics)
      words.start()
      #if os(iOS)
        let review = ReviewPrompter(client: reviewClient, dao: database.wordDao, analytics: analytics) {
          [quizInterstitial] in quizInterstitial.isHoldingResult
        }
      #else
        let review = ReviewPrompter(client: reviewClient, dao: database.wordDao, analytics: analytics)
      #endif
      let proPrompter = ProPrompter(dao: database.wordDao, analytics: analytics) { [purchase] in
        // debug は商品を取得できず価格が無いので、案内の出方を確かめられるよう価格を問わない。
        #if DEBUG
          let canPurchase = true
        #else
          let canPurchase = purchase.priceText != nil
        #endif
        return purchase.isProUnlockedKnown && !purchase.proUnlocked && canPurchase
      }
      let wordDao = database.wordDao
      let notificationClient = SystemNotificationClient()
      let reminderScheduler = ReminderScheduler(client: notificationClient, settings: settings) {
        // 本文に入れる学習中の単語数。読めなければ 0(登録へ誘う本文になる)。
        (try? await wordDao.getAll())?.count { !$0.isLearned } ?? 0
      }
      let reminderPrompter = ReminderPrompter(
        client: notificationClient, scheduler: reminderScheduler, dao: database.wordDao, analytics: analytics)
      phase = .ready(
        Session(
          database: database, sync: sync, importOutcome: outcome, locations: locations, words: words,
          wordInfo: makeWordInfoProvider(database),
          quiz: QuizModel(
            dao: database.wordDao, analytics: analytics, review: review, settings: settings,
            currentWords: { [words] in words.words }, currentGroups: { [words] in words.groups }),
          review: review, proPrompter: proPrompter, notificationClient: notificationClient,
          reminderScheduler: reminderScheduler,
          reminderPrompter: reminderPrompter,
          pronunciationPrefetcher: PronunciationPrefetcher(store: pronunciationStore), whatsNew: WhatsNewPrompter()))
      // 起動の流れが終わる前のアクティブ化(appDidBecomeActive)では予約し直せないので、ここでも行う。
      if opensLearningWhenReady {
        opensLearningWhenReady = false
        openLearningFromReminder()
      }
      await reminderScheduler.reschedule()
      await sync.start()
    }
  }

  /// 単語情報の自動取得。EJDict の初回の取り込みは起動直後にバックグラウンドで始め、
  /// 自動入力の側はその完了を待ってから引く(取り込み中に自動入力された場合に備える)。
  private func makeWordInfoProvider(_ database: AppDatabase) -> any WordInfoProvider {
    let ejdictDao = database.ejdictDao
    let source = Bundle.main.url(forResource: "ejdict-hand-utf8", withExtension: "txt")
    let ejdictImport = Task.detached {
      guard let source else { return }
      do {
        try await EjdictImporter.importIfNeeded(dao: ejdictDao, source: source)
      } catch {
        Self.logger.error("EJDict の取り込みに失敗: \(String(describing: error), privacy: .public)")
      }
    }
    // URLSession はアプリの生存期間で 1 つ共有する(接続を使い回すため)。
    let session = URLSession(configuration: .default)
    let settings = settings
    return DictionaryWordInfoProvider(
      prebuiltDictionary: .bundled,
      kaikkiClient: KaikkiClient(session: session),
      tatoebaClient: TatoebaClient(session: session),
      deeplClient: DeeplClient(session: session),
      cacheDao: database.dictionaryCacheDao,
      ejdictDao: ejdictDao,
      ensureEjdictImported: { await ejdictImport.value },
      getDeeplApiKey: { await settings.deeplApiKey },
      getTranslationLanguage: { await settings.translationLanguage }
    )
  }

  /// アプリがアクティブになったとき。
  func appDidBecomeActive() async {
    #if os(iOS)
      // ATT のダイアログを出せなかったときの出し直し・アクティブ化待ちの解除(起動の流れとは関係なく行う)。
      tracking.appDidBecomeActive()
    #endif
    guard case .ready(let session) = phase else { return }
    // 開いた時刻から数えて予約し直す(毎日開く人には届く前に先送りされ続ける)。同期より先に行う(同期は待つことがある)。
    // macOS はアプリの前面化(EitangochoApp の didBecomeActive)を開いたとみなす。
    await session.reminderScheduler.reschedule()
    session.pronunciationPrefetcher.retry()
    await session.sync.appDidBecomeActive()
  }

  /// リマインダーの通知が押されたとき。重ねているシートなどを閉じ、学習中のタブを開く。
  /// クイズではなく学習中にするのは、本文が学習中の単語の話で、復習のしかた(カード・クイズ)は本人が選べるため。
  /// 学習中が 0 語の通知(登録へ誘う)でも、空の画面の登録ボタンからそのまま進める。
  private func openLearningFromReminder() {
    guard case .ready = phase else {
      opensLearningWhenReady = true
      return
    }
    // 設定・登録などのシートを開いたままアプリを離れていても、学習中の画面が見えるようにする。
    overlay.dismissAll()
    shell.selectView(.learning)
  }
}

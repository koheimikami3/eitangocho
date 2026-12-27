import EitangochoData
import Foundation
import OSLog

/// Pro の案内を自動で出すかを決める(iOS だけ)。登録単語数が一定を超えた人には単語登録の保存直後に、
/// 更新した人には起動直後に、それぞれ 1 回だけ出す。
///
/// 条件は `ProPromptConfig` にまとめてある。参照モデルはレビュー依頼の `ReviewPrompter`
/// (保存直後に呼ぶ・待ってから出す・失敗でアプリを止めない)。
///
/// **案内の失敗でアプリを止めない**(広告・課金・レビューと同じ方針)。判定の失敗は握ってログだけ出す。
@MainActor
final class ProPrompter {
  /// UserDefaults のキー。最後に出した案内の番号(`ProPromptConfig.campaign`)を Int で持つ。
  static let shownCampaignKey = "proPromptShownCampaign"

  /// UserDefaults のキー。最後に起動直後に出した案内の番号(`ProPromptConfig.launchCampaign`)を Int で持つ。
  static let shownLaunchCampaignKey = "proPromptShownLaunchCampaign"

  private let dao: WordDao
  private let analytics: AnalyticsLogger
  private let defaults: UserDefaults
  private let promptDelay: Duration
  private let canOffer: () -> Bool

  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "proPrompt")

  /// `canOffer` は購入の側の条件(購入状態が分かっていて未購入、かつ価格が取れている)。
  /// 押せない購入ボタンの案内で 1 回きりを使い切らないよう、価格まで見る。
  /// `promptDelay` は既定値が本番の値で、テストからだけ縮める。
  init(
    dao: WordDao, analytics: AnalyticsLogger, defaults: UserDefaults = .standard,
    promptDelay: Duration = ProPromptConfig.promptDelay, canOffer: @escaping () -> Bool
  ) {
    self.dao = dao
    self.analytics = analytics
    self.defaults = defaults
    self.promptDelay = promptDelay
    self.canOffer = canOffer
  }

  /// 単語を登録してシートを閉じた直後に呼ぶ。条件を満たせば待ってから `present` を呼ぶ。
  /// `added` はシートを開いている間に登録した語数。
  ///
  /// `present` は案内を出せたかを返す。ほかのシート・ダイアログが出ていて出せなかったときは記録せず、
  /// 次の登録の後にまた試す。
  func onWordRegistered(added: Int = 1, present: () -> Bool) async {
    guard await shouldPrompt(added: added) else { return }
    // シートが閉じる動きが落ち着いてから重ねる。
    try? await Task.sleep(for: promptDelay)
    // 待っている間に購入された・ほかの画面が出た場合に備えて、出す直前にもう一度見る。
    guard canOffer(), present() else {
      log("ほかの表示が出ているため見送ります")
      return
    }
    defaults.set(ProPromptConfig.campaign, forKey: Self.shownCampaignKey)
    skipLaunchOffer()
    analytics.logProPromptShown(.registration)
    log("Pro の案内を出しました(番号 \(ProPromptConfig.campaign))")
  }

  /// 新規インストールの最初の起動で呼ぶ。起動直後の案内を、この人には後の起動でも出さない
  /// (まだ使っていないうちに買うかを聞いても選べないため。使い込んだら登録単語数の案内が出る)。
  func skipLaunchOffer() {
    defaults.set(ProPromptConfig.launchCampaign, forKey: Self.shownLaunchCampaignKey)
  }

  /// 起動直後の案内をまだ出しておらず、今出せるか。
  var shouldOfferOnLaunch: Bool {
    guard defaults.integer(forKey: Self.shownLaunchCampaignKey) < ProPromptConfig.launchCampaign else { return false }
    // 圏外で価格が取れない起動では記録せずに見送るので、次の起動で出る。
    return canOffer()
  }

  /// 起動直後の案内を出した直後に呼ぶ。
  func onLaunchOfferShown() async {
    defaults.set(ProPromptConfig.launchCampaign, forKey: Self.shownLaunchCampaignKey)
    analytics.logProPromptShown(.launch)
    // すでに登録単語数の条件を満たしている人には、次の登録の直後に同じ案内を続けて出さない。
    if let count = try? await dao.countWords(), count >= ProPromptConfig.minWordCount {
      defaults.set(ProPromptConfig.campaign, forKey: Self.shownCampaignKey)
    }
  }

  /// 案内を出す条件をすべて満たすか。落ちた条件はログに残す。
  private func shouldPrompt(added: Int) async -> Bool {
    if defaults.integer(forKey: Self.shownCampaignKey) >= ProPromptConfig.campaign {
      return false
    }
    if !canOffer() {
      log("購入済み・購入状態が未確定・価格が取れていないため見送ります")
      return false
    }
    do {
      let wordCount = try await dao.countWords()
      if wordCount < ProPromptConfig.minWordCount {
        return false
      }
      // 節目をまたいだ登録ではレビュー依頼が出うる。続けて 2 つ出さないよう、この回は譲って次の登録に回す。
      if ReviewConfig.crossesMilestone(wordCount: wordCount, added: added) {
        log("レビュー依頼の節目(\(wordCount) 語)のため見送ります")
        return false
      }
      return true
    } catch {
      log("Pro の案内の判定に失敗しました: \(error)")
      return false
    }
  }

  private func log(_ message: String) {
    Self.logger.debug("\(message, privacy: .public)")
  }
}

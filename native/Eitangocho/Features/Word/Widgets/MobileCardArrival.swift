#if os(iOS)
  import SwiftUI

  /// 登録したばかりのカードを一覧へ入れる演出(iOS の学習中のカード)。
  ///
  /// 「覚えた」で傾きながら左へ飛ばす動き(LearningWordsViewMobile)の逆で、左から傾いて入り、まっすぐになって収まる。
  /// 登録の達成感を出して次の登録の後押しにする。続けて何語も登録する人の邪魔にならないよう、0.5 秒ほどで終わらせる。
  /// カードを弾ませてまわりへ線を飛ばす形は、一覧に入った感じがしないためやめた(2026-12-27 のユーザー判断)。
  /// 「視差効果を減らす」の人には動きを出さない(カードは CardIn のふわっと出る動きだけになる)。
  /// 振動は動きではないので、その人にも同じように出す(動きが無くても登録できたことが伝わるように)。
  struct MobileCardArrival: ViewModifier {
    /// このカードが今回登録した単語か。
    let active: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 一覧の外(左)で待っているか。
    @State private var isOutside = false
    /// 振動の合図。増やすたびに 1 回振動する(sensoryFeedback は値の変化で鳴るため)。
    @State private var feedbackCount = 0

    /// シートが閉じきるのを待つ(AppOverlay.sheetExit の 0.2 秒)。閉じる途中だとシートの裏で終わってしまう。
    private static let startDelay: Duration = .milliseconds(200)
    /// 動き始めてから、カードが場所に収まって見えるまで。振動をここに合わせる。
    private static let landing: Duration = .milliseconds(260)

    func body(content: Content) -> some View {
      content
        // 傾きと距離は「覚えた」で飛ばすときと同じ。
        .rotationEffect(.degrees(isOutside ? -10 : 0), anchor: .bottom)
        .offset(x: isOutside ? -480 : 0)
        // 「カチッ」と一度だけの振動。軽い(light)では弱くて気付きにくかったため中くらいにする。
        // 強い(heavy)は続けて何語も登録すると重たく感じるため使わない。
        .sensoryFeedback(.impact(weight: .medium), trigger: feedbackCount)
        .onAppear { if active { play() } }
        .onChange(of: active) { _, isActive in if isActive { play() } }
    }

    private func play() {
      // シートの裏にいる間に外へ出しておき、閉じきったら入れる(一覧の並びの動きに乗せず、すぐ外へ移す)。
      var immediate = Transaction()
      immediate.disablesAnimations = true
      withTransaction(immediate) { isOutside = !reduceMotion }
      Task { @MainActor in
        try? await Task.sleep(for: Self.startDelay)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) { isOutside = false }
        if !reduceMotion { try? await Task.sleep(for: Self.landing) }
        feedbackCount += 1
      }
    }
  }
#endif

#if os(iOS)
  import SwiftUI
  import UIKit

  /// 起動のときだけ全面に出す画面。一覧の用意ができたら、札が正面へ少しだけ迫りながら消えて一覧になる。
  ///
  /// OS が出す起動画面(Info.plist の UILaunchScreen)と同じ地の色・同じ絵・同じ位置から始めて、切り替わりが見えないようにする。
  /// 札はタップした直後から見せる。iOS が起動画面を広げる間は札の大きさも変わって見えるが、アプリからは止められない。
  /// アプリの側では、消えるときまで札の大きさを変えない(iOS が広げる動きと混ざって不自然に見える)。2 枚は離さない。
  /// 札を上下に弾ませる動きは試して外した(迫って消える動きより目立つため)。読み込みが長引いたら、終わるまでそのまま待つ。
  ///
  /// scenePhase が active になるのは待たない。実機では、一覧の用意ができてから active になるまで 1 秒以上かかる。
  struct MobileSplashView: View {
    /// 下の画面を見せてよいか(一覧の単語まで読み終えた、または起動に失敗した)。
    let isReady: Bool
    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// iOS が起動画面を広げる動きが、おおむね終わったか。
    @State private var expanded = false
    @State private var leaving = false

    /// 消え始めるまでの待ち。これより早いと、iOS が起動画面を広げる動きに紛れて、迫る動きが見えない。
    private static let expansionDuration = 0.3
    private static let leaveDuration = 0.3

    var body: some View {
      ZStack {
        Color(uiColor: Self.background)
          .opacity(leaving ? 0 : 1)
        // 大きさは絵(LaunchMark.svg)の 140pt のまま使う。OS の起動画面は大きさを指定できないため、絵の側で決めている。
        Image("LaunchMark")
          // 迫る量は、うるさく感じない程度に控えめにする。薄くなる前に大きくなるよう、消える動きより先に進める。
          .scaleEffect(leaving && !reduceMotion ? 1.2 : 1)
          .animation(.easeOut(duration: Self.leaveDuration), value: leaving)
          .opacity(leaving ? 0 : 1)
      }
      .ignoresSafeArea()
      .allowsHitTesting(!leaving)
      .accessibilityHidden(true)
      .task {
        try? await Task.sleep(for: .seconds(Self.expansionDuration))
        if !Task.isCancelled { expanded = true }
      }
      .onChange(of: isReady && expanded) { _, canLeave in
        guard canLeave, !leaving else { return }
        withAnimation(.easeIn(duration: Self.leaveDuration)) { leaving = true } completion: { onFinished() }
      }
    }

    /// OS の起動画面は端末の外観で色を選ぶ。アプリの設定で外観を固定していても色が飛ばないよう、端末の側に揃える。
    private static var background: UIColor {
      let color = UIColor(named: "LaunchBackground") ?? .systemBlue
      return color.resolvedColor(with: UIScreen.main.traitCollection)
    }
  }
#endif

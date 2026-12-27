import SwiftUI

/// 裏返るカードの表と裏を重ねる(1 つ目が表、2 つ目が裏)。
///
/// 裏には表の高さを渡し、裏の側がそれに収まる文字の大きさを選べるようにする(ViewThatFits)。
/// 単に重ねる(ZStack)と裏は好きな高さを取り、訳の長い単語で表に大きな空きができるため。
/// いちばん小さい文字でも収まらない裏は切らず、カードを裏の高さまで伸ばす。
struct CardFaces: Layout {
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let front = subviews[0].sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
    let back = subviews[1].sizeThatFits(ProposedViewSize(width: proposal.width, height: front.height))
    // 同じ行の高いカードにそろえる高さ(一覧の LazyVGrid)を配られたら、そこまで伸びる。
    let row = proposal.height.flatMap { $0.isFinite ? $0 : nil } ?? 0
    return CGSize(width: proposal.width ?? front.width, height: max(front.height, back.height, row))
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    // 同じ行の高いカードにそろえて伸びた分は bounds に含まれる。裏はその高さで選び直すので、余裕があれば大きい文字になる。
    for subview in subviews {
      subview.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
  }
}

/// カードの片面(学習中のカードとクイズのカードで使う)。`progress` 0 で表、1 で裏が見える。90 度を越えた所で表と裏を入れ替える。
/// 途中の角度で入れ替えるため、毎フレーム計算し直せるよう Animatable にする。
struct CardFace: ViewModifier, Animatable {
  var progress: CGFloat
  let isBack: Bool
  /// 回すか。「視差効果を減らす」の人には回さず、ふわっと入れ替えるだけにする。
  let rotates: Bool

  var animatableData: CGFloat {
    get { progress }
    set { progress = newValue }
  }

  func body(content: Content) -> some View {
    let shown = isBack ? progress >= 0.5 : progress < 0.5
    content
      .rotation3DEffect(
        .degrees(rotates ? 180 * (isBack ? progress - 1 : progress) : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
      .opacity(rotates ? (shown ? 1 : 0) : (isBack ? progress : 1 - progress))
      .allowsHitTesting(shown)
      .accessibilityHidden(!shown)
  }
}

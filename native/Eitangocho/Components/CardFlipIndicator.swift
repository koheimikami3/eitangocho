import SwiftUI

/// 読み込み中の印。小さな単語カードが裏返り続ける(学習中のカードを裏返す動きと同じ。両 OS 共用)。
///
/// 時刻から角度を決める(`TimelineView`)。繰り返しのアニメーションにすると、出た瞬間に親のレイアウトが
/// 動いた分まで繰り返し動かし続け、位置がずれることがあるため。
struct CardFlipIndicator: View {
  @Environment(\.uiScale) private var px
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  /// 半回転にかける時間と、裏返ってから次に動くまでを合わせた長さ。
  private static let period = 0.95
  /// そのうち回っている割合。
  private static let turning = 0.62

  var body: some View {
    TimelineView(.animation) { context in
      let time = context.date.timeIntervalSinceReferenceDate / Self.period
      if reduceMotion {
        card(isBack: false).opacity(0.65 + 0.35 * cos(time * .pi))
      } else {
        // 0…1 が表 → 裏、1…2 が裏 → 表。
        let step = time.truncatingRemainder(dividingBy: 2)
        let turn = step.rounded(.down) + Self.ease(min(step.truncatingRemainder(dividingBy: 1) / Self.turning, 1))
        card(isBack: turn >= 0.5 && turn < 1.5)
          .rotation3DEffect(.degrees(turn * 180), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
      }
    }
    .rotationEffect(.degrees(-5))
    .frame(width: px(34), height: px(38))
    .accessibilityHidden(true)
  }

  private static func ease(_ value: Double) -> Double { value * value * (3 - 2 * value) }

  /// 表は塗りに白い線、裏は淡い地に色の線(裏返ったことが小さくても分かるように)。
  private func card(isBack: Bool) -> some View {
    let shape = RoundedRectangle(cornerRadius: px(6))
    let line = isBack ? palette.accent : Color.white
    return shape.fill(palette.surface)
      .frame(width: px(27), height: px(34))
      .overlay { shape.fill(isBack ? palette.accentSoft : palette.accent) }
      .overlay {
      VStack(alignment: .leading, spacing: px(4)) {
        Capsule().fill(line).frame(width: px(isBack ? 10 : 14), height: px(3))
        Capsule().fill(line.opacity(0.6)).frame(width: px(isBack ? 14 : 9), height: px(3))
      }
    }
  }
}

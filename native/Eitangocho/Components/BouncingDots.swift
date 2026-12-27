import SwiftUI

/// 行やボタンの中に置く小さな読み込み中の印。3 つの点が順に弾む(カードの形は小さいと潰れて見えないため。両 OS 共用)。
struct BouncingDots: View {
  let color: Color

  @Environment(\.uiScale) private var px
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    TimelineView(.animation) { context in
      let time = context.date.timeIntervalSinceReferenceDate
      HStack(spacing: px(3)) {
        ForEach(0..<3, id: \.self) { index in
          let wave = max(sin((time / 0.9 - Double(index) * 0.16) * 2 * .pi), 0)
          Circle()
            .fill(color)
            .frame(width: px(4), height: px(4))
            .opacity(0.45 + 0.55 * wave)
            .offset(y: reduceMotion ? 0 : px(-4 * wave))
        }
      }
    }
    .frame(width: px(18), height: px(16))
    .accessibilityHidden(true)
  }
}

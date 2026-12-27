import SwiftUI

/// アプリアイコンと同じ、重なった 2 枚のカードの印。絵は `shared/AppIcon.icon` の SVG をそのまま使う。
/// 2 枚とも同じ濃さで塗る(アイコンでは 2 枚とも白く、すき間で分かれている。後ろを薄くすると影のように見える)。
struct WordCardsMark: View {
  /// アイコンのキャンバスの一辺(カードはその中で 7 割ほどを占める)。
  let size: CGFloat
  let color: Color

  var body: some View {
    ZStack {
      Image("IconBackCard").resizable()
        .foregroundStyle(color)
      Image("IconFrontCard").resizable()
        .foregroundStyle(color)
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }
}

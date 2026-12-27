#if os(iOS)
  import SwiftUI

  /// 広告の案内(MobileTrackingPromptDialog)の絵。並んだ広告のうち、真ん中の 1 枚だけが前に出ている。
  ///
  /// 絵だけだと何のカードか伝わらないので、どれにも「広告」の札と、広告らしいボタンの形を付ける。
  /// 「許可」を押すよう促す飾り(ハート・チェックなど)は付けない(許可の前置きは審査で見られやすく、誘導と受け取られうるため)。
  struct MobileAdArt: View {
    @Environment(\.palette) private var palette

    var body: some View {
      HStack(spacing: -10) {
        card("car.fill", isFront: false).rotationEffect(.degrees(-5)).offset(y: 6)
        card("airplane", isFront: true).zIndex(1)
        card("tshirt.fill", isFront: false).rotationEffect(.degrees(5)).offset(y: 6)
      }
      .fixedSize()
    }

    private func card(_ systemImage: String, isFront: Bool) -> some View {
      VStack(alignment: .leading, spacing: 0) {
        Text(.adLabel)
          .font(.system(size: isFront ? 10 : 9, weight: .bold))
          .foregroundStyle(isFront ? AnyShapeStyle(.white) : AnyShapeStyle(palette.textAlpha(60)))
          .lineLimit(1)
          .fixedSize()
          .padding(.horizontal, 6)
          .padding(.vertical, 2)
          .background(RoundedRectangle(cornerRadius: 4).fill(isFront ? palette.accent : palette.textAlpha(10)))
        Image(systemName: systemImage)
          .font(.system(size: isFront ? 28 : 21))
          .foregroundStyle(isFront ? palette.accentOnSoft : palette.textAlpha(35))
          .frame(maxWidth: .infinity)
          .frame(height: isFront ? 42 : 32)
          .background(RoundedRectangle(cornerRadius: 6).fill(isFront ? palette.accentSoft : palette.textAlpha(6)))
          .padding(.top, 6)
        Capsule().fill(palette.textAlpha(18)).frame(width: isFront ? 62 : 46, height: 5).padding(.top, 7)
        Capsule()
          .fill(isFront ? palette.accent : palette.textAlpha(18))
          .frame(maxWidth: .infinity)
          .frame(height: isFront ? 13 : 10)
          .padding(.top, 7)
      }
      .padding(8)
      .frame(width: isFront ? 104 : 82)
      .modifier(RaisedArtSurface(radius: 11))
    }
  }
#endif

#if os(iOS)
  import SwiftUI

  /// iOS 版の空の画面で、単語の入れ方を選ぶタイル(アイコン + 短い名前)。2 枚を横に並べて 2 択に見せる。
  ///
  /// 見た目はクイズの入口の出題元のタイル(選んでいない方)と同じ面の色 + 影にする。塗りのボタンを縦に並べると
  /// 確認ダイアログのように見え、ほかの画面の「白いカードを選ぶ」作りから浮いたため(試作)。
  /// 違いは文字を読む前にアイコンで見せる(ペンと紙 = 自分で入力、リスト = まとまった単語)。
  struct MobileEmptyChoiceTile: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: AppDimensions.mobileCardRadius)
      MobilePressable(style: .card, action: action) {
        VStack(spacing: 10) {
          Image(systemName: systemImage)
            .font(.system(size: 24, weight: .medium))
            .foregroundStyle(palette.accent)
            .frame(height: 28)
          AppText(label, style: AppTextStyle(size: 14, weight: .w600))
            .foregroundStyle(palette.text)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
        .background(shape.fill(palette.surface))
        .appShadows(palette.elevation, in: shape, scale: 1)
      }
    }
  }
#endif

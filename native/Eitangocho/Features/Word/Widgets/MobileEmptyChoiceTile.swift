#if os(iOS)
  import SwiftUI

  /// iOS 版の空の画面で、単語の入れ方を選ぶ行(アイコン + 名前 + 一言の説明)。2 枚を縦に並べて 2 択に見せる。
  ///
  /// 見た目はクイズの入口のカードと同じ白い面・角丸 + 影にする。塗りのボタンを縦に並べると
  /// 確認ダイアログのように見え、ほかの画面の「白いカードを選ぶ」作りから浮いたため(試作)。
  /// 名前だけのタイルを横に並べていた頃は、押すと何ができるのかが伝わりにくかったので、説明を添えた。
  struct MobileEmptyChoiceTile: View {
    let systemImage: String
    let label: String
    let detail: String
    let action: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: 14)
      MobilePressable(style: .card, action: action) {
        HStack(spacing: 12) {
          SoftIconBox(size: 44) {
            Image(systemName: systemImage).font(.system(size: 20, weight: .semibold))
          }
          VStack(alignment: .leading, spacing: 3) {
            AppText(label, style: AppTextStyle(size: 15, weight: .w700))
              .foregroundStyle(palette.text)
            AppText(detail, style: AppTextStyle(size: 12, height: 1.4))
              .foregroundStyle(palette.textAlpha(65))
          }
          .multilineTextAlignment(.leading)
          .fixedSize(horizontal: false, vertical: true)
          .frame(maxWidth: .infinity, alignment: .leading)
          Image(systemName: "chevron.right")
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(palette.textAlpha(30))
            .accessibilityHidden(true)
        }
        .padding(14)
        .background(shape.fill(palette.surface))
        .appShadows(palette.elevation, in: shape, scale: 1)
      }
    }
  }
#endif

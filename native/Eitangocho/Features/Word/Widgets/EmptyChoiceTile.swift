import SwiftUI

/// 空の画面で、単語の入れ方を選ぶタイル(アイコン + 短い名前)。2 枚を横に並べて 2 択に見せる
/// (iOS の MobileEmptyChoiceTile の macOS 版)。
///
/// 見た目はクイズの入口の出題元のタイル(選んでいない方)と同じ面の色 + 影にし、ホバーで枠を薄く出して押せることを分からせる。
/// 違いは文字を読む前にアイコンで見せる(ペンと紙 = 自分で入力、リスト = まとまった単語)。
struct EmptyChoiceTile: View {
  let systemImage: String
  let label: String
  let action: () -> Void

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px
  @State private var isHovered = false

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: px(AppDimensions.mobileCardRadius))
    VStack(spacing: px(10)) {
      Image(systemName: systemImage)
        .font(.system(size: px(22), weight: .medium))
        .foregroundStyle(colors.accent)
        .frame(height: px(26))
      AppText(label, style: AppTextStyle(size: 13, weight: .w600))
        .foregroundStyle(colors.textPrimary)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
    .padding(.horizontal, px(12))
    .padding(.vertical, px(20))
    .frame(maxWidth: .infinity)
    .background(shape.fill(colors.surface))
    .overlay(shape.strokeBorder(isHovered ? colors.borderStrong : .clear, lineWidth: px(1)))
    .appShadows(colors.elevation, in: shape, scale: px.factor)
    .hoverTap($isHovered, in: shape, action: action)
    #if os(macOS)
      .pointerStyle(.link)
    #endif
    .accessibilityElement(children: .combine)
    .accessibilityAddTraits(.isButton)
  }
}

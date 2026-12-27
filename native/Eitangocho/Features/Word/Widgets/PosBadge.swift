import EitangochoData
import SwiftUI

/// macOS 版の品詞の表示(色の丸 + 品詞名)。品詞ごとに並べ、収まらない分は次の行に回す(iOS の MobilePosBadge と同じ見た目)。
/// 地は敷かない(色の丸と地が重なると、小さいわりに要素が多く、単語や訳より先に目に入るため)。
struct PosBadge: View {
  let partsOfSpeech: [PartOfSpeech]

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px

  var body: some View {
    FlowLayout(spacing: px(8), runSpacing: px(2)) {
      ForEach(partsOfSpeech.isEmpty ? [.other] : partsOfSpeech.inChipOrder, id: \.self) { pos in
        HStack(spacing: px(4)) {
          Circle().fill(pos.dotColor(isDark: colors.isDark)).frame(width: px(7), height: px(7))
          AppText(pos.label, style: AppTextStyle(size: 11, weight: .w600))
            .foregroundStyle(colors.textAlpha(65))
        }
        .padding(.vertical, px(2))
      }
    }
  }
}

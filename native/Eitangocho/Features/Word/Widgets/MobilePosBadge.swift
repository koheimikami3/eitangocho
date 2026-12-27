#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版の品詞の表示(色の丸 + 品詞名)。品詞ごとに並べ、収まらない分は次の行に回す。
  /// 地は敷かない(色の丸と地が重なると、小さいわりに要素が多く、単語や訳より先に目に入るため)。
  struct MobilePosBadge: View {
    let partsOfSpeech: [PartOfSpeech]

    @Environment(\.palette) private var palette

    var body: some View {
      FlowLayout(spacing: 8, runSpacing: 2) {
        ForEach(partsOfSpeech.isEmpty ? [.other] : partsOfSpeech.inChipOrder, id: \.self) { pos in
          HStack(spacing: 4) {
            Circle().fill(pos.dotColor(isDark: palette.isDark)).frame(width: 7, height: 7)
            AppText(pos.label, style: AppTextStyle(size: 10, weight: .w600))
              .foregroundStyle(palette.textAlpha(65))
          }
          .padding(.vertical, 2)
        }
      }
    }
  }
#endif

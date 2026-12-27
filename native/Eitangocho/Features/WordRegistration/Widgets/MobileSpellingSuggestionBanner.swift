#if os(iOS)
  import SwiftUI

  /// 辞書の注意と、綴りの誤りとみられる入力への正しい綴りの候補をまとめて出す帯(iOS の登録シート用)。
  ///
  /// 見た目は登録シートの警告の帯にそろえ、候補は押せるチップにする。押すとその語で自動入力をやり直す。
  /// 注意と候補は同じ原因(辞書に当たらない)の話なので、帯を 2 つ重ねず 1 つにまとめる。
  /// 注意が無く候補だけのときは、候補の行だけを出す。
  struct MobileSpellingSuggestionBanner: View {
    let message: String?
    let suggestions: [String]
    let onSelect: (String) -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: 12)
      VStack(alignment: .leading, spacing: 2) {
        if let message {
          AppText(message, style: AppTextStyle(size: 13, height: 1.5))
        }
        // 候補は白いチップにして押せると分かるようにし、押せる高さは 44pt を取る。並び切らなければ次の行へ回す。
        FlowLayout(spacing: 8, runSpacing: 0, centersInRow: true) {
          AppText(.noticeSpellingSuggestion, style: AppTextStyle(size: 13, height: 1.5))
          ForEach(suggestions, id: \.self) { suggestion in
            MobilePressable(action: { onSelect(suggestion) }) {
              AppText(suggestion, style: AppTextStyle(size: 14, weight: .w600))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(minHeight: 32)
                .background(Capsule().fill(palette.surface))
                .overlay(Capsule().strokeBorder(palette.warningBannerBorder, lineWidth: 1))
                .frame(minHeight: 44)
            }
          }
        }
      }
      .foregroundStyle(palette.warningBannerForeground)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, 14)
      // 候補の行は押せる高さの分だけ下に余白があるので、下は詰める。
      .padding(.top, message == nil ? 5 : 11)
      .padding(.bottom, 5)
      .background(shape.fill(palette.warningBannerBackground))
      .overlay(shape.strokeBorder(palette.warningBannerBorder, lineWidth: 1))
      .appShadows([AppShadow(color: Color(argb: 0x0F10_1828), blurRadius: 2, y: 1)], in: shape, scale: 1)
    }
  }
#endif

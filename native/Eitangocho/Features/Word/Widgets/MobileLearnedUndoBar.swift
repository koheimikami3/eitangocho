#if os(iOS)
  import SwiftUI

  /// 「覚えた」の直後に数秒だけ下に出す「元に戻す」の帯。
  ///
  /// 押し間違えるとカードが消え、全単語で探してチェックを外すしかないため。
  /// 共通のスナックバー(AppOverlay)は画面の下端の全幅に出てタブバーを隠し、押せるボタンも持たないので使わない。
  /// 一覧の上に浮くので、地と文字は今の外観と逆の配色にしてカードと見分ける。
  struct MobileLearnedUndoBar: View {
    let word: String
    let onUndo: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      let inverse = AppPalette(isDark: !palette.isDark, theme: palette.theme)
      HStack(spacing: 0) {
        AppText(String(localized: .learnedNotice(word)), style: AppTextStyle(size: 13, weight: .w500))
          .foregroundStyle(inverse.text)
          .lineLimit(1)
          .padding(.leading, 16)
        MobilePressable(style: .text, action: onUndo) {
          AppText(.undo, style: AppTextStyle(size: 13, weight: .w600))
            .foregroundStyle(inverse.accentOnSoft)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
        }
      }
      .background {
        let shape = RoundedRectangle(cornerRadius: 12)
        shape.fill(inverse.surface).appShadows(palette.elevation, in: shape, scale: 1)
      }
    }
  }
#endif

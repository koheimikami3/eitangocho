#if os(iOS)
  import SwiftUI

  /// iOS 版の単語セットの 1 行(レベル名 + 残りの語数 + 右端の ＋)。押すと次の語を足す。
  ///
  /// 作りは設定の行(MobileSettingsLinkRow)にそろえ、右端だけシェブロンを ＋ にする(押すと別の画面へ進むのではなく、
  /// その場で語が足されるため)。足し終えたレベルは押せなくし、＋ も出さない。
  struct MobileWordSetRow: View {
    let label: String
    /// まだ足していない語数。数え終わるまでは nil で、値を出さない。
    let remaining: Int?
    let action: () -> Void

    @Environment(\.palette) private var palette

    private var isDone: Bool { remaining == 0 }

    var body: some View {
      MobilePressable(style: .row, action: isDone ? nil : action) { pressed in
        HStack(spacing: 0) {
          AppText(label, style: AppTextStyle(size: 14))
            .foregroundStyle(isDone ? palette.textAlpha(40) : palette.text)
            .layoutPriority(1)
          Spacer(minLength: 12)
          if let remaining {
            AppText(
              remaining == 0 ? String(localized: .wordSetAllAdded) : String(localized: .wordSetRemaining(remaining)),
              style: AppTextStyle(size: 13)
            )
            .foregroundStyle(palette.textAlpha(40))
            .lineLimit(1)
          }
          if !isDone {
            Spacer().frame(width: 10)
            AppText("＋", style: AppTextStyle(size: 16, weight: .w600, height: 1))
              .foregroundStyle(palette.accent)
          }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(pressed ? palette.pressBackground : .clear)
      }
    }
  }
#endif

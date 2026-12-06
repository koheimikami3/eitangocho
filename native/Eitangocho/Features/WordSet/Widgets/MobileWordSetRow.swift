#if os(iOS)
  import SwiftUI

  /// iOS 版の単語セットの 1 行(レベル名 + どんな場面の単語か + 単語の例 + 右端の ›)。押すと次に入る語の一覧へ進む。
  ///
  /// 押してもすぐには足さず語の一覧へ進むので、右端は設定の行と同じシェブロンにする(足す語数は一覧の右上のボタンに出す)。
  /// 足し終えたレベルは押せなくし、シェブロンの代わりに「すべて追加済み」を出す。
  struct MobileWordSetRow: View {
    let label: String
    /// どんな場面の単語か(「毎日の会話で使う基本の単語」)。
    let detail: String
    /// 入っている単語の例(「time, good, want, home, love …」)。説明より一段薄くし、説明を先に読ませる。
    let examples: String
    /// まだ足していない語数。数え終わるまでは nil。
    let remaining: Int?
    let action: () -> Void

    @Environment(\.palette) private var palette

    private var isDone: Bool { remaining == 0 }

    var body: some View {
      MobilePressable(style: .row, action: isDone ? nil : action) { pressed in
        HStack(spacing: 12) {
          VStack(alignment: .leading, spacing: 3) {
            AppText(label, style: AppTextStyle(size: 14))
              .foregroundStyle(isDone ? palette.textAlpha(40) : palette.text)
            AppText(detail, style: AppTextStyle(size: 12))
              .foregroundStyle(palette.textAlpha(isDone ? 30 : 45))
            AppText(examples, style: AppTextStyle(size: 12))
              .foregroundStyle(palette.textAlpha(isDone ? 25 : 35))
              .lineLimit(1)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          if isDone {
            AppText(.wordSetAllAdded, style: AppTextStyle(size: 13))
              .foregroundStyle(palette.textAlpha(40))
              .lineLimit(1)
          } else {
            AppText("›", style: AppTextStyle(size: 16, height: 1))
              .foregroundStyle(palette.textAlpha(30))
          }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(pressed ? palette.pressBackground : .clear)
      }
    }
  }
#endif

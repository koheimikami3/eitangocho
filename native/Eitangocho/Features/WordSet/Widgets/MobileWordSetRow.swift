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
      let level = WordSetLevelLabel(label)
      MobilePressable(style: .row, action: isDone ? nil : action) { pressed in
        HStack(spacing: 12) {
          SoftIconBox(size: 42) {
            Text(verbatim: level.code).font(.system(size: 15, weight: .bold))
          }
          .opacity(isDone ? 0.55 : 1)
          VStack(alignment: .leading, spacing: 3) {
            AppText(level.name, style: AppTextStyle(size: 15, weight: .w700))
              // 左の四角は飾りとして読み上げから外しているので、記号は見出しと一緒に伝える。
              .accessibilityLabel(Text(verbatim: label))
              .foregroundStyle(isDone ? palette.textAlpha(60) : palette.text)
            AppText(detail, style: AppTextStyle(size: 12))
              .foregroundStyle(palette.textAlpha(isDone ? 55 : 70))
            AppText(examples, style: AppTextStyle(size: 12))
              .foregroundStyle(palette.textAlpha(isDone ? 55 : 60))
              .lineLimit(1)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          if isDone {
            AppText(.wordSetAllAdded, style: AppTextStyle(size: 13))
              .foregroundStyle(palette.textAlpha(60))
              .lineLimit(1)
          } else {
            Image(systemName: "chevron.right")
              .font(.system(size: 11, weight: .bold))
              .foregroundStyle(palette.textAlpha(30))
              .accessibilityHidden(true)
          }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(pressed ? palette.pressBackground : .clear)
      }
    }
  }
#endif

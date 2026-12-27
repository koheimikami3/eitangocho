#if os(macOS)
  import SwiftUI

  /// macOS 版の単語セットの 1 行(レベル名 + どんな場面の単語か + 単語の例 + 右端の ›)。押すと次に入る語の一覧へ進む。
  ///
  /// iOS の MobileWordSetRow と同じ決まり(足し終えたレベルは押せなくし、シェブロンの代わりに「すべて追加済み」を出す)。
  /// ホバーの地は設定のリンクの行(SettingsLinkRow)と同じ。
  struct WordSetRow: View {
    let label: String
    /// どんな場面の単語か(「毎日の会話で使う基本の単語」)。
    let detail: String
    /// 入っている単語の例(「time, good, want, home, love …」)。説明より一段薄くし、説明を先に読ませる。
    let examples: String
    /// まだ足していない語数。数え終わるまでは nil。
    let remaining: Int?
    let action: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    private var isDone: Bool { remaining == 0 }

    var body: some View {
      let level = WordSetLevelLabel(label)
      HStack(spacing: px(12)) {
        SoftIconBox(size: 38) {
          Text(verbatim: level.code).font(.system(size: px(14), weight: .bold))
        }
        .opacity(isDone ? 0.55 : 1)
        VStack(alignment: .leading, spacing: px(3)) {
          AppText(level.name, style: AppTextStyle(size: 14, weight: .w700))
            // 左の四角は飾りとして読み上げから外しているので、記号は見出しと一緒に伝える。
            .accessibilityLabel(Text(verbatim: label))
            .foregroundStyle(isDone ? colors.textDisabled : colors.textPrimary)
          AppText(detail, style: AppTextStyle(size: 12))
            .foregroundStyle(isDone ? colors.textDisabled : colors.textSecondary)
          AppText(examples, style: AppTextStyle(size: 12))
            .foregroundStyle(isDone ? colors.textDisabled : colors.textSecondary)
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        if isDone {
          AppText(.wordSetAllAdded, style: AppTextStyle(size: 12))
            .foregroundStyle(colors.textDisabled)
            .lineLimit(1)
        } else {
          SettingsChevron()
        }
      }
      .padding(px(SettingsRowStyle.padding))
      .background(isHovered && !isDone ? colors.rowHoverBackground : .clear)
      .hoverTap($isHovered, in: Rectangle()) { if !isDone { action() } }
      .pointerStyle(isDone ? .default : .link)
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(isDone ? [] : .isButton)
    }
  }
#endif

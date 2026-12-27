import SwiftUI

/// 学習中 0 件の空の状態。案内文 + 登録への導線(Flutter 版の LearningEmptyState)。
/// 登録が 0 語のときのクイズの入口でも、案内文を替えて使う(iOS の MobileLearningEmptyState と同じ)。
///
/// `onAddWordSet` を渡すと、「自分で登録」と「単語セットから」のタイルを横に並べ、どちらで始めるかの 2 択に見せる
/// (iOS と同じ。EmptyChoiceTile)。
struct LearningEmptyState: View {
  var message: LocalizedStringResource = .learningEmpty
  /// 出している画面(タイルを押したときの計測の screen)。
  var screen: MainView = .learning
  let onRegister: () -> Void
  /// 単語セットのダイアログを開く。nil なら出さない(辞書が訳を持たない言語・検索中)。
  var onAddWordSet: (() -> Void)?

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px
  @Environment(\.analytics) private var analytics

  var body: some View {
    VStack(spacing: 0) {
      WordCardTrio()
        .padding(.bottom, px(30))
      AppText(message, style: AppTextStyle(size: 14, height: 1.7))
        .foregroundStyle(colors.textSecondary)
        .multilineTextAlignment(.center)
      Spacer().frame(height: px(14))
      if let onAddWordSet {
        HStack(spacing: px(12)) {
          EmptyChoiceTile(systemImage: "square.and.pencil", label: String(localized: .addWordYourself)) {
            analytics.logEmptyStateChoice(.register, screen: screen)
            onRegister()
          }
          EmptyChoiceTile(systemImage: "list.bullet.rectangle", label: String(localized: .wordSetFrom)) {
            analytics.logEmptyStateChoice(.wordSet, screen: screen)
            onAddWordSet()
          }
        }
        .frame(maxWidth: px(320))
      } else {
        AppFilledButton(label: String(localized: .addWord), fontSize: 13, action: onRegister)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}

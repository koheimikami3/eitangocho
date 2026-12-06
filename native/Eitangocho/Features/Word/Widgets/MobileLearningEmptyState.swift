#if os(iOS)
  import SwiftUI

  /// iOS 版の学習中 0 件の空の状態(Flutter 版の MobileLearningEmptyState)。案内文 + 登録のボタン。
  /// 登録が 0 語のときのクイズの入口でも、案内文を替えて使う。
  ///
  /// `onAddWordSet` を渡すと、「自分で登録」と「単語セットから」のタイルを横に並べ、どちらで始めるかの 2 択に見せる
  /// (文字だけのリンクだとおまけに見え、「単語を登録」と何が違うのか分かりにくかったため。MobileEmptyChoiceTile)。
  ///
  /// macOS 版と分けるのは登録の導線が違うため。iOS に登録の画面は無く、ヘッダの ＋ と同じくシートで開く。
  struct MobileLearningEmptyState: View {
    var message: LocalizedStringResource = .learningEmpty
    /// 出している画面(タイルを押したときの計測の screen)。
    var screen: MainView = .learning
    let onRegister: () -> Void
    /// 単語セットのシートを開く。nil なら出さない(辞書が訳を持たない言語・検索中)。
    var onAddWordSet: (() -> Void)?

    @Environment(\.palette) private var palette
    @Environment(\.analytics) private var analytics

    var body: some View {
      VStack(spacing: 16) {
        AppText(message, style: AppTextStyle(size: 14, height: 1.7))
          .foregroundStyle(palette.textAlpha(45))
          .multilineTextAlignment(.center)
        if let onAddWordSet {
          HStack(spacing: 12) {
            MobileEmptyChoiceTile(systemImage: "square.and.pencil", label: String(localized: .addWordYourself)) {
              analytics.logEmptyStateChoice(.register, screen: screen)
              onRegister()
            }
            MobileEmptyChoiceTile(systemImage: "list.bullet.rectangle", label: String(localized: .wordSetFrom)) {
              analytics.logEmptyStateChoice(.wordSet, screen: screen)
              onAddWordSet()
            }
          }
          .frame(maxWidth: 320)
          .padding(.horizontal, 24)
        } else {
          MobileFilledButton(
            label: String(localized: .addWord), fontSize: 14,
            padding: EdgeInsets(top: 12, leading: 24, bottom: 12, trailing: 24), cornerRadius: 11, action: onRegister)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }
#endif

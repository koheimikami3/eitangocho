#if os(iOS)
  import SwiftUI

  /// iOS 版の学習中 0 件の空の状態(Flutter 版の MobileLearningEmptyState)。案内文 + 「単語を登録」。
  /// 登録が 0 語のときのクイズの入口でも、案内文を替えて使う。
  /// `onAddWordSet` を渡すと、その下に「単語セットから追加」を文字だけのリンクで出す
  /// (主の操作は自分の単語の登録のままにし、並べても目立ちすぎないようにする)。
  ///
  /// macOS 版と分けるのは登録の導線が違うため。iOS に登録の画面は無く、ヘッダの ＋ と同じくシートで開く。
  struct MobileLearningEmptyState: View {
    var message: LocalizedStringResource = .learningEmpty
    let onRegister: () -> Void
    /// 単語セットのシートを開く。nil なら出さない(辞書が訳を持たない言語・検索中)。
    var onAddWordSet: (() -> Void)?

    @Environment(\.palette) private var palette

    var body: some View {
      VStack(spacing: 16) {
        AppText(message, style: AppTextStyle(size: 14, height: 1.7))
          .foregroundStyle(palette.textAlpha(45))
          .multilineTextAlignment(.center)
        MobileFilledButton(
          label: String(localized: .addWord), fontSize: 14,
          padding: EdgeInsets(top: 12, leading: 24, bottom: 12, trailing: 24), cornerRadius: 11, action: onRegister)
        if let onAddWordSet {
          MobilePressable(style: .text, action: onAddWordSet) { _ in
            AppText(.wordSetAdd, style: AppTextStyle(size: 14, weight: .w600))
              .foregroundStyle(palette.accent)
              .padding(.horizontal, 12)
              .padding(.vertical, 8)
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }
#endif

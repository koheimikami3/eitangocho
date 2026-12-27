#if os(iOS)
  import SwiftUI

  /// iOS 版の学習中 0 件の空の状態。カードの絵 + 見出し + 登録の導線。登録が 0 語のときのクイズの入口でも使う。
  /// 説明の文は添えない(見出しと選択肢で足りるため)。
  ///
  /// `onAddWordSet` を渡すと、「自分で登録」と「単語セットから」の行を縦に並べ、どちらで始めるかの 2 択に見せる
  /// (文字だけのリンクだとおまけに見え、「単語を登録」と何が違うのか分かりにくかったため。MobileEmptyChoiceTile)。
  ///
  /// macOS 版と分けるのは登録の導線が違うため。iOS に登録の画面は無く、ヘッダの ＋ と同じくシートで開く。
  struct MobileLearningEmptyState: View {
    var title: LocalizedStringResource = .emptyNoWordsTitle
    /// 出している画面(タイルを押したときの計測の screen)。
    var screen: MainView = .learning
    let onRegister: () -> Void
    /// 単語セットのシートを開く。nil なら出さない(辞書が訳を持たない言語・検索中)。
    var onAddWordSet: (() -> Void)?

    @Environment(\.palette) private var palette
    @Environment(\.analytics) private var analytics

    var body: some View {
      VStack(spacing: 0) {
        WordCardTrio()
          .padding(.bottom, 30)
        AppText(title, style: AppTextStyle(size: 18, weight: .w700))
          .foregroundStyle(palette.text)
          .multilineTextAlignment(.center)
          .padding(.horizontal, 24)
        if let onAddWordSet {
          VStack(spacing: 12) {
            MobileEmptyChoiceTile(
              systemImage: "square.and.pencil", label: String(localized: .addWordYourself),
              detail: String(localized: .addWordYourselfDetail)
            ) {
              analytics.logEmptyStateChoice(.register, screen: screen)
              onRegister()
            }
            MobileEmptyChoiceTile(
              systemImage: "list.bullet.rectangle", label: String(localized: .wordSetFrom),
              detail: String(localized: .wordSetFromDetail)
            ) {
              analytics.logEmptyStateChoice(.wordSet, screen: screen)
              onAddWordSet()
            }
          }
          .frame(maxWidth: 360)
          .padding(.horizontal, 24)
          .padding(.top, 20)
        } else {
          MobileFilledButton(
            label: String(localized: .addWord), fontSize: 14,
            padding: EdgeInsets(top: 12, leading: 24, bottom: 12, trailing: 24), action: onRegister)
            .padding(.top, 20)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }
#endif

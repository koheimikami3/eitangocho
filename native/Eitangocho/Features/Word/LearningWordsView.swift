import EitangochoData
import SwiftUI

/// 学習中(未学習)の単語のカードの格子(Flutter 版の LearningWordsView)。
struct LearningWordsView: View {
  let store: WordStore
  let shell: MainShellModel
  let settings: SettingsStore
  /// 0 語の画面の「単語セットから」。nil なら出さない(辞書が訳を持たない言語)。
  var onAddWordSet: (() -> Void)?

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px
  @Environment(\.appOverlay) private var overlay

  var body: some View {
    let words = WordListing.filteredLearning(store.words, query: shell.searchQuery)
    if !store.isLoaded {
      CircularProgress(color: colors.accent)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    } else if words.isEmpty {
      // 検索で見つからないだけのときは単語セットの 2 択を出さない(探しに来た人には目的がずれるため。iOS と同じ)。
      let searching = !shell.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      LearningEmptyState(
        onRegister: { shell.selectView(.registration) }, onAddWordSet: searching ? nil : onAddWordSet)
    } else {
      ScrollView {
        CardGrid(minWidth: px(AppDimensions.cardMinWidth), gap: px(AppDimensions.gridGap)) {
          ForEach(words) { word in
            // id で同じカードを保つので、検索や削除での組み直しでは既存のカードは再び出現しない
            // (新しいカードと画面に戻ったときだけ出現のアニメーションが再生される)。
            card(word).modifier(CardIn())
          }
        }
        .padding(px(AppDimensions.contentPadding))
      }
    }
  }

  private func card(_ word: Word) -> some View {
    let language = settings.translationLanguage
    // 設定 showIpa はカードの IPA の表示だけに効く(表は常に出す)。
    return WordCard(
      word: word,
      showIpa: settings.showIpa,
      meaningLabel: String(localized: language.showMeaningLabel),
      onToggleLearned: { value in Task { await store.setLearned(word, value) } },
      onTap: { EditWordDialog.present(word, store: store, language: language, overlay: overlay) },
      onContextMenu: { position in
        WordContextMenu.show(
          at: position, word: word, store: store, language: language, screen: .learning, overlay: overlay,
          colors: colors)
      }
    )
  }
}

import EitangochoData
import SwiftUI

/// 全単語の表(Flutter 版の AllWordsView)。
///
/// 画面が表の最小幅より狭いときは横にスクロールさせる(表示倍率を上げた状態で
/// ウィンドウを狭めても列がはみ出さない)。
struct AllWordsView: View {
  let store: WordStore
  let shell: MainShellModel
  let settings: SettingsStore

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px
  @Environment(\.appOverlay) private var overlay

  var body: some View {
    let groupId = store.liveGroupFilter(shell.groupFilter)
    let words = WordListing.filteredAll(
      store.words, query: shell.searchQuery, order: settings.wordSortOrder, groupId: groupId)
    let language = settings.translationLanguage
    GeometryReader { geometry in
      // 列幅は素の値で決める(倍率を掛ける前の幅に直す)。
      let tableWidth = max(geometry.size.width / px.factor, AppDimensions.tableMinWidth)
      let columns = WordTableColumns(tableWidth: tableWidth)
      ScrollView(.horizontal) {
        VStack(spacing: 0) {
          WordTableHeader(columns: columns, meaningLabel: String(localized: language.meaningColumnLabel))
          ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
              ForEach(words) { word in
                WordTableRow(
                  word: word,
                  columns: columns,
                  showCorrectCount: settings.wordSortOrder.group == .correctCount,
                  onToggleLearned: { value in Task { await store.setLearned(word, value) } },
                  onToggleBookmark: { value in Task { await store.setBookmarked(word, value, screen: .allWords) } },
                  onTap: { EditWordDialog.present(word, store: store, language: language, overlay: overlay) },
                  onContextMenu: { position in
                    WordContextMenu.show(
                      at: position, word: word, store: store, language: language, screen: .allWords,
                      overlay: overlay, colors: colors)
                  })
              }
            }
            // グループで絞っていて 1 語も入っていなければ、そう伝える(単語が無いのではないため)。
            // 入っていても検索で 0 語になったときは、この案内は出さない。
            if words.isEmpty, let groupId, !store.words.isEmpty, WordListing.inGroup(store.words, groupId).isEmpty {
              AppText(
                groupId == WordGroup.bookmarkID ? .noBookmarksYet : .noWordsInGroupYet,
                style: AppTextStyle(size: 13, height: 1.6))
                .foregroundStyle(colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, px(48))
                .frame(maxWidth: .infinity)
            }
          }
        }
        .frame(width: px(tableWidth), height: geometry.size.height)
      }
      .scrollDisabled(geometry.size.width / px.factor >= AppDimensions.tableMinWidth)
    }
  }
}

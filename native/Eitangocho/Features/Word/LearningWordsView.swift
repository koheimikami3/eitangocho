#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版の学習中(未学習)単語のカード。幅に合わせて列を増やし、同じ行の高さをそろえる。
  struct LearningWordsView: View {
    let store: WordStore
    let shell: MainShellModel
    let settings: SettingsStore
    /// 単語セットのダイアログを開く。nil なら空の画面に出さない(辞書が訳を持たない言語)。
    var onAddWordSet: (() -> Void)?

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.appOverlay) private var overlay
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @State private var learned = LearnedFlow()

    private var searching: Bool { !shell.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
      // 最後の 1 語を「覚えた」にして空の画面に変わっても残るよう、一覧の外側に重ねる。
      content
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) {
          if let undoable = learned.undoable {
            LearnedUndoBar(word: undoable.word.word) { learned.undo(undoable.word, store: store) }
              .id(undoable.id)
              .padding(px(20))
              .transition(reduceMotion ? .opacity : .offset(y: px(16)).combined(with: .opacity))
          }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.25), value: learned.undoable)
    }

    @ViewBuilder
    private var content: some View {
      let words = WordListing.filteredLearning(store.words, query: shell.searchQuery, keeping: learned.heldIDs)
      if !store.isLoaded {
        CardFlipIndicator()
      } else if words.isEmpty {
        if searching {
          // 探しに来た人には登録の案内は目的がずれるので、見つからないことだけを伝える(iOS と同じ)。
          AppText(.searchNoMatch, style: AppTextStyle(size: 14, height: 1.6))
            .foregroundStyle(colors.textSecondary)
        } else {
          LearningEmptyState(onRegister: { shell.selectView(.registration) }, onAddWordSet: onAddWordSet)
        }
      } else {
        ScrollView {
          // 幅に収まる最大の列数で並べる(CSS の repeat(auto-fill, minmax(260px, 1fr)) 相当)。
          // 見えている分だけ組み立てる(全部組み立てると、学習中が千語を超える人の起動が 1 秒近く止まる。iOS と同じ)。
          LazyVGrid(
            columns: [
              GridItem(
                .adaptive(minimum: px(AppDimensions.cardMinWidth)), spacing: px(AppDimensions.gridGap), alignment: .top)
            ],
            spacing: px(AppDimensions.gridGap)
          ) {
            ForEach(words) { word in
              // id で同じカードを保つので、検索や削除での組み直しでも裏返した状態が残る。
              card(word)
                // 裏返しても下のカードが動かないよう、行ごとに高さをそろえる。
                .frame(maxHeight: .infinity, alignment: .top)
                // 左へ傾けながら払って消す。iPhone と違い画面の外まで距離があるので、途中で薄くして消す。
                .rotationEffect(.degrees(isFlying(word) && !reduceMotion ? -6 : 0), anchor: .bottom)
                .offset(x: isFlying(word) && !reduceMotion ? px(-140) : 0)
                .opacity(isFlying(word) ? 0 : 1)
                .zIndex(learned.checkedIDs.contains(word.id) ? 1 : 0)
            }
          }
          // 払ったカードの後を滑らかに詰める。検索では絞り込むたびに動いて落ち着かないので付けない。
          .animation(searching || reduceMotion ? nil : .smooth(duration: 0.3), value: words.map(\.id))
          .padding(px(AppDimensions.contentPadding))
        }
      }
    }

    private func isFlying(_ word: Word) -> Bool { learned.flyingIDs.contains(word.id) }

    private func card(_ word: Word) -> some View {
      let language = settings.translationLanguage
      // 設定 showIpa はカードの IPA の表示だけに効く(表は常に出す)。
      return WordCard(
        word: word,
        showIpa: settings.showIpa,
        checked: learned.checkedIDs.contains(word.id),
        onLearned: { learned.learn(word, store: store, voiceOver: voiceOverEnabled) },
        onEdit: { EditWordDialog.present(word, store: store, language: language, overlay: overlay) },
        onFlip: { store.cardFlipped() },
        onContextMenu: { position in
          WordContextMenu.show(
            at: position, word: word, store: store, language: language, screen: .learning, overlay: overlay,
            colors: colors)
        }
      )
    }
  }
#endif

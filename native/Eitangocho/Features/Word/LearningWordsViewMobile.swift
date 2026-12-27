#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版の学習中(未学習)単語のカード(Flutter 版の LearningWordsViewMobile)。1 列 / 2 列は設定で選ぶ。
  struct LearningWordsViewMobile: View {
    let store: WordStore
    let shell: MainShellModel
    let settings: SettingsStore
    /// 登録したばかりの見出し語。そのカードを左から一覧へ入れ、振動させる(MobileCardArrival)。
    var celebratedWord: String?
    let onEdit: (Word) -> Void
    let onRegister: () -> Void
    /// 単語セットのシートを開く。nil なら空の画面に出さない(辞書が訳を持たない言語)。
    var onAddWordSet: (() -> Void)?

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var learned = LearnedFlow()
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    /// 一覧の一番上(余白を含む)へ戻すときの目印。
    private static let topID = "learningTop"

    var body: some View {
      // 最後の 1 語を「覚えた」にして空の画面に変わっても残るよう、一覧の外側に重ねる。
      content
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottomLeading) { undoBar }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.25), value: learned.undoable)
    }

    @ViewBuilder
    private var undoBar: some View {
      if let undoable = learned.undoable {
        MobileLearnedUndoBar(word: undoable.word.word) { learned.undo(undoable.word, store: store) }
          .id(undoable.id)
          .padding(.leading, AppDimensions.mobilePadding)
          // 右の ＋ に重ならないよう、＋ と両側の間隔の分を空ける。
          .padding(.trailing, MobileAddButton.clearance + 12)
          // 一覧の下に空けた ＋ の分の余白まで下ろし、＋ と縦の中心を揃える。
          .padding(.bottom, (MobileAddButton.size - 44) / 2 + 16 - MobileAddButton.clearance)
          .transition(reduceMotion ? .opacity : .offset(y: 16).combined(with: .opacity))
      }
    }

    @ViewBuilder
    private var content: some View {
      let words = WordListing.filteredLearning(store.words, query: shell.searchQuery, keeping: learned.heldIDs)
      if !store.isLoaded {
        MobileLoadingIndicator()
      } else if words.isEmpty {
        if shell.isSearchOpen {
          // 検索欄を開いている間は登録の案内を出さない(探しに来た人には目的がずれ、キーボードでタイルも隠れかけるため)。
          // 何も打っていない間は何も出さず、打って見つからないときだけ 1 行で伝える
          // (「学習中の単語はありません」だと、単語があっても一致しないだけのときに事実と合わない)。
          let query = shell.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
          AppText(query.isEmpty ? "" : String(localized: .searchNoMatch), style: AppTextStyle(size: 14, height: 1.6))
            .foregroundStyle(palette.textAlpha(60))
            .multilineTextAlignment(.center)
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
          // すべて「覚えた」にした人には「まだありません」が事実と合わないので、見出しを替える。
          MobileLearningEmptyState(
            title: store.words.isEmpty ? .emptyNoWordsTitle : .emptyLearningTitle,
            onRegister: onRegister, onAddWordSet: onAddWordSet)
        }
      } else {
        let columns = settings.cardLayout.columns
        ScrollViewReader { proxy in
          ScrollView {
            // 説明文は置かない(iOS は画面が狭く、操作もチェックとタップだけで自明なため)。
            // 見えている分だけ組み立てる(全部組み立てると、学習中が千語を超える人の起動が 1 秒以上止まる)。
            LazyVGrid(
              columns: Array(
                repeating: GridItem(.flexible(), spacing: AppDimensions.mobileGridGap, alignment: .top), count: columns),
              spacing: AppDimensions.mobileGridGap
            ) {
              ForEach(words) { word in
                // id で同じカードを保つので、検索や削除での組み直しでは裏返した状態が残り、再び出現しない。
                MobileWordCard(
                  word: word, showIpa: settings.showIpa, singleColumn: columns == 1,
                  checked: learned.checkedIDs.contains(word.id),
                  onLearned: { learned.learn(word, store: store, voiceOver: voiceOverEnabled) },
                  onEdit: { onEdit(word) },
                  onFlip: { store.cardFlipped() }
                )
                // 裏返しても下のカードが動かないよう、行ごとに高さをそろえる。
                .frame(maxHeight: .infinity, alignment: .top)
                // 登録したカードにだけ付ける(全部に付けると、スクロールで見えるたびにふわっと出て落ち着かない)。
                .modifier(CardIn(animates: word.word == celebratedWord))
                .modifier(MobileCardArrival(active: word.word == celebratedWord))
                // クイズでカードを払う動きに合わせ、傾きながら左へ飛ばす。
                .rotationEffect(.degrees(learned.flyingIDs.contains(word.id) && !reduceMotion ? -10 : 0), anchor: .bottom)
                .offset(x: learned.flyingIDs.contains(word.id) && !reduceMotion ? -480 : 0)
                .opacity(learned.flyingIDs.contains(word.id) && reduceMotion ? 0 : 1)
                // 飛ぶカードと入ってくるカードが、隣のカードの裏に隠れないよう前に出す。
                .zIndex(learned.checkedIDs.contains(word.id) || word.word == celebratedWord ? 1 : 0)
                .id(word.id)
              }
            }
            // 払ったカードの後を滑らかに詰める。検索では絞り込むたびに動いて落ち着かないので付けない。
            .animation(shell.isSearchOpen || reduceMotion ? nil : .smooth(duration: 0.3), value: words.map(\.id))
            .padding(AppDimensions.mobilePadding)
            // 先頭へ戻すときの目印。余白ごと付けるので、上の余白まで含めた一番上に戻る。
            .id(Self.topID)
          }
          // 新しいカードは先頭に入るので、下までスクロールしていても演出が見えるよう先頭へ戻す
          // (シートの裏で戻すので、動きは見せない)。
          .onChange(of: celebratedWord) { _, word in
            if word != nil { proxy.scrollTo(Self.topID, anchor: .top) }
          }
          .sensoryFeedback(.impact(weight: .light), trigger: learned.checkedIDs.count) { old, new in new > old }
        }
      }
    }
  }
#endif

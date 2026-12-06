#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版の学習中(未学習)単語のカード(Flutter 版の LearningWordsViewMobile)。1 列 / 2 列は設定で選ぶ。
  struct LearningWordsViewMobile: View {
    let store: WordStore
    let shell: MainShellModel
    let settings: SettingsStore
    /// 登録したばかりの見出し語。そのカードを弾ませてまわりへ短い線を飛ばし、振動させる(MobileCardPop)。
    var celebratedWord: String?
    let onEdit: (Word) -> Void
    let onRegister: () -> Void
    /// 単語セットのシートを開く。nil なら空の画面に出さない(辞書が訳を持たない言語)。
    var onAddWordSet: (() -> Void)?

    @Environment(\.palette) private var palette

    /// 一覧の一番上(余白を含む)へ戻すときの目印。
    private static let topID = "learningTop"

    var body: some View {
      let words = WordListing.filteredLearning(store.words, query: shell.searchQuery)
      if !store.isLoaded {
        MobileLoadingIndicator()
      } else if words.isEmpty {
        if shell.isSearchOpen {
          // 検索欄を開いている間は登録の案内を出さない(探しに来た人には目的がずれ、キーボードでタイルも隠れかけるため)。
          // 何も打っていない間は何も出さず、打って見つからないときだけ 1 行で伝える
          // (「学習中の単語はありません」だと、単語があっても一致しないだけのときに事実と合わない)。
          let query = shell.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
          AppText(query.isEmpty ? "" : String(localized: .searchNoMatch), style: AppTextStyle(size: 14, height: 1.6))
            .foregroundStyle(palette.textAlpha(45))
            .multilineTextAlignment(.center)
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
          MobileLearningEmptyState(onRegister: onRegister, onAddWordSet: onAddWordSet)
        }
      } else {
        let columns = settings.cardLayout.columns
        ScrollViewReader { proxy in
          ScrollView {
            // 説明文は置かない(iOS は画面が狭く、操作もチェックとタップだけで自明なため)。
            // 高さは内容なりにして行ごとに上で揃える(デザインの grid の align-items:start。Flutter 版は Wrap)。
            CardGrid(gap: AppDimensions.mobileGridGap, columns: columns) {
              ForEach(words) { word in
                // id で同じカードを保つので、検索や削除での組み直しでは訳の表示の状態が残り、再び出現しない。
                MobileWordCard(
                  word: word, showIpa: settings.showIpa, singleColumn: columns == 1,
                  onToggleLearned: { value in Task { await store.setLearned(word, value) } },
                  onTap: { onEdit(word) }
                )
                .modifier(CardIn())
                .modifier(MobileCardPop(active: word.word == celebratedWord))
                .id(word.id)
              }
            }
            .padding(AppDimensions.mobilePadding)
            // 先頭へ戻すときの目印。余白ごと付けるので、上の余白まで含めた一番上に戻る。
            .id(Self.topID)
          }
          // 新しいカードは先頭に入るので、下までスクロールしていても演出が見えるよう先頭へ戻す
          // (シートの裏で戻すので、動きは見せない)。
          .onChange(of: celebratedWord) { _, word in
            if word != nil { proxy.scrollTo(Self.topID, anchor: .top) }
          }
        }
      }
    }
  }
#endif

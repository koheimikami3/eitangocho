#if os(iOS)
  import SwiftUI

  /// iOS 版のヘッダ(Flutter 版の MobileHeader)。ビュー名・件数・🔍・⚙・検索欄・全単語の並び替えの行。
  ///
  /// 🔍 は学習中 / 全単語のときだけ出す(＋ は右下に浮かせる。MobileAddButton)。⚙(設定を開く)はどのタブでも出す(試作)。検索欄は 🔍 で開き、検索語がある間は開いたまま(MainShellModel)。
  /// 下端は線ではなく影で区切る。影はコンテンツの上に落ちるので、シェルがヘッダを前面に置く。
  struct MobileHeader: View {
    let shell: MainShellModel
    let settings: SettingsStore
    let words: WordStore
    let onSettings: () -> Void
    /// 絞り込みのメニューの「グループを編集…」。
    let onEditGroups: () -> Void

    @Environment(\.palette) private var palette
    /// 🔍 の丸と検索欄のガラスを結ぶ(形を変えるアニメーション)。
    @Namespace private var glassNamespace

    private static var titleFontSize: CGFloat { 20 }
    private static var countFontSize: CGFloat { 12 }

    var body: some View {
      let view = shell.view
      let showSearchAndAdd = view == .learning || view == .allWords
      VStack(alignment: .leading, spacing: 0) {
        titleRow(view, showSearchAndAdd: showSearchAndAdd)
          .frame(minHeight: 44)
        if view == .allWords {
          // 並び替えは全単語だけ(学習中は登録順のカード表示のまま)。
          // 右上の 🔍・＋ は 44pt の丸で、Flutter 版の「＋ 登録」の文字のボタンより背が高い。
          // 4pt だと並び替えのボタンと上下に接して見えるので 12pt 空ける。
          sortRow
            .padding(.top, 12)
            .padding(.bottom, 10)
        } else {
          Spacer().frame(height: 8)
        }
      }
      .padding(EdgeInsets(top: 6, leading: AppDimensions.mobilePadding, bottom: 0, trailing: AppDimensions.mobilePadding))
      .background {
        Rectangle()
          .fill(palette.surface)
          .appShadows(palette.headerShadow, in: Rectangle(), scale: 1)
          .ignoresSafeArea(edges: .top)
      }
    }

    /// タイトル・件数と 🔍・＋ の行。検索欄を開いている間は、行ごと検索欄と ✕ に置き換える
    /// (行を増やさず、一覧を下にずらさないため。どの一覧かは下のタブで分かる)。
    /// iOS 26 以降は行全体を 1 つの GlassEffectContainer に入れ、🔍 の丸が検索欄へ形を変えて伸びるようにする。
    @ViewBuilder
    private func titleRow(_ view: MainView, showSearchAndAdd: Bool) -> some View {
      if #available(iOS 26, *) {
        GlassEffectContainer(spacing: MobileHeaderButtons.spacing) {
          titleRowContent(view, showSearchAndAdd: showSearchAndAdd)
        }
      } else {
        titleRowContent(view, showSearchAndAdd: showSearchAndAdd)
      }
    }

    @ViewBuilder
    private func titleRowContent(_ view: MainView, showSearchAndAdd: Bool) -> some View {
      if showSearchAndAdd && shell.isSearchOpen {
        MobileSearchField(shell: shell, namespace: glassNamespace, resultCount: searchResultCount(view))
      } else {
        HStack(spacing: 8) {
          // 件数はタイトルとベースラインで揃える(上下中央だと小さい件数がタイトルの中ほどに浮く)。
          HStack(alignment: .firstTextBaseline, spacing: 8) {
            AppText(title(view), style: AppTextStyle(size: Self.titleFontSize, weight: .w700))
              .foregroundStyle(palette.text)
              .lineLimit(1)
            if showSearchAndAdd {
              AppText(count(view), style: AppTextStyle(size: Self.countFontSize))
                .foregroundStyle(palette.textAlpha(40))
                .offset(y: countOffset)
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          MobileHeaderButtons(
            namespace: glassNamespace, showsSearch: showSearchAndAdd,
            onSearch: { withAnimation(MobileSearchField.toggleAnimation) { shell.openSearch() } }, onSettings: onSettings)
        }
      }
    }

    /// 漢字・かな・ハングルは字面の下端がベースラインより下に出て、その量は字の大きさに比例する。
    /// ベースラインで揃えてもタイトルの方が下まで伸び、件数が上に寄って見えるため、
    /// 和文・繁体字・韓国語の画面では差の分だけ件数を下げる(欧文はベースラインで揃えば足元が揃う)。
    private var countOffset: CGFloat {
      AppFonts.isCjk(AppLocale.current) ? (Self.titleFontSize - Self.countFontSize) * AppFonts.cjkEmBoxDescent : 0
    }

    private func title(_ view: MainView) -> LocalizedStringResource { view.mobileTitle }

    /// 件数はタイトルの脇に小さく出す(学習中 / 全単語のみ。検索で絞り込む前の件数)。
    /// 全単語をグループで絞っている間は「絞った件数 / 全件」にする(下の行はチップと並び替えで埋まるため、
    /// 絞った件数はここで伝える。2026-12-10 のユーザー判断)。
    private func count(_ view: MainView) -> String {
      switch view {
      case .learning: return String(localized: .wordCount(WordListing.learning(words.words).count))
      case .allWords:
        let total = words.words.count
        guard let groupId = words.liveGroupFilter(shell.groupFilter) else { return String(localized: .wordCount(total)) }
        return String(localized: .filteredWordCount(WordListing.inGroup(words.words, groupId).count, total))
      default: return ""
      }
    }

    /// 全単語の検索欄に出す、検索(とグループの絞り込み)で残った件数。検索語が空・学習中なら出さない
    /// (検索中はタイトルの行が検索欄に置き換わり、タイトルの脇の件数が見えなくなるため)。
    private func searchResultCount(_ view: MainView) -> Int? {
      guard view == .allWords, !shell.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        return nil
      }
      return WordListing.filteredAll(
        words.words, query: shell.searchQuery, order: settings.wordSortOrder,
        groupId: words.liveGroupFilter(shell.groupFilter)
      ).count
    }

    /// 全単語の並び替えの行。左に 🔖 とグループのチップ(入り切らなければ横にスクロール)、右に現在の並び順のボタン。
    /// 絞った件数はこの行に置かず、タイトルの脇(検索中は検索欄)に出す。
    /// 並び替えのボタンは縮めず、チップの方がその手前で切れる。
    private var sortRow: some View {
      HStack(spacing: 8) {
        MobileGroupFilterBar(shell: shell, store: words, onEditGroups: onEditGroups)
        MobileWordSortButton(settings: settings)
          .fixedSize()
      }
    }
  }

  extension MainView {
    /// iOS のヘッダのタイトル(設定の画面の戻るボタンの読み上げにも使う)。
    var mobileTitle: LocalizedStringResource {
      switch self {
      case .learning: .navLearning
      case .allWords: .navAllWords
      // タブ名と揃える(2.18.0)。「フラッシュ」は日本語では馴染みが薄く、4 択を入れるとカードをめくる形だけではなくなるため。
      case .quiz: .navQuiz
      case .registration: .navRegistration
      case .settings: .navSettings
      }
    }
  }
#endif

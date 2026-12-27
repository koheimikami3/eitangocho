#if os(iOS)
  import SwiftUI

  /// iOS 版のヘッダ(Flutter 版の MobileHeader)。ビュー名・件数・並び替え・🔍・⚙・検索欄・全単語のグループの行。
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
          // グループの行は全単語だけ。右上の丸(44pt)と上下に接して見えないよう 12pt 空ける。
          MobileGroupFilterBar(shell: shell, store: words, onEditGroups: onEditGroups)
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
          // 長い言語や大きな文字で入りきらないときは、タイトルを少しずつ縮め、それでも足りなければ件数を外す
          // (どの画面かが分からなくなるより、件数が見えない方がよいため)。
          ViewThatFits(in: .horizontal) {
            titleAndCount(view, scale: 1, showCount: showSearchAndAdd)
            titleAndCount(view, scale: 0.85, showCount: showSearchAndAdd)
            titleAndCount(view, scale: 0.7, showCount: showSearchAndAdd)
            titleAndCount(view, scale: 1, showCount: false)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          // 並び替えは全単語だけ(学習中は登録順のカード表示のまま)。
          if view == .allWords {
            MobileWordSortButton(settings: settings)
          }
          MobileHeaderButtons(
            namespace: glassNamespace, showsSearch: showSearchAndAdd,
            onSearch: { withAnimation(MobileSearchField.toggleAnimation) { shell.openSearch() } }, onSettings: onSettings)
        }
      }
    }

    /// 件数はタイトルとベースラインで揃える(上下中央だと小さい件数がタイトルの中ほどに浮く)。
    private func titleAndCount(_ view: MainView, scale: CGFloat, showCount: Bool) -> some View {
      HStack(alignment: .firstTextBaseline, spacing: 8) {
        AppText(title(view), style: AppTextStyle(size: Self.titleFontSize * scale, weight: .w700))
          .foregroundStyle(palette.text)
          .lineLimit(1)
          .minimumScaleFactor(0.7)
        // 読み込みが終わるまでは件数を出さない(起動直後に「0語」と見えるため)。
        if showCount, words.isLoaded {
          AppText(count(view), style: AppTextStyle(size: Self.countFontSize))
            // 発音記号と同じく、白地で 4.5:1 を満たす 55% にする。
            .foregroundStyle(palette.textAlpha(55))
            .lineLimit(1)
            .offset(y: countOffset)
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
    /// 全単語をグループで絞っている間は「絞った件数 / 全件」にする(下の行はチップで埋まるため、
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

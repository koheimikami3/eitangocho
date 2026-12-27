#if os(iOS)
  import SwiftUI

  /// iOS 版ヘッダの検索欄(Flutter 版の MobileSearchField)と、閉じる ✕。
  ///
  /// ヘッダの 🔍 で開き(MainShellModel.openSearch)、ヘッダのタイトルの行をこれに置き換える。
  /// iOS 26 以降は Liquid Glass のカプセルにし、🔍 の丸がこの欄へ形を変えて伸びる(`searchGlassID` で結ぶ)。
  /// iOS 18 はガラスが無いので、内側の影で沈めた面に置く。
  /// 欄の中に「文字だけ消す」ボタンは置かない。✕ が 2 つ並ぶと役割が分かりにくいため。
  struct MobileSearchField: View {
    let shell: MainShellModel
    let namespace: Namespace.ID
    /// 検索で残った件数。渡せば欄の右端に出す(全単語の検索中だけ。タイトルの脇の件数が隠れるため)。
    var resultCount: Int?

    /// 🔍 のボタンとこの欄のガラスを結ぶ ID。
    static let searchGlassID = "search"
    /// 開く・閉じる動き。既定の .smooth(0.5 秒)では、押してから欄が伸びきるまでが遅れて見えたため短くする。
    static let toggleAnimation: Animation = .snappy(duration: 0.3)

    @Environment(\.palette) private var palette
    @Environment(\.textScale) private var textScale
    @FocusState private var focused: Bool

    /// Flutter の TextField は bodyLarge(行の高さ 1.5・字間 0.5)を継承する。
    private static var textStyle: AppTextStyle { .input(size: 15) }
    private static var iconSize: CGFloat { 20 }

    var body: some View {
      HStack(spacing: MobileHeaderButtons.spacing) {
        field
        MobileGlassCircleButton(
          systemName: "xmark", accessibilityLabel: String(localized: .cancel),
          glassID: MobileGlassID(id: "close", namespace: namespace)
        ) {
          // 先にフォーカスを外してキーボードを下ろし始める。欄は 🔍 へ縮む間も画面に残るので、
          // 閉じるだけだとその動きが終わるまでキーボードが残る。
          focused = false
          withAnimation(Self.toggleAnimation) { shell.cancelSearch() }
        }
      }
      // 🔍 で開いた直後(検索語が空)と、開いている間に 🔍 を押し直したときにフォーカスを当てる。
      // 検索語が残ったまま画面に戻ってきたときはキーボードを出さない。
      .onAppear { if shell.searchQuery.isEmpty { focused = true } }
      .onChange(of: shell.searchFocusRequest) { focused = true }
      .onChange(of: focused) { _, isFocused in
        if !isFocused { withAnimation(Self.toggleAnimation) { shell.searchFocusLost() } }
      }
    }

    @ViewBuilder private var field: some View {
      if #available(iOS 26, *) {
        fieldContent
          .glassEffect(.regular.interactive(), in: .capsule)
          .glassEffectID(Self.searchGlassID, in: namespace)
      } else {
        MobileWell(
          color: palette.wellBackground, shadows: palette.wellShadow, cornerRadius: MobileGlassCircleButton.diameter / 2
        ) {
          fieldContent
        }
      }
    }

    private var fieldContent: some View {
      let hint = String(localized: .search)
      return HStack(spacing: 0) {
        // 先頭に検索アイコンを置く。色はヒントと揃える(欄の名前はヒントにしか無いので、補助の文字と同じ濃さで読めるようにする)。
        MaterialIconView(.search, size: Self.iconSize, color: palette.textAlpha(60))
          .padding(.leading, 14)
        TextField(
          "", text: Binding(get: { shell.searchQuery }, set: { shell.updateSearchQuery($0) }),
          prompt: Text(verbatim: hint).foregroundStyle(palette.textAlpha(60))
        )
        .font(Self.textStyle.font(.none, textScale: textScale))
        .tracking(Self.textStyle.letterSpacing)
        .foregroundStyle(palette.text)
        .tint(palette.accent)
        // 検索は英単語だけが対象なので英字に固定し、途中の綴りを補正させない(登録の英単語欄と同じ)。
        .keyboardType(.asciiCapable)
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .submitLabel(.search)
        .focused($focused)
        .padding(EdgeInsets(top: 0, leading: 6, bottom: 0, trailing: resultCount == nil ? 16 : 8))
        if let resultCount {
          AppText(String(localized: .wordCount(resultCount)), style: AppTextStyle(size: 12))
            .foregroundStyle(palette.textAlpha(60))
            .lineLimit(1)
            .fixedSize()
            .padding(.trailing, 16)
        }
      }
      // 右の ✕・ヘッダの丸いボタンと高さをそろえる(文字を大きくしている人ではそれより高くなる)。
      .frame(
        minHeight: max(
          AppTextField.height(
            style: Self.textStyle, texts: [hint, shell.searchQuery], verticalPadding: 9, scale: .none,
            textScale: textScale),
          MobileGlassCircleButton.diameter))
      .contentShape(Capsule())
    }
  }
#endif

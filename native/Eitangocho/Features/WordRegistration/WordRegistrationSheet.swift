#if os(iOS)
  import EitangochoData
  import EitangochoWordInfo
  import SwiftUI

  /// iOS 版の単語登録シート(単語の入力 → 自動入力 → 確認フォーム。Flutter 版の WordRegistrationSheet)。
  ///
  /// macOS 版の WordRegistrationView と同じ WordRegistrationModel を使い、見た目と閉じ方だけが違う。
  /// 開くたびに新しいモデルで始める(前回の入力を残さない)。
  ///
  /// 下端の「登録」は保存してシートを閉じ、隣の「続けて登録」は閉じずに次の単語の入力へ戻る
  /// (1 語ごとに一覧へ戻って ＋ を押し直さずに済むように。3.6.0)。
  struct WordRegistrationSheet: View {
    let settings: SettingsStore
    /// グループの欄に並べるグループ(作ったものも含めて一覧の値で見る)。
    let words: WordStore
    let dismiss: () -> Void
    /// 「登録」で保存してシートを閉じるときに、登録した見出し語を渡して呼ぶ(カードの演出)。
    let onRegistered: (String) -> Void
    /// 1 語でも登録したシートが閉じた後に、登録した語数を渡して呼ぶ(レビュー依頼・Pro の案内など、閉じた後に重ねるもの)。
    /// 続けて登録した後は ✕・下へ引く・幕のタップでも終えられるので、閉じ方によらず 1 か所で呼ぶ。
    let onClosed: (Int) -> Void

    @Environment(\.palette) private var palette
    @Environment(\.purchase) private var purchase
    @Environment(\.appOverlay) private var overlay
    @Environment(\.mobileSheetLayout) private var layout
    @State private var model: WordRegistrationModel
    @FocusState private var wordFocused: Bool
    /// フォームの必須の欄。保存できなかったときに、直す欄へ移すのに使う。
    @FocusState private var formWordFocused: Bool
    @FocusState private var formMeaningFocused: Bool
    /// 下端のバナー広告の高さ。広告が無い(Pro など)と 0 になる。
    @State private var bannerHeight: CGFloat = 0

    init(
      settings: SettingsStore, words: WordStore, dao: WordDao, wordInfo: any WordInfoProvider, analytics: AnalyticsLogger,
      dismiss: @escaping () -> Void, onRegistered: @escaping (String) -> Void = { _ in },
      onClosed: @escaping (Int) -> Void = { _ in }
    ) {
      self.settings = settings
      self.words = words
      self.dismiss = dismiss
      self.onRegistered = onRegistered
      self.onClosed = onClosed
      _model = State(
        initialValue: WordRegistrationModel(
          dao: dao, wordInfo: wordInfo, analytics: analytics, resetsAfterSave: false
        ) {
          settings.translationLanguage
        })
    }

    var body: some View {
      let isForm = model.step == .form
      // フォームまで進んでいれば入力のステップへ戻す、そうでなければ閉じる。
      // 続けて登録した後は取り消すものが無いので「閉じる」にする。
      let leftLabel = String(localized: isForm ? .back : model.registeredCount > 0 ? .close : .cancel)
      // 右上の「登録」はフォームのときだけ出す(MobileSheet はラベルがあるときだけボタンを出す)。
      ScrollViewReader { scroll in
        MobileSheet(
          title: String(localized: .navRegistration), leftLabel: leftLabel, leftIcon: isForm ? .back : .close,
          onLeft: leftAction(isForm),
          // ブックマークはフォームのときだけ。単語はまだ無いので、「登録」を押したときに一緒に付ける。
          headerAccessory: isForm
            ? AnyView(MobileSheetBookmarkButton(isBookmarked: model.bookmarked) { model.bookmarked = $0 }) : nil,
          reachesTop: true, footerFade: isForm ? Self.fadeHeight : 0
        ) {
          stepContent
        } footer: {
          // 単語の入力・読み込み中は中身の下のレクタングルに譲り、フォームでだけ下端のバナーを出す。
          if isForm {
            VStack(spacing: 0) {
              saveButtons(scroll)
              MobileSheetBannerAd()
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bannerHeight = $0 }
            }
          }
        }
        // 続けて登録できるよう、次の単語をすぐ打てる状態にする(macOS の登録の画面と同じ)。
        .onChange(of: model.registeredWord) { _, registered in
          if registered != nil { wordFocused = true }
        }
        .onAppear { overlay?.sheetHasUnsavedChanges = { [model] in model.hasUnsavedChanges } }
        .onDisappear {
          if model.registeredCount > 0 { onClosed(model.registeredCount) }
        }
      }
    }

    /// 入力欄がボタンの列の手前で薄く消える高さ。
    private static var fadeHeight: CGFloat { 28 }

    /// 下端に固定する「登録」と「続けて登録」。似たボタンが画面の上と下に離れないよう 1 列にまとめ、
    /// 何語も足す人が押す「続けて登録」を主ボタンにする。キーボードが出ている間も保存できるよう、隠さない。
    /// 入力欄を線で切らず、列の手前で薄く消えるようにする(線・ボタン・広告が積み重なって見えないように)。
    private func saveButtons(_ scroll: ScrollViewProxy) -> some View {
      HStack(spacing: 10) {
        MobileSoftButton(
          label: String(localized: .registerShort), color: palette.accentOnSoft,
          background: palette.accentSoftButton, action: { save(scroll) })
          .frame(width: 118)
        MobileFilledButton(
          label: String(localized: .registerContinue), expands: true, action: { saveAndContinue(scroll) })
      }
      .padding(.horizontal, 18)
      .padding(.top, 6)
      // 広告が無ければ、シートの下端のホームインジケータを避ける。
      .padding(.bottom, bannerHeight == 0 && layout.keyboardHeight == 0 ? max(layout.bottomSafeArea, 12) : 12)
      .background(palette.surface)
      .overlay(alignment: .top) {
        LinearGradient(colors: [palette.surface.opacity(0), palette.surface], startPoint: .top, endPoint: .bottom)
          .frame(height: Self.fadeHeight)
          .offset(y: -Self.fadeHeight)
          .allowsHitTesting(false)
      }
    }

    private var stepContent: some View {
      let language = settings.translationLanguage
      return VStack(spacing: 0) {
        switch model.step {
        // 読み込み中も同じ画面のまま、カードの絵で見せる。高さが変わると下のレクタングル広告が上下に動くため。
        case .input, .loading: inputStep(language)
        case .form: formStep(language)
        }
        // 入力から読み込み中へ進んでも読み込み直さないよう、段階の切り替えの外に 1 つだけ置く。
        if model.step != .form {
          MobileRegistrationRectangleAd()
        }
      }
    }

    private func leftAction(_ isForm: Bool) -> () -> Void {
      guard isForm else { return { overlay?.requestDismissSheet() } }
      return {
        if model.hasEditedFields {
          MobileDiscardConfirmDialog.present { model.backToInput() }
        } else {
          model.backToInput()
        }
      }
    }

    /// 「続けて登録」。保存できたら、シートを開いたまま次の単語の入力へ戻る。
    private func saveAndContinue(_ scroll: ScrollViewProxy) {
      Task {
        if await !model.save(continues: true) { focusError(scroll) }
      }
    }

    /// 「登録」。保存できたらシートを閉じる(背後の一覧は WordStore が更新する)。
    private func save(_ scroll: ScrollViewProxy) {
      Task {
        // 保存では見出し語を正規化して書くので、一覧の単語と突き合わせられるよう同じ形にして渡す。
        let headword = normalizeHeadword(model.word)
        if await model.save() {
          dismiss()
          onRegistered(headword)
        } else {
          focusError(scroll)
        }
      }
    }

    private var formError: WordFormError? {
      WordFormError.resolve(model.error, word: model.word, meaning: model.meaning)
    }

    /// 保存できなかった理由の欄へ移す(スクロールで隠れていても見えるように)。
    private func focusError(_ scroll: ScrollViewProxy) {
      guard let formError else { return }
      formError.moveFocus(
        word: $formWordFocused, meaning: $formMeaningFocused, scroll: scroll,
        language: settings.translationLanguage)
    }

    private func errorText(_ language: TranslationLanguage) -> String? {
      model.inputError.map { RegistrationMessages.error($0, language: language) }
    }

    /// 上のカードの絵を出せる高さ。入力欄からスキップまでと、その下の広告(またはキーボード)を画面の外へ
    /// 押し出さない範囲で決め、カードが欠けるほど狭ければ nil(絵を出さない)。
    private var previewHeight: CGFloat? {
      // シートの見出し(つまみ + 丸いボタンの行)と、入力欄・自動入力・スキップ・間の余白。
      let fixed: CGFloat = 68 + 227
      let showsAd = layout.keyboardHeight == 0 && purchase?.likelyProUnlocked != true
      let ad = showsAd ? MobileRegistrationRectangleAd.height + layout.bottomSafeArea : 0
      let free = layout.availableHeight - layout.topSafeArea - 10 - fixed - ad
      return free >= RegistrationCardPreview.minimumHeight ? min(free, 172) : nil
    }

    private func inputStep(_ language: TranslationLanguage) -> some View {
      let isLoading = model.step == .loading
      return VStack(alignment: .leading, spacing: 0) {
        if let previewHeight {
          RegistrationCardPreview(word: model.word, language: language, isLoading: isLoading)
            .frame(height: previewHeight)
            // シートの中身の余白(MobileSheet)を打ち消して、見出しの下から左右の端まで敷く。
            .padding(.horizontal, -18)
            .padding(.top, -14)
        }
        VStack(alignment: .leading, spacing: 16) {
          if let registered = model.registeredWord, model.inputError == nil {
            RegisteredNotice(word: registered)
          }
          // 「自動入力」はすぐ上の欄に入れた語に働くボタンなので、欄との間を他より詰めて組に見せる。
          VStack(spacing: 12) {
            MobileLabeledField(
              label: String(localized: .fieldWord), text: $model.word, hint: "apple", asciiKeyboard: true,
              correction: false, onSubmit: autoFill, focus: $wordFocused)
            MobileFilledButton(
              label: String(localized: .autoFill), padding: EdgeInsets(top: 13, leading: 13, bottom: 13, trailing: 13),
              cornerRadius: 11, expands: true, action: autoFill)
          }
          VStack(alignment: .leading, spacing: 4) {
            // エラーが出ても下のリンクと広告が動かないよう、1 行分の場所を最初から空けておく。
            ZStack(alignment: .topLeading) {
              AppText(" ", style: AppTextStyle(size: 12)).accessibilityHidden(true)
              if let errorMessage = errorText(language) {
                AppText(errorMessage, style: AppTextStyle(size: 12))
                  .foregroundStyle(palette.danger)
              }
            }
            // 角の丸いボタンの真下で端に揃えると外へはみ出して見えるので、入力欄の文字の左端に揃える。
            .padding(.horizontal, 12)
            MobilePressable(style: .text, action: { model.skipToManual() }) {
              AppText(.skipToManual, style: AppTextStyle(size: 13))
                .foregroundStyle(palette.accentOnSoft)
                .multilineTextAlignment(.center)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
            }
          }
          // 上の間隔(16)では、空けた 1 行と合わせて間が抜けて見えるので詰める。
          .padding(.top, -8)
        }
        .padding(.top, previewHeight == nil ? 12 : 18)
        .disabled(isLoading)
        .opacity(isLoading ? 0.5 : 1)
      }
      .animation(.smooth(duration: 0.25), value: previewHeight)
    }

    private func autoFill() {
      Task { await model.autoFill() }
    }

    private func formStep(_ language: TranslationLanguage) -> some View {
      let languageLabel = String(localized: language.shortLabel)
      let message = { (field: WordFormError.Field) in formError?.field == field ? formError?.message(language) : nil }
      return VStack(alignment: .leading, spacing: 0) {
        // 見出しを書き換えたことは、他の注意より先に伝える(英単語の欄を見直してもらうため)。
        if let baseFormNotice = model.baseFormNotice {
          MobileRegistrationWarningBanner(message: baseFormNotice)
            .padding(.bottom, 14)
        }
        // 綴りの候補があれば、辞書の注意と同じ帯にまとめて出す。
        let noticeMessage = model.notice.map { RegistrationMessages.notice($0, language: language) }
        if !model.spellingSuggestions.isEmpty {
          MobileSpellingSuggestionBanner(message: noticeMessage, suggestions: model.spellingSuggestions) { suggestion in
            Task { await model.applySpellingSuggestion(suggestion) }
          }
          .padding(.bottom, 14)
        } else if let noticeMessage {
          MobileRegistrationWarningBanner(message: noticeMessage)
            .padding(.bottom, 14)
        }
        if model.translationFailed {
          MobileRegistrationWarningBanner(message: String(localized: .exampleTranslationFailed(languageLabel)))
            .padding(.bottom, 14)
        }
        MobileFormRows {
          // macOS 版と同じく単語と IPA を 1 行に並べる。長い句・IPA は折り返さず欄の中で横に流す
          // (欄の高さをそろえ、下の欄の位置を動かさないため)。
          HStack(alignment: .top, spacing: 14) {
            MobileLabeledField(
              label: String(localized: .fieldWord), text: $model.word, asciiKeyboard: true, correction: false,
              focus: $formWordFocused, error: message(.word))
              .id(WordFormError.Field.word)
              .frame(maxWidth: .infinity)
            // IPA は ASCII ではないので英字キーボードにしない。
            MobileLabeledField(label: String(localized: .fieldIpa), text: $model.ipa)
              .frame(maxWidth: .infinity)
          }
          MobileLabeledField(
            label: String(localized: language.meaningFieldLabel), text: $model.meaning, lineLimit: 1...Int.max,
            focus: $formMeaningFocused, error: message(.meaning))
            .translationGlyphs(language)
            .id(WordFormError.Field.meaning)
          VStack(alignment: .leading, spacing: 7) {
            MobileFieldLabel(label: String(localized: .fieldPartsOfSpeech))
            MobilePosChipSelector(selected: model.selectedPartsOfSpeech) { model.togglePartOfSpeech($0) }
          }
          MobileLabeledField(
            label: String(localized: .fieldExampleEn), text: $model.exampleEn, lineLimit: 2...Int.max, asciiKeyboard: true)
          // 例文の訳を持たない言語(英語の語義)では欄ごと出さない。
          if language.translatesExamples {
            MobileLabeledField(
              label: String(localized: .fieldExampleTranslation(languageLabel)), text: $model.exampleTranslation,
              lineLimit: 2...Int.max)
              .translationGlyphs(language)
          }
          MobileLabeledField(label: String(localized: .fieldNote), text: $model.note, lineLimit: 2...Int.max)
          // グループを 1 つも作っていない人には出さない(無料の大多数の登録の画面を長くしないため。
          // グループがあることは編集シートの欄で知らせる)。
          if !words.groups.isEmpty {
            VStack(alignment: .leading, spacing: 7) {
              MobileFieldLabel(label: String(localized: .groupsTitle))
              MobileGroupChipSelector(groups: words.groups, selected: Set(model.groupIds)) { model.toggleGroup($0.id) } onAdd: {
                MobileGroupNameDialog.presentCreate(store: words, screen: .registration, purchase: purchase, overlay: overlay) { created in
                  model.toggleGroup(created.id)
                }
              }
            }
          }
        }
      }
    }
  }

  /// 辞書の注意・例文の訳の失敗を知らせる帯(Flutter 版の登録シートの _WarningBanner)。
  private struct MobileRegistrationWarningBanner: View {
    let message: String

    @Environment(\.palette) private var palette

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: 12)
      AppText(message, style: AppTextStyle(size: 13, height: 1.5))
        .foregroundStyle(palette.warningBannerForeground)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(shape.fill(palette.warningBannerBackground))
        .overlay(shape.strokeBorder(palette.warningBannerBorder, lineWidth: 1))
        .appShadows([AppShadow(color: Color(argb: 0x0F10_1828), blurRadius: 2, y: 1)], in: shape, scale: 1)
    }
  }
#endif

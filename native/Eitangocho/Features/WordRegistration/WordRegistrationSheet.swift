#if os(iOS)
  import EitangochoData
  import EitangochoWordInfo
  import SwiftUI

  /// iOS 版の単語登録シート(単語の入力 → 自動入力 → 確認フォーム。Flutter 版の WordRegistrationSheet)。
  ///
  /// macOS 版の WordRegistrationView と同じ WordRegistrationModel を使い、見た目と閉じ方だけが違う。
  /// 開くたびに新しいモデルで始める(前回の入力を残さない)。
  struct WordRegistrationSheet: View {
    let settings: SettingsStore
    /// グループの欄に並べるグループ(作ったものも含めて一覧の値で見る)。
    let words: WordStore
    let dismiss: () -> Void
    /// 保存してシートを閉じた後に、登録した見出し語を渡して呼ぶ(カードの演出・Pro の案内など、閉じた後に重ねるもの)。
    let onRegistered: (String) -> Void

    @Environment(\.palette) private var palette
    @Environment(\.purchase) private var purchase
    @Environment(\.appOverlay) private var overlay
    @State private var model: WordRegistrationModel

    init(
      settings: SettingsStore, words: WordStore, dao: WordDao, wordInfo: any WordInfoProvider, analytics: AnalyticsLogger,
      review: ReviewPrompter, dismiss: @escaping () -> Void, onRegistered: @escaping (String) -> Void = { _ in }
    ) {
      self.settings = settings
      self.words = words
      self.dismiss = dismiss
      self.onRegistered = onRegistered
      _model = State(
        initialValue: WordRegistrationModel(
          dao: dao, wordInfo: wordInfo, analytics: analytics, review: review, resetsAfterSave: false
        ) {
          settings.translationLanguage
        })
    }

    var body: some View {
      let isForm = model.step == .form
      // フォームまで進んでいれば入力のステップへ戻す、そうでなければ閉じる。
      let leftLabel: String = isForm ? String(localized: .back) : String(localized: .cancel)
      // 右上の「登録」はフォームのときだけ出す(MobileSheet はラベルがあるときだけボタンを出す)。
      let rightLabel: String? = isForm ? String(localized: .registerShort) : nil
      MobileSheet(
        title: String(localized: .navRegistration), leftLabel: leftLabel, leftIcon: isForm ? .back : .close,
        onLeft: leftAction(isForm),
        rightLabel: rightLabel, onRight: { save() },
        // ブックマークはフォームのときだけ。単語はまだ無いので、「登録」を押したときに一緒に付ける。
        headerAccessory: isForm
          ? AnyView(MobileSheetBookmarkButton(isBookmarked: model.bookmarked) { model.bookmarked = $0 }) : nil
      ) {
        stepContent
      } footer: {
        // 単語の入力・読み込み中は中身の下のレクタングルに譲り、フォームでだけ下端のバナーを出す。
        if isForm { MobileSheetBannerAd() }
      }
    }

    private var stepContent: some View {
      let language = settings.translationLanguage
      return VStack(spacing: 0) {
        switch model.step {
        case .input: inputStep(language)
        // 入力のステップと同じ高さに重ねて出す。高さが変わると下のレクタングル広告が上下に動くため。
        case .loading: inputStep(language).hidden().overlay { loadingStep }
        case .form: formStep(language)
        }
        // 入力から読み込み中へ進んでも読み込み直さないよう、段階の切り替えの外に 1 つだけ置く。
        if model.step != .form {
          MobileRegistrationRectangleAd()
        }
      }
    }

    private func leftAction(_ isForm: Bool) -> () -> Void {
      isForm ? { model.backToInput() } : dismiss
    }

    /// macOS 版は登録の画面に留まるが、iOS はシートを閉じるだけでよい(背後の一覧は WordStore が更新する)。
    private func save() {
      Task {
        // 保存では見出し語を正規化して書くので、一覧の単語と突き合わせられるよう同じ形にして渡す。
        let headword = normalizeHeadword(model.word)
        if await model.save() {
          dismiss()
          onRegistered(headword)
        }
      }
    }

    private func errorText(_ language: TranslationLanguage) -> String? {
      model.error.map { RegistrationMessages.error($0, language: language) }
    }

    private func inputStep(_ language: TranslationLanguage) -> some View {
      VStack(alignment: .leading, spacing: 16) {
        AppText(language.registrationIntro, style: AppTextStyle(size: 12, height: 1.6))
          .foregroundStyle(palette.textAlpha(50))
        // 「自動入力」はすぐ上の欄に入れた語に働くボタンなので、欄との間を他より詰めて組に見せる。
        VStack(spacing: 12) {
          MobileLabeledField(
            label: String(localized: .fieldWord), text: $model.word, hint: "apple", asciiKeyboard: true,
            correction: false, onSubmit: autoFill)
          MobileFilledButton(
            label: String(localized: .autoFill), padding: EdgeInsets(top: 13, leading: 13, bottom: 13, trailing: 13),
            cornerRadius: 11, expands: true, action: autoFill)
        }
        if let errorMessage = errorText(language) {
          AppText(errorMessage, style: AppTextStyle(size: 12))
            .foregroundStyle(palette.danger)
        }
        MobilePressable(style: .text, action: { model.skipToManual() }) {
          AppText(.skipToManual, style: AppTextStyle(size: 13))
            .foregroundStyle(palette.accentOnSoft)
            .multilineTextAlignment(.center)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
        }
      }
      // 見出しの下からの余白を、フォームの最初の項目(MobileFormRows の上の余白)とそろえる。
      .padding(.top, 12)
    }

    private func autoFill() {
      Task { await model.autoFill() }
    }

    private var loadingStep: some View {
      VStack(spacing: 14) {
        MobileSpinner()
        AppText(.fetchingDictionary, style: AppTextStyle(size: 13))
          .foregroundStyle(palette.textAlpha(50))
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func formStep(_ language: TranslationLanguage) -> some View {
      let languageLabel = String(localized: language.shortLabel)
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
              label: String(localized: .fieldWord), text: $model.word, asciiKeyboard: true, correction: false)
              .frame(maxWidth: .infinity)
            // IPA は ASCII ではないので英字キーボードにしない。
            MobileLabeledField(label: String(localized: .fieldIpa), text: $model.ipa, autoFilled: model.showsBadge(.ipa))
              .frame(maxWidth: .infinity)
          }
          MobileLabeledField(
            label: String(localized: language.meaningFieldLabel), text: $model.meaning, lineLimit: 1...Int.max,
            autoFilled: model.showsBadge(.meaning))
          VStack(alignment: .leading, spacing: 7) {
            MobileFieldLabel(label: String(localized: .fieldPartsOfSpeech), autoFilled: model.showsBadge(.partsOfSpeech))
            MobilePosChipSelector(selected: model.selectedPartsOfSpeech) { model.togglePartOfSpeech($0) }
          }
          MobileLabeledField(
            label: String(localized: .fieldExampleEn), text: $model.exampleEn, lineLimit: 2...Int.max,
            autoFilled: model.showsBadge(.exampleEn), asciiKeyboard: true)
          // 例文の訳を持たない言語(英語の語義)では欄ごと出さない。
          if language.translatesExamples {
            MobileLabeledField(
              label: String(localized: .fieldExampleTranslation(languageLabel)), text: $model.exampleTranslation,
              lineLimit: 2...Int.max, autoFilled: model.showsBadge(.exampleTranslation))
          }
          MobileLabeledField(label: String(localized: .fieldNote), text: $model.note, lineLimit: 2...Int.max)
          // グループを 1 つも作っていない人には出さない(無料の大多数の登録の画面を長くしないため。
          // グループがあることは編集シートの欄で知らせる)。
          if !words.groups.isEmpty {
            VStack(alignment: .leading, spacing: 7) {
              MobileFieldLabel(label: String(localized: .groupsTitle))
              MobileGroupChipSelector(groups: words.groups, selected: Set(model.groupIds)) { model.toggleGroup($0.id) } onAdd: {
                MobileGroupNameDialog.presentCreate(store: words, purchase: purchase, overlay: overlay) { created in
                  model.toggleGroup(created.id)
                }
              }
            }
          }
        }
        if let errorMessage = errorText(language) {
          AppText(errorMessage, style: AppTextStyle(size: 12))
            .foregroundStyle(palette.danger)
            .padding(.top, 14)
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

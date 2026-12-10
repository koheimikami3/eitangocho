import EitangochoData
import EitangochoWordInfo
import SwiftUI

/// 単語登録の画面(単語の入力 → 自動入力 → 確認フォーム)。Flutter 版の WordRegistrationView。
struct WordRegistrationView: View {
  let shell: MainShellModel
  let settings: SettingsStore
  /// グループの欄に並べるグループ(作ったものも含めて一覧の値で見る)。
  let words: WordStore
  /// 保存できた直後に呼ぶ(リマインダーの許可の案内を出すため)。
  let onRegistered: () -> Void

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px
  @Environment(\.purchase) private var purchase
  @Environment(\.appOverlay) private var overlay
  @State private var model: WordRegistrationModel
  @FocusState private var wordFocused: Bool

  init(
    shell: MainShellModel, settings: SettingsStore, words: WordStore, dao: WordDao, wordInfo: any WordInfoProvider,
    analytics: AnalyticsLogger, review: ReviewPrompter, onRegistered: @escaping () -> Void = {}
  ) {
    self.shell = shell
    self.settings = settings
    self.words = words
    self.onRegistered = onRegistered
    _model = State(
      initialValue: WordRegistrationModel(dao: dao, wordInfo: wordInfo, analytics: analytics, review: review) {
        settings.translationLanguage
      })
  }

  var body: some View {
    let language = settings.translationLanguage
    ScrollView {
      Group {
        switch model.step {
        case .input:
          RegistrationInputStep(
            model: model, intro: String(localized: language.registrationIntro),
            errorMessage: errorText(language), focus: $wordFocused)
        case .loading:
          RegistrationLoadingStep()
        case .form:
          form(language)
        }
      }
      .frame(width: px(AppDimensions.formWidth), alignment: .leading)
      .padding(px(28))
      .frame(maxWidth: .infinity, alignment: .topLeading)
    }
    // 続けて登録できるよう、保存したら次の単語をすぐ打てるよう英単語の欄にフォーカスを置く。
    .onChange(of: model.registeredWord) { _, registered in
      if registered != nil { wordFocused = true }
    }
  }

  private func errorText(_ language: TranslationLanguage) -> String? {
    model.error.map { RegistrationMessages.error($0, language: language) }
  }

  private func noticeText(_ notice: WordRegistrationModel.Notice, _ language: TranslationLanguage) -> String {
    RegistrationMessages.notice(notice, language: language)
  }

  @ViewBuilder
  private func badge(_ field: WordRegistrationModel.Field) -> some View {
    if model.showsBadge(field) { AutoFillBadge() }
  }

  private func form(_ language: TranslationLanguage) -> some View {
    let languageLabel = String(localized: language.shortLabel)
    return VStack(alignment: .leading, spacing: 0) {
      // 見出しを書き換えたことは、他の注意より先に伝える(英単語の欄を見直してもらうため)。
      if let baseFormNotice = model.baseFormNotice {
        DictionaryWarningBanner(message: baseFormNotice)
        Spacer().frame(height: px(16))
      }
      // 綴りの候補があれば、辞書の注意と同じ帯にまとめて出す。
      let noticeMessage = model.notice.map { noticeText($0, language) }
      if !model.spellingSuggestions.isEmpty {
        SpellingSuggestionBanner(message: noticeMessage, suggestions: model.spellingSuggestions) { suggestion in
          Task { await model.applySpellingSuggestion(suggestion) }
        }
        Spacer().frame(height: px(16))
      } else if let noticeMessage {
        DictionaryWarningBanner(message: noticeMessage)
        Spacer().frame(height: px(16))
      }
      // iOS の登録シートと同じく、辞書の警告と同じバナーで出す。
      if model.translationFailed {
        DictionaryWarningBanner(message: String(localized: .exampleTranslationFailed(languageLabel)))
        Spacer().frame(height: px(16))
      }
      HStack(alignment: .top, spacing: px(14)) {
        LabeledTextField(label: String(localized: .fieldWord), text: $model.word)
        LabeledTextField(label: String(localized: .fieldIpa), text: $model.ipa) { badge(.ipa) }
      }
      Spacer().frame(height: px(16))
      LabeledTextField(
        label: String(localized: language.meaningFieldLabel), text: $model.meaning, lineLimit: 1...Int.max
      ) { badge(.meaning) }
      Spacer().frame(height: px(16))
      HStack(spacing: px(6)) {
        AppText(.fieldPartsOfSpeech, style: AppTextStyle(size: 12, weight: .w600))
          .foregroundStyle(colors.textSecondary)
        badge(.partsOfSpeech)
      }
      Spacer().frame(height: px(5))
      PosChipSelector(selected: model.selectedPartsOfSpeech) { model.togglePartOfSpeech($0) }
      Spacer().frame(height: px(16))
      LabeledTextField(
        label: String(localized: .fieldExampleEn), text: $model.exampleEn, lineLimit: 2...Int.max
      ) { badge(.exampleEn) }
      // 例文の訳を持たない言語(英語の語義)では欄ごと出さない
      if language.translatesExamples {
        Spacer().frame(height: px(16))
        LabeledTextField(
          label: String(localized: .fieldExampleTranslation(languageLabel)), text: $model.exampleTranslation,
          lineLimit: 2...Int.max
        ) { badge(.exampleTranslation) }
      }
      Spacer().frame(height: px(16))
      LabeledTextField(label: String(localized: .fieldNote), text: $model.note, lineLimit: 2...Int.max)
      #if os(macOS)
        // グループを 1 つも作っていない人には出さない(無料の大多数の登録の画面を長くしないため。iOS と同じ)。
        if !words.groups.isEmpty {
          Spacer().frame(height: px(16))
          AppText(.groupsTitle, style: AppTextStyle(size: 12, weight: .w600))
            .foregroundStyle(colors.textSecondary)
          Spacer().frame(height: px(5))
          GroupChipSelector(groups: words.groups, selected: Set(model.groupIds)) { model.toggleGroup($0.id) } onAdd: {
            GroupNameDialog.presentCreate(store: words, purchase: purchase, overlay: overlay) { created in
              model.toggleGroup(created.id)
            }
          }
        }
      #endif
      if let errorMessage = errorText(language) {
        Spacer().frame(height: px(16))
        AppText(errorMessage, style: AppTextStyle(size: 12)).foregroundStyle(colors.danger)
      }
      Spacer().frame(height: px(16))
      HStack(spacing: 0) {
        AppFilledButton(label: String(localized: .registerButton)) {
          Task { if await model.save() { onRegistered() } }
        }
        Spacer().frame(width: px(10))
        AppOutlinedButton(label: String(localized: .back)) { model.backToInput() }
        Spacer().frame(width: px(12))
        TextActionButton(label: String(localized: .cancel)) { shell.selectView(.allWords) }
      }
    }
  }
}

#if os(iOS)
  import EitangochoData
  import EitangochoWordInfo
  import SwiftUI

  /// iOS 版の単語編集シート(Flutter 版の WordEditSheet。macOS 版の EditWordDialog に当たる)。
  ///
  /// 削除はこのシートの最下部の「この単語を削除...」からだけ行う(iOS には右クリックが無く、
  /// デザイン上も長押しメニューを持たないため、ここが唯一の削除の導線)。
  struct WordEditSheet: View {
    let word: Word
    let store: WordStore
    let language: TranslationLanguage
    let dismiss: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.purchase) private var purchase
    @Environment(\.appOverlay) private var overlay
    @State private var wordText: String
    @State private var ipa: String
    @State private var meaning: String
    @State private var exampleEn: String
    @State private var exampleTranslation: String
    @State private var note: String
    @State private var partsOfSpeech: Set<PartOfSpeech>
    /// 入れている利用者のグループの ID(ブックマークは除く。ブックマークは右上の 🔖 で即時に書く)。
    @State private var groupIds: Set<String>
    @State private var saveError: WordRegistrationModel.RegistrationError?
    @FocusState private var wordFocused: Bool
    @FocusState private var meaningFocused: Bool

    init(word: Word, store: WordStore, language: TranslationLanguage, dismiss: @escaping () -> Void) {
      self.word = word
      self.store = store
      self.language = language
      self.dismiss = dismiss
      _wordText = State(initialValue: word.word)
      _ipa = State(initialValue: word.ipa)
      _meaning = State(initialValue: word.meaning)
      _exampleEn = State(initialValue: word.exampleEn)
      _exampleTranslation = State(initialValue: word.exampleTranslation)
      _note = State(initialValue: word.note)
      _partsOfSpeech = State(initialValue: Set(word.partsOfSpeech))
      _groupIds = State(initialValue: Self.userGroupIds(word))
    }

    private static func userGroupIds(_ word: Word) -> Set<String> {
      Set(word.groupIds.filter { $0 != WordGroup.bookmarkID })
    }

    /// 例文の訳の欄を出すか。英語の語義では出さないが、切り替える前に登録した例文の訳がある単語では、消さずに直せるよう出す。
    private var showsExampleTranslation: Bool {
      language.translatesExamples || !word.exampleTranslation.isEmpty
    }

    var body: some View {
      let languageLabel = String(localized: language.shortLabel)
      let message = { (field: WordFormError.Field) in formError?.field == field ? formError?.message(language) : nil }
      // ブックマークは「保存」を待たず、押した時点で書く(閉じたときに付いたか迷わないように)。
      // 付け外しは一覧の値で見る(このシートが受け取った word は開いた時点の写しなので)。
      let current = store.words.first { $0.id == word.id } ?? word
      ScrollViewReader { scroll in
        MobileSheet(
          title: String(localized: .editWordTitle), leftLabel: String(localized: .cancel),
          onLeft: { overlay?.requestDismissSheet() },
          rightLabel: String(localized: .save), onRight: { Task { await save(scroll) } },
          headerAccessory: AnyView(
            MobileSheetBookmarkButton(isBookmarked: current.isBookmarked) { value in
              Task { await store.setBookmarked(current, value, screen: .wordEdit) }
            }),
          reachesTop: true
        ) {
          VStack(alignment: .leading, spacing: 0) {
            MobileFormRows {
              // 登録シートと同じく単語と IPA を 1 行に並べ、長い句・IPA は欄の中で横に流す。
              HStack(alignment: .top, spacing: 14) {
                MobileLabeledField(
                  label: String(localized: .fieldWord), text: $wordText, asciiKeyboard: true, correction: false,
                  focus: $wordFocused, error: message(.word))
                  .id(WordFormError.Field.word)
                  .frame(maxWidth: .infinity)
                // IPA は ASCII ではないので英字キーボードにしない。
                MobileLabeledField(label: String(localized: .fieldIpa), text: $ipa)
                  .frame(maxWidth: .infinity)
              }
              MobileLabeledField(
                label: String(localized: language.meaningFieldLabel), text: $meaning, lineLimit: 1...Int.max,
                focus: $meaningFocused, error: message(.meaning))
                .translationGlyphs(code: word.translationLanguage)
                .id(WordFormError.Field.meaning)
              VStack(alignment: .leading, spacing: 7) {
                MobileFieldLabel(label: String(localized: .fieldPartsOfSpeech))
                MobilePosChipSelector(selected: partsOfSpeech) { pos in
                  if partsOfSpeech.contains(pos) { partsOfSpeech.remove(pos) } else { partsOfSpeech.insert(pos) }
                }
              }
              MobileLabeledField(
                label: String(localized: .fieldExampleEn), text: $exampleEn, lineLimit: 2...Int.max, asciiKeyboard: true)
              if showsExampleTranslation {
                MobileLabeledField(
                  label: String(localized: .fieldExampleTranslation(languageLabel)), text: $exampleTranslation,
                  lineLimit: 2...Int.max)
                  .translationGlyphs(code: word.translationLanguage)
              }
              MobileLabeledField(label: String(localized: .fieldNote), text: $note, lineLimit: 2...Int.max)
              // 無料の人にも出す(「＋ 新しいグループ」から Pro の案内に進めるよう、機能があることを見せる)。
              VStack(alignment: .leading, spacing: 7) {
                MobileFieldLabel(label: String(localized: .groupsTitle))
                MobileGroupChipSelector(groups: store.groups, selected: groupIds) { group in
                  if groupIds.contains(group.id) { groupIds.remove(group.id) } else { groupIds.insert(group.id) }
                } onAdd: {
                  MobileGroupNameDialog.presentCreate(store: store, screen: .wordEdit, purchase: purchase, overlay: overlay) { created in
                    groupIds.insert(created.id)
                  }
                }
              }
            }
            deleteButton
              .padding(.top, 24)
          }
        } footer: {
          MobileSheetBannerAd()
        }
        .onAppear { overlay?.sheetHasUnsavedChanges = { hasUnsavedChanges } }
      }
    }

    /// 開いてから書き換えたか(ブックマークは押した時点で書くので見ない)。
    private var hasUnsavedChanges: Bool {
      wordText != word.word || ipa != word.ipa || meaning != word.meaning || exampleEn != word.exampleEn
        || exampleTranslation != word.exampleTranslation || note != word.note
        || partsOfSpeech != Set(word.partsOfSpeech) || groupIds != Self.userGroupIds(word)
    }

    private var formError: WordFormError? {
      WordFormError.resolve(saveError, word: wordText, meaning: meaning)
    }

    /// 保存を止め、直す欄へ移す。
    private func reject(_ error: WordRegistrationModel.RegistrationError, _ scroll: ScrollViewProxy) {
      saveError = error
      formError?.moveFocus(word: $wordFocused, meaning: $meaningFocused, scroll: scroll, language: language)
    }

    private var deleteButton: some View {
      MobilePressable(action: confirmDelete) { pressed in
        let shape = RoundedRectangle(cornerRadius: 11)
        AppText(.deleteThisWord, style: AppTextStyle(size: 15, weight: .w600))
          .foregroundStyle(palette.danger)
          .multilineTextAlignment(.center)
          .frame(maxWidth: .infinity)
          .padding(.vertical, 13)
          .background(shape.fill(pressed ? palette.dangerSoft : palette.surface))
          .overlay(shape.strokeBorder(palette.dangerLine, lineWidth: 1))
      }
    }

    private func confirmDelete() {
      MobileDeleteConfirmDialog.present(word, store: store, onDeleted: dismiss)
    }

    /// 保存するグループ。付け外ししていなければ nil(書き換えない)。
    /// 並びはグループの並び(作った順)にし、消えたグループの ID はこのとき落とす。
    private var editedGroupIds: [String]? {
      guard groupIds != Self.userGroupIds(word) else { return nil }
      return store.groups.map(\.id).filter(groupIds.contains)
    }

    private func save(_ scroll: ScrollViewProxy) async {
      let headword = normalizeHeadword(wordText)
      let trimmedMeaning = meaning.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !headword.isEmpty, !trimmedMeaning.isEmpty else {
        reject(.requiredFields, scroll)
        return
      }
      // 単語名を既存の単語に書き換えられると重複ができるため、登録時と同じく止める(自分自身は除く)。
      if let duplicate = await store.duplicate(of: headword, excluding: word.id) {
        reject(.duplicate(duplicate.word), scroll)
        return
      }
      // 書けなかったら閉じない(閉じると入力が失われる)。
      let saved = await store.update(
        word,
        WordEdit(
          word: headword,
          meaning: trimmedMeaning,
          ipa: ipa.trimmingCharacters(in: .whitespacesAndNewlines),
          // 編集前の並びを保ち、足した品詞だけ規定の順で後ろに置く(押した順で保存すると、付け外しだけでバッジの色が変わる)。
          partsOfSpeech: partsOfSpeech.ordered(basedOn: word.partsOfSpeech),
          exampleEn: exampleEn.trimmingCharacters(in: .whitespacesAndNewlines),
          exampleTranslation: exampleTranslation.trimmingCharacters(in: .whitespacesAndNewlines),
          groupIds: editedGroupIds,
          note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        ))
      if saved { dismiss() }
    }
  }
#endif

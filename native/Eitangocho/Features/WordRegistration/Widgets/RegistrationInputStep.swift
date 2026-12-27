import EitangochoData
import SwiftUI

/// ステップ 1: 英単語の入力(自動入力 or 手動入力へスキップ)。Flutter 版の RegistrationInputStep。
/// 辞書を引いている間も同じ画面のまま、上のカードの絵で読み込み中を見せる。
struct RegistrationInputStep: View {
  @Bindable var model: WordRegistrationModel
  let language: TranslationLanguage
  let errorMessage: String?
  var focus: FocusState<Bool>.Binding

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px

  var body: some View {
    let isLoading = model.step == .loading
    VStack(alignment: .leading, spacing: 0) {
      RegistrationCardPreview(word: model.word, language: language, isLoading: isLoading)
        .frame(height: px(168))
        .clipShape(RoundedRectangle(cornerRadius: px(AppDimensions.cardRadius)))
      if let registered = model.registeredWord, errorMessage == nil {
        RegisteredNotice(word: registered)
          .padding(.top, px(12))
      }
      Spacer().frame(height: px(18))
      Group {
        LabeledTextField(
          label: String(localized: .fieldWord), text: $model.word, hint: "apple",
          onSubmit: { Task { await model.autoFill() } }, focus: focus,
          fieldTrailing: {
            // 入力欄の高さに引き伸ばすので、ボタン自身の上下の余白は持たせない。
            AppFilledButton(label: String(localized: .autoFill), verticalPadding: 0, fillsHeight: true) {
              Task { await model.autoFill() }
            }
          })
        // エラーが出ても下のリンクが動かないよう、1 行分の場所を最初から空けておく(iOS と同じ)。
        ZStack(alignment: .topLeading) {
          AppText(" ", style: AppTextStyle(size: 12)).accessibilityHidden(true)
          if let errorMessage {
            AppText(errorMessage, style: AppTextStyle(size: 12)).foregroundStyle(colors.danger)
          }
        }
        .padding(.top, px(8))
        .padding(.bottom, px(6))
        SkipLink { model.skipToManual() }
      }
      .disabled(isLoading)
      .opacity(isLoading ? 0.5 : 1)
    }
  }
}

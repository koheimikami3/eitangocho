#if os(macOS)
  import SwiftUI

  /// 出題中のカードの下のボタンの段(答えを表示 / 忘れていた・覚えている)と注記(Flutter 版の QuizAnswerButtons)。
  ///
  /// 答えの前後で段の高さを変えない(カードの位置が変わらないように。iOS と同じ)。「答えを表示」は回答のボタンと
  /// 同じ位置に重ね、下の注記は答えの前は透明にして場所だけ取る。
  /// 「忘れていた」は iOS と同じ淡いアクセント色のボタンにする(主ボタンの「覚えている」より控えめに)。
  struct QuizAnswerButtons: View {
    let revealed: Bool
    /// 「忘れていた」で学習中に戻る単語か(学習済みの単語)。学習中の単語では一覧を移らないので、注記を出さない。
    let returnsToLearning: Bool
    let onReveal: () -> Void
    let onForgot: () -> Void
    let onKnew: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      VStack(spacing: px(8)) {
        ZStack {
          HStack(spacing: px(10)) {
            AppSoftButton(
              label: String(localized: .quizForgot), color: colors.accentOnSoft, background: colors.accentSoftButton,
              action: onForgot)
            AppFilledButton(
              label: String(localized: .quizRemembered), verticalPadding: 11, borderRadius: 12, expands: true,
              action: onKnew)
          }
          .opacity(revealed ? 1 : 0)
          .allowsHitTesting(revealed)
          if !revealed {
            AppFilledButton(
              label: String(localized: .showAnswer), verticalPadding: 11, borderRadius: 12, expands: true,
              action: onReveal)
          }
        }
        AppText(.quizForgotHint, style: AppTextStyle(size: 11))
          .foregroundStyle(colors.textSecondary)
          .multilineTextAlignment(.center)
          .opacity(revealed && returnsToLearning ? 1 : 0)
          .accessibilityHidden(!(revealed && returnsToLearning))
      }
    }
  }
#endif

#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版のクイズの結果の画面(成績・忘れていた単語の一覧・次の行動。Flutter 版の QuizResultView)。
  ///
  /// 次の行動は iOS と同じく「続ける」だけ。入口へ戻るのは画面右上の ×(QuizView が出題中と同じ部品で置く)。
  struct QuizResultView: View {
    let okCount: Int
    let forgotWords: [Word]
    /// 全部の回の一巡の案内(「一巡しました」か進み具合)。それ以外は nil。
    let cycleNote: String?
    let onContinue: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      VStack(spacing: 0) {
        // 見出しは右上の × と重ならないよう左に置く(iOS と同じ)。
        AppText(.quizCompleted, style: AppTextStyle(size: 22, weight: .w700))
          .foregroundStyle(colors.textPrimary)
          .frame(maxWidth: .infinity, alignment: .leading)
        QuizScoreCard(okCount: okCount, forgotCount: forgotWords.count, cycleNote: cycleNote)
          .padding(.top, px(12))
        if !forgotWords.isEmpty {
          Spacer().frame(height: px(16))
          QuizForgotList(words: forgotWords)
        }
        Spacer().frame(height: px(16))
        // ボタンは「続ける」1 つ(理由は iOS の MobileQuizResultView と同じ)。
        AppFilledButton(
          label: String(localized: .quizContinue), verticalPadding: 11, borderRadius: 12, expands: true,
          action: onContinue)
      }
      .multilineTextAlignment(.center)
    }
  }

  /// 成績。覚えていた数と忘れていた数を大きく出し、下に割合の帯を添える(iOS の MobileQuizScoreCard と同じ)。
  /// 色は出題中のボタンと同じ(青 = 覚えている、オレンジ = 忘れていた)。
  private struct QuizScoreCard: View {
    let okCount: Int
    let forgotCount: Int
    let cycleNote: String?

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 帯を伸ばし終えたか(画面が出たときに左から伸ばす)。
    @State private var filled = false

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: px(AppDimensions.cardRadius))
      VStack(alignment: .leading, spacing: 0) {
        HStack(spacing: px(16)) {
          number(okCount, label: String(localized: .quizResultRemembered), color: colors.accentOnSoft)
          number(forgotCount, label: String(localized: .quizResultForgot), color: colors.forgot)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(.quizSummary(okCount, forgotCount)))
        bar.padding(.top, px(8))
        if let cycleNote {
          AppText(cycleNote, style: AppTextStyle(size: 13, weight: .w600))
            .foregroundStyle(colors.accentOnSoft)
            .padding(.top, px(12))
        }
      }
      .multilineTextAlignment(.leading)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(EdgeInsets(top: px(10), leading: px(18), bottom: px(18), trailing: px(18)))
      .background(shape.fill(colors.surface))
      .appShadows(colors.elevation, in: shape, scale: px.factor)
      .onAppear {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.7).delay(0.15)) { filled = true }
      }
    }

    private func number(_ value: Int, label: String, color: Color) -> some View {
      HStack(alignment: .firstTextBaseline, spacing: px(8)) {
        AppText("\(value)", style: AppTextStyle(size: 30, weight: .w700, letterSpacing: 0))
          // 0 は色を付けない(無かったことを目立たせない)。
          .foregroundStyle(value == 0 ? colors.textAlpha(55) : color)
          .fixedSize()
        AppText(label, style: AppTextStyle(size: 13, weight: .w600))
          .foregroundStyle(colors.textSecondary)
          .lineLimit(1)
          .minimumScaleFactor(0.7)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var bar: some View {
      GeometryReader { geometry in
        let gap = okCount > 0 && forgotCount > 0 ? px(3) : 0
        let ok = (geometry.size.width - gap) * CGFloat(okCount) / CGFloat(max(okCount + forgotCount, 1))
        HStack(spacing: gap) {
          Rectangle().fill(colors.accent).frame(width: ok)
          Rectangle().fill(colors.forgotBar)
        }
        .mask(alignment: .leading) {
          Rectangle().frame(width: filled ? geometry.size.width : 0)
        }
      }
      .frame(height: px(8))
      .clipShape(Capsule())
      .accessibilityHidden(true)
    }
  }

  /// 忘れていた単語の一覧。文字の強弱は全単語の表に揃え、その場で発音を聞けるようにする(iOS と同じ)。
  private struct QuizForgotList: View {
    let words: [Word]

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: px(AppDimensions.cardRadius))
      // 学習中の単語だけなら一覧は移っていないので、「戻りました」は学習済みだった単語があるときだけ書く。
      let returned = words.contains(where: \.isLearned)
      SettingsSection(title: String(localized: returned ? .quizForgotWordsHeader : .quizForgotWords)) {
        VStack(spacing: 0) {
          ForEach(Array(words.enumerated()), id: \.offset) { index, word in
            HStack(spacing: px(8)) {
              HStack(alignment: .firstTextBaseline, spacing: px(12)) {
                AppText(word.word, style: AppTextStyle(size: 14, weight: .w700, letterSpacing: 0))
                  .foregroundStyle(colors.textPrimary)
                  .frame(width: px(130), alignment: .leading)
                AppText(word.meaning, style: AppTextStyle(size: 13))
                  .translationGlyphs(code: word.translationLanguage)
                  .foregroundStyle(colors.textAlpha(70))
                  .frame(maxWidth: .infinity, alignment: .leading)
              }
              PronunciationButton(word: word.word)
                // 行の高さは文字の分だけにする。
                .padding(.vertical, px(-6))
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, px(11))
            .padding(.trailing, px(12))
            // 区切り線は行と行の間だけ。最後の行にも引くとカードの下端と 2 本並んで太く見える。
            .overlay(alignment: .bottom) {
              if index < words.count - 1 { Rectangle().fill(colors.rowLine).frame(height: px(1)) }
            }
            .padding(.leading, px(18))
          }
        }
        .background(colors.surface)
        .clipShape(shape)
        .appShadows(colors.elevation, in: shape, scale: px.factor)
      }
    }
  }
#endif

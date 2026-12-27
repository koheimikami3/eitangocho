#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版のクイズの結果の画面(成績・忘れていた単語の一覧・次の行動。Flutter 版の MobileQuizResultView)。
  ///
  /// 次の行動は「続ける」だけ。入口へ戻るのは画面右上の ×(QuizViewMobile が出題中と同じ位置に置く)。
  /// 3.5.0 で「忘れた単語だけもう一度」「条件を変える」のボタンを消した(ボタンが多すぎたため。
  /// 「もう一度」はほとんど押されておらず、忘れた単語は学習中に戻るので「続ける」でまた出る)。
  struct MobileQuizResultView: View {
    let okCount: Int
    let forgotWords: [Word]
    /// 全部の回の一巡の案内(「一巡しました」か進み具合)。それ以外は nil。
    let cycleNote: String?
    let onContinue: () -> Void
    /// 広告の下の Pro への導線を押したとき。
    let onOpenPro: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      VStack(spacing: 0) {
        // 見出しは右上の ×(QuizViewMobile)と同じ段に置く。
        AppText(.quizCompleted, style: AppTextStyle(size: 22, weight: .w700))
          .foregroundStyle(palette.text)
          .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
          .padding(.trailing, 44)
        MobileQuizScoreCard(okCount: okCount, forgotCount: forgotWords.count, cycleNote: cycleNote)
          .padding(.top, 12)
        if !forgotWords.isEmpty {
          MobileQuizForgotList(words: forgotWords)
            .padding(.top, 16)
        }
        // 上の余白は広告自身が持ち、読み込めなければ高さごと消えて今のレイアウトに戻る(Flutter 版と同じ)。
        MobileQuizRectangleAd(onOpenPro: onOpenPro)
        Spacer().frame(height: 16)
        // ボタンは「続ける」1 つ。3.0.0 で忘れた単語があるときの主ボタンを「もう一度」にしたら、「続ける」で
        // 回を重ねる人が大きく減り(GA で続ける率 84% → 47%)、「もう一度」もほとんど押されなかった。
        MobileFilledButton(label: String(localized: .quizContinue), expands: true, action: onContinue)
      }
      .multilineTextAlignment(.center)
    }
  }

  /// 成績。覚えていた数と忘れていた数を大きく出し、下に割合の帯を添える。
  /// 色は出題中のボタンと同じ(青 = 覚えている、オレンジ = 忘れていた)。
  private struct MobileQuizScoreCard: View {
    let okCount: Int
    let forgotCount: Int
    let cycleNote: String?

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 帯を伸ばし終えたか(画面が出たときに左から伸ばす)。
    @State private var filled = false

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: 14)
      VStack(alignment: .leading, spacing: 0) {
        HStack(spacing: 16) {
          number(okCount, label: String(localized: .quizResultRemembered), color: palette.accentOnSoft)
          number(forgotCount, label: String(localized: .quizResultForgot), color: palette.forgot)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(.quizSummary(okCount, forgotCount)))
        bar.padding(.top, 8)
        if let cycleNote {
          AppText(cycleNote, style: AppTextStyle(size: 13, weight: .w600))
            .foregroundStyle(palette.accentOnSoft)
            .padding(.top, 12)
        }
      }
      .multilineTextAlignment(.leading)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(EdgeInsets(top: 10, leading: 16, bottom: 16, trailing: 16))
      .background(shape.fill(palette.surface))
      .appShadows(palette.elevation, in: shape, scale: 1)
      .onAppear {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.7).delay(0.15)) { filled = true }
      }
    }

    private func number(_ value: Int, label: String, color: Color) -> some View {
      // 縦に積むと、広告の下の「続ける」がタブバーに隠れやすくなるので 1 行に収める。
      HStack(alignment: .firstTextBaseline, spacing: 8) {
        AppText("\(value)", style: AppTextStyle(size: 30, weight: .w700, letterSpacing: 0))
          // 0 は色を付けない(無かったことを目立たせない)。
          .foregroundStyle(value == 0 ? palette.textAlpha(55) : color)
          .fixedSize()
        AppText(label, style: AppTextStyle(size: 13, weight: .w600))
          .foregroundStyle(palette.textAlpha(60))
          .lineLimit(1)
          .minimumScaleFactor(0.7)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var bar: some View {
      GeometryReader { geometry in
        let both = okCount > 0 && forgotCount > 0
        let width = geometry.size.width - (both ? 3 : 0)
        let ok = width * CGFloat(okCount) / CGFloat(max(okCount + forgotCount, 1))
        HStack(spacing: both ? 3 : 0) {
          Rectangle().fill(palette.accent).frame(width: ok)
          Rectangle().fill(palette.forgotBar)
        }
        .mask(alignment: .leading) {
          Rectangle().frame(width: filled ? geometry.size.width : 0)
        }
      }
      .frame(height: 8)
      .clipShape(Capsule())
      .accessibilityHidden(true)
    }
  }

  /// 忘れていた単語の一覧。文字の強弱は全単語の一覧に揃え、その場で発音を聞けるようにする。
  private struct MobileQuizForgotList: View {
    let words: [Word]

    @Environment(\.palette) private var palette

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: 14)
      // 学習中の単語だけなら一覧は移っていないので、「戻りました」は学習済みだった単語があるときだけ書く。
      let returned = words.contains(where: \.isLearned)
      MobileQuizEntranceGroup(title: String(localized: returned ? .quizForgotWordsHeader : .quizForgotWords)) {
        VStack(spacing: 0) {
          ForEach(Array(words.enumerated()), id: \.offset) { index, word in
            HStack(spacing: 8) {
              // 単語と訳を 1 行に並べる(2 行にすると、忘れた単語の数だけ「続ける」が下へ遠のくため)。
              HStack(alignment: .firstTextBaseline, spacing: 12) {
                AppText(word.word, style: AppTextStyle(size: 15, weight: .w700, letterSpacing: 0))
                  .foregroundStyle(palette.text)
                  .frame(width: 112, alignment: .leading)
                AppText(word.meaning, style: AppTextStyle(size: 13))
                  .translationGlyphs(code: word.translationLanguage)
                  .foregroundStyle(palette.textAlpha(70))
                  .frame(maxWidth: .infinity, alignment: .leading)
              }
              .frame(maxWidth: .infinity, alignment: .leading)
              MobilePronunciationButton(word: word.word, variant: .plain)
                // 押せる範囲は 44pt のまま、行の高さは文字の分だけにする。
                .padding(.vertical, -12)
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, 11)
            .padding(.trailing, 16)
            // 区切り線は行と行の間だけ。最後の行にも引くとカードの下端と 2 本並んで太く見える。
            .overlay(alignment: .bottom) {
              if index < words.count - 1 { Rectangle().fill(palette.rowLine).frame(height: 1) }
            }
            .padding(.leading, 16)
          }
        }
        .background(palette.surface)
        .clipShape(shape)
        .appShadows(palette.elevation, in: shape, scale: 1)
      }
    }
  }
#endif

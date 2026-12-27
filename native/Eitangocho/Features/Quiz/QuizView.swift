#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版のフラッシュクイズの画面(Flutter 版の QuizView)。局面で入口 / 出題 / 結果を出し分ける(入口は 2.18.0 から)。
  /// 出題方向は設定 quizDirection に従う(ja→en のときは表面 = 訳・裏面 = 英単語・IPA なし)。
  struct QuizView: View {
    let quiz: QuizModel
    let settings: SettingsStore
    /// 登録が 0 語のときの入口の「単語を登録」。
    let onRegister: () -> Void
    /// 登録が 0 語のときの入口の「単語セットから」。nil なら出さない。
    var onAddWordSet: (() -> Void)?

    @Environment(\.uiScale) private var px

    var body: some View {
      // プロトタイプ準拠で画面全体の縦横中央に置く。中身が画面より高いとき
      // (答えの表示 + 長い例文など)はスクロールにする。
      GeometryReader { geometry in
        ScrollView {
          content(cardHeight: cardHeight(in: geometry.size.height))
            // 出題中はカードを一回り大きく見せるため広くする(入口・結果は今までの幅のまま)。
            .frame(maxWidth: px(quiz.phase == .active ? 560 : 480))
            .frame(maxWidth: .infinity, minHeight: max(geometry.size.height - px(40), 0))
            .padding(px(20))
        }
        // 収まっているときは引っぱっても動かさない(スクロールは画面より高いときだけ)。
        .scrollBounceBehavior(.basedOnSize)
      }
      // 結果の画面の右上の ×(入口へ戻る。出題中と同じ部品。3.5.0 で「条件を変える」のボタンの代わり)。
      .overlay(alignment: .topTrailing) {
        if quiz.phase == .done {
          QuizQuitButton { quiz.showEntrance() }
            .padding(px(20))
        }
      }
    }

    /// 出題のカードの高さ。回答のボタンまでスクロールせずに収まる高さにする(低いウィンドウでは縮め、中身はカードの中で
    /// スクロールする)。中身の長さでは変えない(押す場所を毎回同じにするため)。
    private func cardHeight(in available: CGFloat) -> CGFloat {
      // 引いているのは、上下の余白 40・進み具合 46・間 28・回答のボタンと下の一言 70。
      min(max(available / px.factor - 184, 240), 400)
    }

    @ViewBuilder
    private func content(cardHeight: CGFloat) -> some View {
      switch quiz.phase {
      case .entrance:
        QuizEntrance(quiz: quiz, settings: settings, onRegister: onRegister, onAddWordSet: onAddWordSet)
      case .done:
        QuizResultView(
          okCount: quiz.okCount, forgotWords: quiz.forgotWords, cycleNote: quiz.cycleNote,
          onContinue: { quiz.continueRound() })
      case .active:
        if let word = quiz.current {
          ActiveQuiz(quiz: quiz, word: word, direction: settings.quizDirection, cardHeight: cardHeight)
        }
      }
    }
  }

  /// 出題中の回の案内・カード・回答ボタン。キー操作はここで受ける(Flutter 版の CallbackShortcuts + autofocus)。
  private struct ActiveQuiz: View {
    let quiz: QuizModel
    let word: Word
    let direction: QuizDirection
    let cardHeight: CGFloat

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focused: Bool

    var body: some View {
      // en→ja: 表面 = 英単語 + IPA、裏面 = 訳。ja→en: 表面 = 訳、裏面 = 英単語 + IPA。
      let isJaToEn = direction == .jaToEn
      VStack(spacing: 0) {
        header
        Spacer().frame(height: px(12))
        // 次の問題へ移るとき、今のカードを左へ払い、次のカードを手前に出す(iOS と同じ)。
        // 問題ごとに別のカードとして作り直し(id)、飛んでいく前のカードを上に重ねる(zIndex)。
        ZStack {
          QuizCard(
            front: isJaToEn ? word.meaning : word.word,
            ipa: word.ipa,
            answersInEnglish: isJaToEn,
            partsOfSpeech: word.partsOfSpeech,
            revealed: quiz.revealed,
            back: isJaToEn ? word.word : word.meaning,
            exampleEn: word.exampleEn,
            exampleTranslation: word.exampleTranslation,
            translationLanguage: word.translationLanguage,
            note: word.note,
            englishWord: word.word,
            height: cardHeight,
            onReveal: reveal)
          .id(quiz.index)
          .zIndex(-Double(quiz.index))
          .transition(cardTransition)
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.6), value: quiz.index)
        Spacer().frame(height: px(16))
        QuizAnswerButtons(
          revealed: quiz.revealed, returnsToLearning: word.isLearned,
          onReveal: reveal,
          onForgot: { Task { await quiz.answerForgot() } },
          onKnew: { Task { await quiz.answerKnew() } })
      }
      .focusable()
      .focused($focused)
      // キーを受けるためだけの焦点なので、焦点の枠は出さない。
      .focusEffectDisabled()
      .onKeyPress(phases: .down) { press in
        guard let key = QuizKey(press) else { return .ignored }
        // 答えの表示はボタンと同じくカードを裏返す(回答の動きは quiz.index の側で付ける)。
        let handled = withAnimation(revealAnimation) { quiz.handleKey(key) }
        return handled == nil ? .ignored : .handled
      }
      // Esc は × と同じく入口に戻る。
      .onExitCommand { quiz.showEntrance() }
      // 画面に入ったとき(入口・「続ける」から始めたとき)にすぐキーを受けられるようにする。
      .onAppear { focused = true }
    }

    /// 答えを表示するときの動き(カードを裏返す。iOS と同じ)。「視差効果を減らす」の人にはふわっと入れ替えるだけにする。
    private var revealAnimation: Animation { reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.45) }

    private func reveal() {
      guard !quiz.revealed else { return }
      withAnimation(revealAnimation) { quiz.reveal() }
    }

    /// カードの入れ替わり。今のカードは左へ傾きながら消え、次のカードは一回り小さい所から手前に出る。
    /// iPhone と違い画面の外まで距離があるので、途中で薄くして消す。「視差効果を減らす」の人にはふわっと入れ替えるだけにする。
    private var cardTransition: AnyTransition {
      if reduceMotion { return .opacity }
      return .asymmetric(
        insertion: .scale(scale: 0.94),
        removal: .modifier(
          active: QuizCardFlyOff(progress: 1, distance: px(320)), identity: QuizCardFlyOff(progress: 0, distance: 0)))
    }

    private var header: some View {
      VStack(spacing: px(4)) {
        HStack(spacing: px(8)) {
          AppText(quiz.roundLabel, style: AppTextStyle(size: 12))
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
          QuizQuitButton { quiz.showEntrance() }
        }
        HStack(spacing: px(10)) {
          QuizProgressBar(current: quiz.index + 1, total: quiz.questions.count)
          AppText("\(quiz.index + 1) / \(quiz.questions.count)", style: AppTextStyle(size: 12, weight: .w600))
            .monospacedDigit()
        }
      }
      .foregroundStyle(colors.textSecondary)
    }
  }

  /// 出題中の右上の ×(入口へ戻る)。ホバーで地を敷き、押せることを分からせる。
  private struct QuizQuitButton: View {
    let action: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: px(6))
      Image(systemName: "xmark")
        .font(.system(size: px(11), weight: .semibold))
        .foregroundStyle(isHovered ? colors.textPrimary : colors.textSecondary)
        .frame(width: px(24), height: px(24))
        .background(shape.fill(isHovered ? colors.rowHoverBackground : .clear))
        .hoverTap($isHovered, in: shape, action: action)
        .pointerStyle(.link)
        .help(Text(.quizQuit))
        .accessibilityLabel(Text(.quizQuit))
        .accessibilityAddTraits(.isButton)
    }
  }

  /// 払われるカードの位置。`progress` が 1 で、下端を軸に傾きながら左へ `distance` だけ飛んで消える。
  private struct QuizCardFlyOff: ViewModifier {
    let progress: CGFloat
    let distance: CGFloat

    func body(content: Content) -> some View {
      content
        .rotationEffect(.degrees(-10 * progress), anchor: .bottom)
        .offset(x: -distance * progress)
        .opacity(1 - progress)
    }
  }

  /// 出題中の進捗のバー。今の問題番号の割合をアクセント色で塗る(横に添える「4 / 4」と食い違わせない。iOS と同じ)。
  private struct QuizProgressBar: View {
    let current: Int
    let total: Int

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      let ratio = total > 0 ? min(CGFloat(current) / CGFloat(total), 1) : 0
      GeometryReader { geometry in
        ZStack(alignment: .leading) {
          Capsule().fill(colors.borderAlpha(10))
          Capsule().fill(colors.accent).frame(width: geometry.size.width * ratio)
        }
      }
      .frame(height: px(6))
      .animation(.easeOut(duration: 0.25), value: current)
      .accessibilityHidden(true)
    }
  }

  extension QuizKey {
    /// 押されたキーをクイズのキーに読み替える。修飾キー付きは受けない(Flutter の SingleActivator と同じ)。
    fileprivate init?(_ press: KeyPress) {
      guard press.modifiers.isDisjoint(with: [.command, .control, .option, .shift]) else { return nil }
      switch press.key {
      case .space: self = .space
      case .return: self = .enter
      // テンキーの Enter は Return と別の文字(ETX)で届く。
      case KeyEquivalent("\u{03}"): self = .numpadEnter
      case .leftArrow: self = .leftArrow
      case .rightArrow: self = .rightArrow
      case "1": self = .digit1
      case "2": self = .digit2
      default: return nil
      }
    }
  }
#endif

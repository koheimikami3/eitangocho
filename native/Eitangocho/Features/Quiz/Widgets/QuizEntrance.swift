#if os(macOS)
  import SwiftUI

  /// macOS 版のクイズの入口(2.18.0)。出題元・問題数・向きを選んで始める。
  ///
  /// 構成と決まりは iOS の MobileQuizEntrance と同じ(上のカードに、選んでいる出題元と開始ボタンを載せて主役にし、
  /// 条件は下の小さなチップにまとめる。開始ボタンには実際に出せる数を出す。選んだ条件は始めたときに覚える。鍵付きの項目(Pro)を押したら Pro 版の案内を出す)。
  /// macOS ではキーでも始められるよう、Return / Enter で開始ボタンと同じ動きをする。
  struct QuizEntrance: View {
    let quiz: QuizModel
    let settings: SettingsStore
    /// 登録が 0 語のときの「単語を登録」。
    let onRegister: () -> Void
    /// 登録が 0 語のときの「単語セットから」。nil なら出さない(辞書が訳を持たない言語)。
    var onAddWordSet: (() -> Void)?

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.purchase) private var purchase
    @Environment(\.appOverlay) private var overlay
    @Environment(\.analytics) private var analytics
    @FocusState private var focused: Bool

    /// 画面の上で選び直している間の出題元・問題数。始めるまでは保存しない(nil は保存した値を使う)。
    @State private var pickedSource: QuizSource?
    @State private var pickedCount: QuizQuestionCount?
    /// グループのチップに出すグループ。グループ以外の出題元を選んでいる間も、最後に選んだグループを出し続ける(iOS と同じ)。
    @State private var pickedGroup: QuizSource?

    var body: some View {
      // 購入状態がまだ分からない間(nil)は鍵を掛けず、保存した条件のまま見せる(iOS と同じ)。
      let proUnlocked = purchase.flatMap { $0.isProUnlockedKnown ? $0.proUnlocked : nil }
      let locksPro = proUnlocked == false
      let source = pickedSource ?? quiz.entranceSource(proUnlocked: proUnlocked)
      let count = pickedCount ?? quiz.entranceCount(proUnlocked: proUnlocked)
      if !quiz.hasAnyWords {
        // 登録が 0 語なら、出題元を選んでも出せるものが無いので登録へ案内する(学習中の空の画面と同じ 2 択。iOS と同じ)。
        LearningEmptyState(message: .quizNoWords, screen: .quiz, onRegister: onRegister, onAddWordSet: onAddWordSet)
      } else {
        let available = quiz.availableCount(source: source, count: count)
        let start: (() -> Void)? =
          available == 0 ? nil : { quiz.start(source: source, count: count, trigger: .tab) }
        VStack(spacing: px(24)) {
          startCard(source: source, count: count, available: available, start: start)
          VStack(alignment: .leading, spacing: px(18)) {
            group(.quizSourceHeader) {
              let groupSource = source.isGroup ? source : (pickedGroup ?? .bookmarks)
              ForEach([QuizSource.learning, .learned, groupSource, .all], id: \.self) { option in
                let lock = locksPro ? option.lockedOption : nil
                // グループを作っていれば、押すとブックマークと各グループから選ぶ(チップは 1 つのまま増やさない)。
                let picksGroup = option.isGroup && lock == nil && !quiz.groups.isEmpty
                QuizChip(
                  label: option.label(groups: quiz.groups), count: quiz.wordCount(option),
                  selected: option == source, locked: lock != nil, picksGroup: picksGroup
                ) { frame in
                  if let lock {
                    offerPro(lock)
                  } else if picksGroup {
                    showGroupMenu(below: frame, current: source)
                  } else {
                    pickedSource = option
                  }
                }
              }
            }
            group(.quizCountHeader) {
              ForEach(QuizQuestionCount.allCases, id: \.self) { option in
                let lock = locksPro ? option.lockedOption : nil
                QuizChip(label: String(localized: option.label), selected: option == count, locked: lock != nil) { _ in
                  if let lock { offerPro(lock) } else { pickedCount = option }
                }
              }
            }
            group(.quizDirectionHeader) {
              ForEach(QuizDirection.allCases, id: \.self) { option in
                QuizChip(
                  label: String(localized: option.label(settings.translationLanguage)),
                  selected: option == settings.quizDirection
                ) { _ in settings.setQuizDirection(option) }
              }
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        .focusable()
        .focused($focused)
        // キーを受けるためだけの焦点なので、焦点の枠は出さない(出題中と同じ)。
        .focusEffectDisabled()
        .onKeyPress(keys: [.return, KeyEquivalent("\u{03}")], phases: .down) { press in
          guard press.modifiers.isDisjoint(with: [.command, .control, .option, .shift]), let start else {
            return .ignored
          }
          start()
          return .handled
        }
        .onAppear { focused = true }
      }
    }

    /// 条件の欄(見出し + チップ)。
    private func group(_ title: LocalizedStringResource, @ViewBuilder chips: () -> some View) -> some View {
      VStack(alignment: .leading, spacing: px(8)) {
        AppText(title, style: AppTextStyle(size: 12, weight: .w700))
          .foregroundStyle(colors.textSecondary)
        FlowLayout(spacing: px(8), runSpacing: px(8)) { chips() }
      }
    }

    /// 選んでいる出題元と開始ボタンを載せたカード。
    private func startCard(
      source: QuizSource, count: QuizQuestionCount, available: Int, start: (() -> Void)?
    ) -> some View {
      let progress = count == .all ? quiz.cycleProgress(source) : nil
      let shape = RoundedRectangle(cornerRadius: px(AppDimensions.cardRadius))
      return VStack(spacing: 0) {
        Spacer(minLength: 0)
        AppText(source.label(groups: quiz.groups), style: AppTextStyle(size: 28, weight: .w700, letterSpacing: 0))
          .foregroundStyle(colors.textPrimary)
          .lineLimit(2)
          .minimumScaleFactor(0.7)
        AppText(.quizWordCount(quiz.wordCount(source)), style: AppTextStyle(size: 14))
          .foregroundStyle(colors.textSecondary)
          .padding(.top, px(6))
        // 全部のときの一巡の進み具合。カードの高さは一定なので、出ても下の条件は動かない。
        if let progress, progress.done < progress.total {
          AppText(.quizCycleProgress(progress.done, progress.total), style: AppTextStyle(size: 12))
            .foregroundStyle(colors.textSecondary)
            .padding(.top, px(4))
        }
        Spacer(minLength: px(12))
        // 0 語なら同じ位置・大きさの押せないボタンにする(出題元を切り替えても始める場所が変わらない)。
        if let start {
          AppFilledButton(
            label: String(localized: .quizStartCount(available)), verticalPadding: 11, borderRadius: 12,
            expands: true, action: start)
        } else {
          AppText(.quizSourceEmpty, style: AppTextStyle(size: 14, weight: .w600, height: 1.4))
            .foregroundStyle(colors.disabledButtonForeground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, px(11))
            .background(RoundedRectangle(cornerRadius: px(12)).fill(colors.disabledButton))
        }
      }
      .multilineTextAlignment(.center)
      .padding(px(18))
      .frame(maxWidth: .infinity, minHeight: px(200))
      .background(shape.fill(colors.surface).appShadows(colors.elevation, in: shape, scale: px.factor))
      .fixedSize(horizontal: false, vertical: true)
    }

    /// グループのチップの下に、ブックマークと各グループのメニューを出す(項目に語数を添える)。
    private func showGroupMenu(below frame: CGRect, current: QuizSource) {
      let options = [QuizSource.bookmarks] + quiz.groups.map { .group($0.id) }
      let items = options.map { option in
        AppOverlay.MenuItem(
          label: "\(option.label(groups: quiz.groups))  \(String(localized: .quizWordCount(quiz.wordCount(option))))",
          checked: option == current
        ) {
          pickedGroup = option
          pickedSource = option
        }
      }
      overlay?.showMenu(at: CGPoint(x: frame.minX, y: frame.maxY + px(4)), items: items, minWidth: max(frame.width / px.factor, 180))
    }

    private func offerPro(_ option: QuizLockedOption) {
      analytics.logQuizOptionLockedTapped(option)
      ProOfferDialog.present(purchase: purchase, source: .quiz, highlight: .quiz(option), overlay: overlay)
    }
  }

  /// 条件のチップ。選んでいるものは淡いアクセント色の地と文字にする(濃いアクセント色は開始ボタンだけに使う)。
  /// 文字の太さは選んでいてもいなくても同じにする(太さで幅が変わり、選ぶたびに隣がずれるため)。
  private struct QuizChip: View {
    let label: String
    /// 語数(出題元だけ)。
    var count: Int?
    let selected: Bool
    var locked = false
    /// 押すとグループを選ぶメニューが開くか。開くなら上下の矢印を添える(押しても即座に選ばれないことを示す)。
    var picksGroup = false
    /// 押したとき。チップの位置(ウィンドウの座標)を渡す(グループのメニューをチップの下に出すため)。
    let action: (CGRect) -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @State private var isHovered = false
    @State private var frame = CGRect.zero

    var body: some View {
      HStack(spacing: px(5)) {
        AppText(label, style: AppTextStyle(size: 13, weight: .w600))
          .foregroundStyle(selected ? colors.accentOnSoft : colors.textPrimary)
        if let count {
          AppText("\(count)", style: AppTextStyle(size: 12))
            .foregroundStyle(selected ? colors.accentOnSoft : colors.textSecondary)
        }
        if locked {
          Image(systemName: "lock.fill")
            .font(.system(size: px(10), weight: .semibold))
            .foregroundStyle(colors.textAlpha(40))
        } else if picksGroup {
          Image(systemName: "chevron.up.chevron.down")
            .font(.system(size: px(10), weight: .semibold))
            .foregroundStyle(selected ? colors.accentOnSoft : colors.textAlpha(55))
        }
      }
      .lineLimit(1)
      .padding(.horizontal, px(13))
      .padding(.vertical, px(7))
      .background(Capsule().fill(selected ? colors.accentSoftButton : colors.borderAlpha(isHovered ? 11 : 7)))
      .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0 }
      .hoverTap($isHovered, in: Capsule()) { action(frame) }
      .pointerStyle(.link)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(Text(verbatim: count.map { "\(label), \(String(localized: .quizWordCount($0)))" } ?? label))
      .accessibilityValue(Text(verbatim: locked ? "Pro" : ""))
      .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
      .accessibilityAction { action(frame) }
    }
  }
#endif

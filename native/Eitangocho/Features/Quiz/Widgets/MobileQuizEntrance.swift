#if os(iOS)
  import SwiftUI

  /// iOS 版のクイズの入口(2.18.0)。出題元・問題数・向きを選んで始める。
  ///
  /// 上に白いカードを 1 枚置き、選んでいる出題元と開始ボタンを載せて主役にする(試作)。条件は前回のものを覚えていて
  /// 毎回選び直す人は少ないので、下に小さなチップでまとめる。鍵付きの項目も隠さず並べる(Pro で何を選べるか分かるように)。
  /// 開始ボタンには実際に出せる数を出す(学習中が 7 語なら「7問で始める」)。
  /// 始めると 1 問目へ軽くフェードして切り替える(動きは QuizViewMobile の startTransition。
  /// カードがめくれて始まる動きは、要らないとして外した。2026-12-27 のユーザー判断)。
  /// 選んだ条件は始めたときに覚え、次に開いたときはその状態から始まる(QuizModel.start(source:count:trigger:))。
  /// 鍵付きの項目(Pro)を押したら、テーマカラーと同じ Pro の案内を出す。
  struct MobileQuizEntrance: View {
    let quiz: QuizModel
    let settings: SettingsStore
    let onRegister: () -> Void
    /// 登録が 0 語のときに単語セットのシートを開く。nil なら出さない。
    var onAddWordSet: (() -> Void)?

    @Environment(\.palette) private var palette
    @Environment(\.purchase) private var purchase
    @Environment(\.appOverlay) private var overlay
    @Environment(\.analytics) private var analytics

    /// 画面の上で選び直している間の出題元・問題数。始めるまでは保存しない(nil は保存した値を使う)。
    @State private var pickedSource: QuizSource?
    @State private var pickedCount: QuizQuestionCount?
    /// グループのタイルに出すグループ。グループ以外の出題元を選んでいる間も、最後に選んだグループを出し続ける。
    @State private var pickedGroup: QuizSource?

    var body: some View {
      // 購入状態がまだ分からない間(nil)は鍵を掛けず、保存した条件のまま見せる(テーマカラーと同じ)。
      // 分からないのを未購入として扱うと、Pro の人が読み込み前に始めたとき、保存した条件が無料の値で上書きされるため。
      let proUnlocked = purchase.flatMap { $0.isProUnlockedKnown ? $0.proUnlocked : nil }
      let locksPro = proUnlocked == false
      let source = pickedSource ?? quiz.entranceSource(proUnlocked: proUnlocked)
      let count = pickedCount ?? quiz.entranceCount(proUnlocked: proUnlocked)
      if !quiz.hasAnyWords {
        // 登録が 0 語なら、出題元を選んでも出せるものが無いので登録へ案内する。
        MobileLearningEmptyState(screen: .quiz, onRegister: onRegister, onAddWordSet: onAddWordSet)
        // 左右の余白は空の状態の側にもあるので、QuizViewMobile が付ける分を打ち消して学習中の画面と幅をそろえる。
        .padding(.horizontal, -20)
      } else {
        VStack(spacing: 22) {
          startCard(source: source, count: count)
          VStack(alignment: .leading, spacing: 16) {
            MobileQuizEntranceGroup(title: String(localized: .quizSourceHeader), inset: 0) {
              MobileQuizChipGrid(columns: 2) {
                let groupSource = source.isGroup ? source : (pickedGroup ?? .bookmarks)
                ForEach([QuizSource.learning, .learned, groupSource, .all], id: \.self) { option in
                  sourceChip(option, selected: option == source, lock: locksPro ? option.lockedOption : nil)
                }
              }
            }
            MobileQuizEntranceGroup(title: String(localized: .quizCountHeader), inset: 0) {
              MobileQuizChipGrid(columns: 4) {
                ForEach(QuizQuestionCount.allCases, id: \.self) { option in
                  let lock = locksPro ? option.lockedOption : nil
                  MobilePressable(action: {
                    if let lock { offerPro(lock) } else { pickedCount = option }
                  }) {
                    MobileQuizChip(label: String(localized: option.label), selected: option == count, locked: lock != nil)
                  }
                  .accessibilityValue(Text(verbatim: lock == nil ? "" : "Pro"))
                  .accessibilityAddTraits(option == count ? .isSelected : [])
                }
              }
            }
            MobileQuizEntranceGroup(title: String(localized: .quizDirectionHeader), inset: 0) {
              MobileQuizChipGrid(columns: 2) {
                ForEach(QuizDirection.allCases, id: \.self) { option in
                  let selected = option == settings.quizDirection
                  MobilePressable(action: { settings.setQuizDirection(option) }) {
                    MobileQuizChip(label: String(localized: option.label(settings.translationLanguage)), selected: selected)
                  }
                  .accessibilityAddTraits(selected ? .isSelected : [])
                }
              }
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
    }

    // MARK: - 始めるカード

    /// 選んでいる出題元と開始ボタンを載せたカード。
    private func startCard(source: QuizSource, count: QuizQuestionCount) -> some View {
      let available = quiz.availableCount(source: source, count: count)
      let progress = count == .all ? quiz.cycleProgress(source) : nil
      return MobileQuizStartCard {
        VStack(spacing: 0) {
          Spacer(minLength: 0)
          AppText(source.label(groups: quiz.groups), style: AppTextStyle(size: 28, weight: .w700, letterSpacing: 0))
            .foregroundStyle(palette.text)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
          AppText(.quizWordCount(quiz.wordCount(source)), style: AppTextStyle(size: 14))
            .foregroundStyle(palette.textAlpha(60))
            .padding(.top, 6)
          // 全部のときの一巡の進み具合。カードの高さは一定なので、出ても下の条件は動かない。
          if let progress, progress.done < progress.total {
            AppText(.quizCycleProgress(progress.done, progress.total), style: AppTextStyle(size: 12))
              .foregroundStyle(palette.textAlpha(60))
              .padding(.top, 4)
          }
          Spacer(minLength: 12)
          // 0 語なら同じ位置・大きさの押せないボタンにする(始める場所が変わらない)。理由は上の「0語」で分かる。
          MobileFilledButton(
            label: String(localized: available == 0 ? .quizSourceEmpty : .quizStartCount(available)), expands: true,
            action: available == 0 ? nil : {
              withAnimation(.easeOut(duration: 0.28)) { quiz.start(source: source, count: count, trigger: .tab) }
            })
        }
        .multilineTextAlignment(.center)
      }
    }

    // MARK: - 条件

    @ViewBuilder
    private func sourceChip(_ option: QuizSource, selected: Bool, lock: QuizLockedOption?) -> some View {
      let picksGroup = option.isGroup && lock == nil && !quiz.groups.isEmpty
      let chip = MobileQuizChip(
        label: option.label(groups: quiz.groups), count: quiz.wordCount(option), selected: selected,
        locked: lock != nil, picksGroup: picksGroup)
      Group {
        if picksGroup {
          // グループを作っていれば、押すとブックマークと各グループから選ぶ(チップは 1 つのまま増やさない)。
          Menu {
            ForEach([QuizSource.bookmarks] + quiz.groups.map { .group($0.id) }, id: \.self) { group in
              Toggle(isOn: isPicked(group, current: selected ? option : nil)) {
                Text(verbatim: "\(group.label(groups: quiz.groups))  \(String(localized: .quizWordCount(quiz.wordCount(group))))")
              }
            }
          } label: {
            chip
          }
        } else {
          MobilePressable(action: {
            if let lock { offerPro(lock) } else { pickedSource = option }
          }) { chip }
        }
      }
      .accessibilityLabel(
        Text(verbatim: "\(option.label(groups: quiz.groups)), \(String(localized: .quizWordCount(quiz.wordCount(option))))"))
      .accessibilityValue(Text(verbatim: lock == nil ? "" : "Pro"))
      .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// グループのメニューの項目を選んでいるか。選んだら出題元にする(選んでいるものを押し直しても外れない)。
    private func isPicked(_ group: QuizSource, current: QuizSource?) -> Binding<Bool> {
      Binding(
        get: { current == group },
        set: { _ in
          pickedGroup = group
          pickedSource = group
        })
    }

    private func offerPro(_ option: QuizLockedOption) {
      analytics.logQuizOptionLockedTapped(option)
      if let purchase {
        MobileProOfferSheet.present(purchase: purchase, source: .quiz, highlight: .quiz(option), overlay: overlay)
      }
    }
  }

  /// 始めるカードの面。出題のカードと同じ白い面にする。
  private struct MobileQuizStartCard<Content: View>: View {
    @ViewBuilder let content: Content

    @Environment(\.palette) private var palette

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: 14)
      content
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 200)
        .background(shape.fill(palette.surface).appShadows(palette.elevation, in: shape, scale: 1))
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  /// 条件のチップの並び。幅を揃えて、左右の端を上のカードに合わせる。
  /// 文字の長さなりの幅にすると、端がばらばらで 1 つだけ次の行に落ち、散らかって見えるため。
  private struct MobileQuizChipGrid<Content: View>: View {
    let columns: Int
    @ViewBuilder let content: Content

    var body: some View {
      LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) { content }
    }
  }

  /// 条件のチップ(押す動作は持たず、呼び出し元がボタンかメニューで包む)。
  /// 選んでいるものは淡いアクセント色の地と文字にする。濃いアクセント色は開始ボタンだけに使う(並ぶと競うため)。
  /// 文字の太さは選んでいてもいなくても同じにする(太さで幅が変わり、選ぶたびに隣がずれるため)。
  private struct MobileQuizChip: View {
    let label: String
    /// 語数(出題元だけ)。
    var count: Int?
    let selected: Bool
    var locked = false
    /// 押すとグループを選ぶメニューが開くか。開くなら上下の矢印を添える(押しても即座に選ばれないことを示す)。
    var picksGroup = false

    @Environment(\.palette) private var palette

    var body: some View {
      HStack(spacing: 5) {
        AppText(label, style: AppTextStyle(size: 13, weight: .w600))
          .foregroundStyle(selected ? palette.accentOnSoft : palette.text)
        if let count {
          AppText("\(count)", style: AppTextStyle(size: 12))
            .foregroundStyle(selected ? palette.accentOnSoft : palette.textAlpha(60))
        }
        if locked {
          MobileQuizLockMark()
        } else if picksGroup {
          Image(systemName: "chevron.up.chevron.down")
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(selected ? palette.accentOnSoft : palette.textAlpha(55))
        }
      }
      .lineLimit(1)
      // 幅が決まっているので、長いグループ名や訳の言語の名前は縮めて収める。
      .minimumScaleFactor(0.75)
      .padding(.horizontal, 8)
      .padding(.vertical, 10)
      .frame(maxWidth: .infinity)
      .background(MobileChoiceChipBackground(isSelected: selected, idleFill: palette.surface))
      .contentShape(Capsule())
    }
  }

  /// Pro の項目の鍵。
  private struct MobileQuizLockMark: View {
    @Environment(\.palette) private var palette

    var body: some View {
      Image(systemName: "lock.fill")
        .font(.system(size: 10, weight: .semibold))
        .foregroundStyle(palette.textAlpha(40))
        .accessibilityHidden(true)
    }
  }

  /// 入口と結果の欄(見出し + 中身)。
  struct MobileQuizEntranceGroup<Content: View>: View {
    let title: String
    /// 見出しの左右の余白。角丸のカードの上に置くときは、角の分だけ内側へ寄せる。
    var inset: CGFloat = 14
    @ViewBuilder let content: () -> Content

    @Environment(\.palette) private var palette

    var body: some View {
      VStack(alignment: .leading, spacing: 8) {
        AppText(title, style: AppTextStyle(size: 12, weight: .w700))
          .foregroundStyle(palette.textAlpha(60))
          .padding(.horizontal, inset)
        content()
      }
    }
  }
#endif

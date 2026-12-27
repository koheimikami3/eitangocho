#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版の全単語リストの 1 行(Flutter 版の MobileWordRow)。
  ///
  /// macOS 版は 8 列の表だが iPhone の幅では成り立たないため、チェック / 単語 + IPA + 品詞・訳 / 発音 の 1 行にまとめる。
  /// 語を探す画面なので、カードにはせず詰まった一覧のまま、文字・品詞・発音の見た目だけを学習中のカードと揃える。
  struct MobileWordRow: View {
    let word: Word
    let showIpa: Bool
    /// 覚えた回数を訳の下の行に出すか(覚えた回数で並べているときだけ、並びの根拠として見せる)。
    var showCorrectCount = false
    let onToggleLearned: (Bool) -> Void
    let onToggleBookmark: (Bool) -> Void
    let onTap: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.openPronunciation) private var openPronunciation

    var body: some View {
      MobilePressable(style: .row, action: onTap) { pressed in
        HStack(spacing: 0) {
          // チェックの操作は行のタップ(編集)に伝えない。
          MobileLearnedCheckbox(value: word.isLearned)
            // 押し損ねると行のタップで編集が開くので、画面の左端から文字の手前まで、縦は 44pt 以上を押せるようにする。
            .padding(.leading, 16)
            .padding(.trailing, 12)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .onTapGesture { onToggleLearned(!word.isLearned) }
            // 広げた分で行が高くならないよう、縦の余白は高さに数えない。
            .padding(.vertical, -12)
          VStack(alignment: .leading, spacing: 3) {
            // 品詞は IPA の後ろに続けて置き、訳の行は幅いっぱいを使わせる(訳の横だと品詞が多いほど訳が省略される)。
            // 単語・IPA と並ばないときは品詞だけ次の行に回す。右寄せにしないのは、次の行に回ったときに位置が飛ぶため。
            FlowLayout(spacing: 8, runSpacing: 3, centersInRow: true) {
              MobileWordAndIpa(
                word: word.word, ipa: showIpa && !word.ipa.isEmpty ? word.ipa : nil, isLearned: word.isLearned)
              MobilePosBadge(partsOfSpeech: word.partsOfSpeech)
            }
            AppText(word.meaning, style: AppTextStyle(size: 14))
              .translationGlyphs(code: word.translationLanguage)
              .foregroundStyle(palette.textAlpha(70))
              .lineLimit(1)
            // 単語の横に並べると単語の長さ次第で位置が揃わないため、常に独立した行にする。
            if showCorrectCount {
              AppText(.correctCount(word.correctCount), style: AppTextStyle(size: 11, weight: .w600))
                .foregroundStyle(palette.accentOnSoft)
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          // 🔖 は付けた語にだけ出す(空の印が全行に並ぶと、アイコンばかりが目立つため)。付けるのは行の長押しか編集画面から。
          if word.isBookmarked {
            // 🔊 と組に見えるよう、品詞との間を 🔊 との間と同じだけ空ける。
            Spacer().frame(width: 8)
            MobileBookmarkButton(isBookmarked: true, onToggle: onToggleBookmark)
          }
          // 🔖 と並ぶときは、離れすぎないよう 🔊 の左の余白を詰める。タップ領域は行の右の余白まで広げて補う。
          MobilePronunciationButton(
            word: word.word, variant: .plain,
            iconTapWidth: word.isBookmarked ? 24 : MobilePronunciationButton.minTapTarget, trailingTapInset: 16)
        }
        .padding(.vertical, 11)
        .background(pressed ? palette.pressBackground : palette.surface)
        // 区切り線は単語の左端から引く(端から端まで引くと表のように硬く見えるため)。
        .overlay(alignment: .bottom) {
          Rectangle().fill(palette.rowLine).frame(height: 1).padding(.leading, 50)
        }
      }
      // 行全体が 1 つのボタンとして読まれ、中のチェックと 🔊 を個別に選べないので、状態は値で、操作はアクションで伝える。
      .accessibilityValue(Text(word.isLearned ? .quizSourceLearned : .quizSourceLearning))
      .accessibilityAction(named: Text(word.isLearned ? .markLearning : .markLearned)) {
        onToggleLearned(!word.isLearned)
      }
      .accessibilityAction(named: Text(.listenPronunciation)) { openPronunciation(word.word) }
      .contextMenu {
        Button {
          onToggleBookmark(!word.isBookmarked)
        } label: {
          Label {
            Text(word.isBookmarked ? .removeBookmark : .addBookmark)
          } icon: {
            Image(uiImage: BookmarkIcon.menuImage(filled: word.isBookmarked))
          }
        }
      }
    }
  }

  /// 単語と IPA を 1 行に並べる。行の幅に収まらないときは、単語は省略せず(長ければ折り返す)、
  /// 補助情報の IPA を末尾から省略する。横幅は中身の分だけ取る(品詞を同じ行に並べられるかの判定に使うため)。
  private struct MobileWordAndIpa: View {
    let word: String
    /// nil なら IPA を出さない。
    let ipa: String?
    /// 覚えた単語は文字を薄くし、まだの単語を目立たせる(行の地は変えない。覚えた単語が多いと一覧がまだらになるため)。
    let isLearned: Bool

    @Environment(\.palette) private var palette

    var body: some View {
      HStack(alignment: .firstTextBaseline, spacing: 7) {
        AppText(word, style: AppTextStyle(size: 16, weight: .w700, letterSpacing: 0))
          .foregroundStyle(isLearned ? palette.textAlpha(60) : palette.text)
          // 単語の幅を先に確定させて、残りを IPA に渡す。
          .layoutPriority(1)
        if let ipa {
          AppText(ipa, style: AppTextStyle(size: 13, family: .ipa))
            // 45% では白地で 3.4:1 と薄いので、4.5:1 を満たす 55% にする。
            .foregroundStyle(palette.textAlpha(55))
            .lineLimit(1)
        }
      }
    }
  }
#endif

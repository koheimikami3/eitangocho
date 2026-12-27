#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版のクイズカード。iOS の MobileQuizCard と同じく、裏返して答えを見る。
  ///
  /// 高さは一定にし、答えの表示で位置と大きさを変えない(押す場所を毎回同じにするため)。
  /// 表は問いだけを中央に大きく置き、裏は左揃えで上に問い、その下に答えを大きく出す。収まらないときは裏の中でスクロールする。
  /// 答えた後に迷わないよう、表へは戻さない。発音は、答えの前に押すと訳が見えることがあるので裏にだけ置く。
  struct QuizCard: View {
    let front: String
    /// 英単語の IPA(空なら出さない)。
    let ipa: String
    /// 英単語が答えの側か(ja→en)。IPA は英単語に添えるので、表には出さず裏の答えの下に出す。
    let answersInEnglish: Bool
    let partsOfSpeech: [PartOfSpeech]
    let revealed: Bool
    let back: String
    let exampleEn: String
    let exampleTranslation: String
    /// 訳の言語の保存値(漢字の字形を決める)。
    let translationLanguage: String
    /// 単語のメモ。裏の例文の下に出す(空なら出さない)。
    let note: String
    /// 発音の対象(表裏に関わらず常に英単語)。
    let englishWord: String
    /// カードの高さ(倍率を掛ける前)。画面の側が、回答のボタンまで収まる高さを決める。
    let height: CGFloat
    /// 表を押したとき。
    let onReveal: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let inset: CGFloat = 28

    var body: some View {
      ZStack {
        face { QuizCardScroll(alignment: .center) { question } }
          .onTapGesture(perform: onReveal)
          .modifier(CardFace(progress: revealed ? 1 : 0, isBack: false, rotates: !reduceMotion))
        face {
          VStack(spacing: 0) {
            QuizCardScroll(alignment: .topLeading) { answer }
            // 中身と一緒にスクロールさせず下に固定する。長い訳でも文字と重ならず、押す場所がいつも同じになる。
            HStack {
              Spacer(minLength: 0)
              PronunciationButton(word: englishWord, size: 34)
            }
            .padding(.horizontal, px(18))
            .padding(.bottom, px(14))
          }
        }
        .modifier(CardFace(progress: revealed ? 1 : 0, isBack: true, rotates: !reduceMotion))
      }
      .frame(height: px(height))
    }

    private func face(@ViewBuilder content: () -> some View) -> some View {
      let shape = RoundedRectangle(cornerRadius: px(AppDimensions.cardRadius))
      return content()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(shape.fill(colors.surface))
        .clipShape(shape)
        .contentShape(shape)
        .appShadows(colors.elevation, in: shape, scale: px.factor)
    }

    // MARK: - 表

    private var question: some View {
      VStack(spacing: px(14)) {
        AppText(front, style: AppTextStyle(size: Self.frontSize(front), weight: .w700, letterSpacing: 0))
          .translationGlyphs(code: translationLanguage)
          .foregroundStyle(colors.textPrimary)
        if !ipa.isEmpty && !answersInEnglish {
          AppText(ipa, style: AppTextStyle(size: 17, family: .ipa))
            .foregroundStyle(colors.textAlpha(55))
        }
      }
      .multilineTextAlignment(.center)
      .padding(.horizontal, px(Self.inset))
      .padding(.vertical, px(32))
    }

    // MARK: - 裏

    private var answer: some View {
      VStack(alignment: .leading, spacing: 0) {
        // 問いは控えめに残し、答えを主役にする(学習中のカードの裏と同じ)。
        AppText(front, style: AppTextStyle(size: 17, weight: .w600, letterSpacing: 0))
          .translationGlyphs(code: translationLanguage)
          .foregroundStyle(colors.textSecondary)
        if !answersInEnglish { backIpa }
        AppText(back, style: AppTextStyle(size: Self.backSize(back), weight: .w700, height: 1.4, letterSpacing: 0))
          .translationGlyphs(code: translationLanguage)
          .foregroundStyle(colors.textPrimary)
          .padding(.top, px(18))
        if answersInEnglish { backIpa }
        PosBadge(partsOfSpeech: partsOfSpeech).padding(.top, px(8))
        if !Self.trimmed(exampleEn).isEmpty {
          AppText(exampleEn, style: AppTextStyle(size: 15, height: 1.5))
            .foregroundStyle(colors.textAlpha(80))
            .padding(.top, px(22))
          if !Self.trimmed(exampleTranslation).isEmpty {
            AppText(exampleTranslation, style: AppTextStyle(size: 13, height: 1.5))
              .translationGlyphs(code: translationLanguage)
              .foregroundStyle(colors.textSecondary)
              .padding(.top, px(6))
          }
        }
        if !Self.trimmed(note).isEmpty {
          AppText(Self.trimmed(note), style: AppTextStyle(size: 13, height: 1.5))
            .foregroundStyle(colors.textSecondary)
            .padding(.top, px(16))
        }
      }
      .multilineTextAlignment(.leading)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(EdgeInsets(top: px(26), leading: px(Self.inset), bottom: px(16), trailing: px(Self.inset)))
    }

    @ViewBuilder
    private var backIpa: some View {
      if !ipa.isEmpty {
        AppText(ipa, style: AppTextStyle(size: 14, family: .ipa))
          .foregroundStyle(colors.textAlpha(55))
          .padding(.top, px(4))
      }
    }

    private static func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// 表の文字の大きさ。訳→英語の向きで表に出る長い訳は、画面を占領しないよう段階的に小さくする。
    private static func frontSize(_ text: String) -> CGFloat {
      switch text.count {
      case ...12: 38
      case ...30: 28
      default: 22
      }
    }

    /// 裏の答えの文字の大きさ。訳が多い単語でも例文まで見えるよう、長いほど小さくする。
    private static func backSize(_ text: String) -> CGFloat {
      switch text.count {
      case ...12: 26
      case ...30: 22
      default: 18
      }
    }
  }

  /// カードの中身。収まらないときだけスクロールし、下に続きがある間は下端の文字を地の色へ溶かす(iOS と同じ)。
  /// 収まるときにスクロールの部品を使わないのは、macOS のスクロールは AppKit の部品で、裏返す回転が正しく掛からないことがあるため。
  private struct QuizCardScroll<Content: View>: View {
    let alignment: Alignment
    @ViewBuilder let content: Content

    @Environment(\.uiScale) private var px
    @State private var moreBelow = false

    var body: some View {
      ViewThatFits(in: .vertical) {
        content.frame(maxWidth: .infinity)
        ScrollView { content.frame(maxWidth: .infinity) }
          .scrollBounceBehavior(.basedOnSize)
          // スクロールバーをカードの角丸から離す。
          .contentMargins(.vertical, px(14), for: .scrollIndicators)
          .onScrollGeometryChange(for: Bool.self) { scroll in
            scroll.contentOffset.y + scroll.containerSize.height < scroll.contentSize.height - 1
          } action: { _, isMore in
            moreBelow = isMore
          }
          .mask {
            VStack(spacing: 0) {
              Rectangle()
              LinearGradient(
                colors: [.black, .black.opacity(moreBelow ? 0 : 1)], startPoint: .top, endPoint: .bottom
              )
              .frame(height: px(48))
            }
            .animation(.easeOut(duration: 0.2), value: moreBelow)
          }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
    }
  }
#endif

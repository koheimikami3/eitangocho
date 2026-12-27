#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版のクイズカード。学習中のカード(MobileWordCard)と同じく、裏返して答えを見る(試作)。
  ///
  /// 出題中の画面の、上の進み具合と下のボタンの間いっぱいの高さに広げる(2.18.0 の試作)。
  /// カードの位置と大きさを答えの表示や広告の帯の有無で変えず、押す場所を毎回同じにするため。
  /// 表は問いだけを縦中央に大きく置く。裏は左揃えで、上に問い、その下に答えを大きく出す。
  /// 単語の位置が中身の長さで変わらないよう、裏は上から並べる。収まらないときは裏の中でスクロールする。
  /// 裏返すのは「答えを表示」でもカードのどこを押してもよい。答えた後に迷わないよう、表へは戻さない。
  ///
  /// 発音は裏の右下に置く(学習中のカードと同じ場所)。表に置かないのは、発音を Google 翻訳で開くことがあり、
  /// 答えの前に押せると訳が見えてしまうため。
  struct MobileQuizCard: View {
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
    /// 表を押したとき。
    let onReveal: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
      ZStack {
        face {
          MobileQuizCardScroll(alignment: .center) { question }
        }
        .onTapGesture(perform: onReveal)
        .modifier(CardFace(progress: revealed ? 1 : 0, isBack: false, rotates: !reduceMotion))
        face {
          VStack(spacing: 0) {
            MobileQuizCardScroll(alignment: .topLeading) { answer }
            // 中身と一緒にスクロールさせず下に固定する。長い訳でも文字と重ならず、押す場所がいつも同じになる。
            HStack {
              Spacer(minLength: 0)
              MobilePronunciationButton(word: englishWord, variant: .plain)
            }
            .padding(.horizontal, Self.inset)
            .padding(.bottom, 10)
          }
        }
        .modifier(CardFace(progress: revealed ? 1 : 0, isBack: true, rotates: !reduceMotion))
      }
    }

    private static let inset: CGFloat = 24

    private func face(@ViewBuilder content: () -> some View) -> some View {
      let shape = RoundedRectangle(cornerRadius: 14)
      return content()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(shape.fill(palette.surface))
        .clipShape(shape)
        .contentShape(shape)
        .appShadows(palette.elevation, in: shape, scale: 1)
    }

    // MARK: - 表

    private var question: some View {
      VStack(spacing: 14) {
        AppText(front, style: AppTextStyle(size: Self.frontSize(front), weight: .w700, letterSpacing: 0))
          .translationGlyphs(code: translationLanguage)
          .foregroundStyle(palette.text)
        if !ipa.isEmpty && !answersInEnglish {
          AppText(ipa, style: AppTextStyle(size: 17, family: .ipa))
            // 45% では白地で 3.4:1 と薄いので、4.5:1 を満たす 55% にする。
            .foregroundStyle(palette.textAlpha(55))
        }
      }
      .multilineTextAlignment(.center)
      .padding(.horizontal, Self.inset)
      .padding(.vertical, 32)
    }

    // MARK: - 裏

    private var answer: some View {
      VStack(alignment: .leading, spacing: 0) {
        // 問いは控えめに残し、答えを主役にする(学習中のカードの裏と同じ)。
        AppText(front, style: AppTextStyle(size: 17, weight: .w600, letterSpacing: 0))
          .translationGlyphs(code: translationLanguage)
          .foregroundStyle(palette.textAlpha(60))
        if !answersInEnglish { backIpa }
        AppText(back, style: AppTextStyle(size: Self.backSize(back), weight: .w700, height: 1.4, letterSpacing: 0))
          .translationGlyphs(code: translationLanguage)
          .foregroundStyle(palette.text)
          .padding(.top, 20)
        if answersInEnglish { backIpa }
        MobilePosBadge(partsOfSpeech: partsOfSpeech).padding(.top, 8)
        if !Self.trimmed(exampleEn).isEmpty {
          AppText(exampleEn, style: AppTextStyle(size: 16, height: 1.5))
            .foregroundStyle(palette.textAlpha(80))
            .padding(.top, 24)
          if !Self.trimmed(exampleTranslation).isEmpty {
            AppText(exampleTranslation, style: AppTextStyle(size: 14, height: 1.5))
              .translationGlyphs(code: translationLanguage)
              .foregroundStyle(palette.textAlpha(60))
              .padding(.top, 6)
          }
        }
        if !Self.trimmed(note).isEmpty {
          AppText(Self.trimmed(note), style: AppTextStyle(size: 14, height: 1.5))
            .foregroundStyle(palette.textAlpha(60))
            .padding(.top, 16)
        }
      }
      .multilineTextAlignment(.leading)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(EdgeInsets(top: 26, leading: Self.inset, bottom: 16, trailing: Self.inset))
    }

    @ViewBuilder
    private var backIpa: some View {
      if !ipa.isEmpty {
        AppText(ipa, style: AppTextStyle(size: 14, family: .ipa))
          .foregroundStyle(palette.textAlpha(55))
          .padding(.top, 4)
      }
    }

    private static func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// 表の文字の大きさ。単語は大きく見せ、訳→英語の向きで表に出る長い訳(「収容する,泊める / 対応する」など)は
    /// 画面を占領しないよう段階的に小さくする。
    static func frontSize(_ text: String) -> CGFloat {
      switch text.count {
      case ...12: 38
      case ...30: 28
      default: 22
      }
    }

    /// 裏の答えの文字の大きさ。訳が多い単語でも例文まで見えるよう、長いほど小さくする。
    private static func backSize(_ text: String) -> CGFloat {
      switch text.count {
      case ...12: 28
      case ...30: 23
      default: 19
      }
    }
  }

  /// カードの中身。収まらないときだけスクロールし、下に続きがある間は下端の文字を地の色へ溶かす(最後まで読むと消える)。
  /// iOS のスクロールバーは動かしている間しか出ず、文字が下端で切れているだけだとカードからはみ出しているように見えたため。
  private struct MobileQuizCardScroll<Content: View>: View {
    let alignment: Alignment
    @ViewBuilder let content: Content

    @State private var moreBelow = false

    /// 下に続きがあるときに、下端をぼかす高さ。
    private var fadeHeight: CGFloat { 48 }

    var body: some View {
      GeometryReader { geometry in
        ScrollView {
          content.frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: alignment)
        }
        .scrollBounceBehavior(.basedOnSize)
        .modifier(MobileQuizCardEdgeEffectOff())
        // スクロールバーをカードの角丸から離す(端いっぱいだと、丸い角に沿わず切れて見えたため)。
        .contentMargins(.vertical, 14, for: .scrollIndicators)
        .contentMargins(.trailing, 2, for: .scrollIndicators)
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
            .frame(height: fadeHeight)
          }
          .animation(.easeOut(duration: 0.2), value: moreBelow)
        }
      }
    }
  }

  /// iOS 26 がスクロールの端に付けるぼかしを切る。カードを回している間は端の位置を取り違え、
  /// 中央の文字までぼけて見えるため(下端は MobileQuizCardScroll が自分で溶かしている)。
  private struct MobileQuizCardEdgeEffectOff: ViewModifier {
    func body(content: Content) -> some View {
      if #available(iOS 26, *) {
        content.scrollEdgeEffectHidden(true, for: .all)
      } else {
        content
      }
    }
  }
#endif

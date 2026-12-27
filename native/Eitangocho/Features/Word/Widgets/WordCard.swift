#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版の学習中カード 1 枚。iOS の MobileWordCard と同じく、単語カードのように裏返して訳を見る。
  ///
  /// 表は単語・IPA・品詞・例文、裏は訳と例文の訳。ボタン以外のどこを押しても裏返る。
  /// 発音は、裏返しても位置が変わらないよう両面とも右下に置く。編集は裏の右上か右クリックのメニューから開く。
  /// 高さは表に合わせ、裏は訳が長いほど文字を小さくして収める(CardFaces)。裏返しても下のカードが動かないようにするため。
  /// どちらの面かはカードの中に持つ(画面を切り替えたら戻ってよい)。
  struct WordCard: View {
    let word: Word
    /// IPA を出すか(設定 showIpa。word.ipa が空なら出さない)。
    let showIpa: Bool
    /// 「覚えた」を押した直後か(チェックを付けて見せる。カードを払う動きは一覧の側が付ける)。
    let checked: Bool
    let onLearned: () -> Void
    let onEdit: () -> Void
    let onFlip: () -> Void
    /// 右クリックのメニューを開く(押した位置を受け取る)。
    let onContextMenu: (CGPoint) -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false
    @State private var isHovered = false

    /// ホバー中の影。通常の影に、下へ広く落ちる影を 1 枚足す。
    private var hoverShadow: [AppShadow] {
      colors.elevation + [AppShadow(color: Color(argb: 0x1410_1828), blurRadius: 16, spread: -4, y: 6)]
    }

    var body: some View {
      CardFaces {
        front.modifier(CardFace(progress: revealed ? 1 : 0, isBack: false, rotates: !reduceMotion))
        back.modifier(CardFace(progress: revealed ? 1 : 0, isBack: true, rotates: !reduceMotion))
      }
      .hoverTap($isHovered, in: Rectangle(), action: flip)
      .overlay(RightClickArea(action: onContextMenu))
    }

    // MARK: - 表

    private var front: some View {
      face(
        // この端末の設定ではなく単語自身の訳の言語で文言を決める。
        accessibilityLabel: Text(
          TranslationLanguage.fromStorageCode(word.translationLanguage).showMeaningShortLabel)
      ) {
        VStack(alignment: .leading, spacing: 0) {
          AppText(word.word, style: AppTextStyle(size: wordSize, weight: .w700, height: 1.25, letterSpacing: 0))
            .foregroundStyle(colors.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
          if showIpa && !word.ipa.isEmpty {
            // IPA は補助情報なので 1 行に留め、足りなければ縮める。
            AppText(word.ipa, style: AppTextStyle(size: 14, family: .ipa))
              .foregroundStyle(colors.textAlpha(55))
              .lineLimit(1)
              .minimumScaleFactor(0.65)
              .padding(.top, px(4))
          }
          PosBadge(partsOfSpeech: word.partsOfSpeech).padding(.top, px(8))
          if hasExample {
            AppText(word.exampleEn, style: AppTextStyle(size: 13, height: 1.5))
              .foregroundStyle(colors.textAlpha(70))
              .fixedSize(horizontal: false, vertical: true)
              .padding(.top, px(10))
          }
          Spacer(minLength: px(12))
          footer
        }
      }
    }

    // MARK: - 裏

    /// 大きい順に並べ、表の高さに収まる最初のものを使う。
    private var back: some View {
      ViewThatFits(in: .vertical) {
        back(shrink: 0)
        back(shrink: 1)
        back(shrink: 2)
        back(shrink: 3)
      }
    }

    /// `shrink` は訳の文字を何 pt 縮めるか。例文の訳はもともと小さいので、いちばん縮めるときだけ 1pt 下げる。
    private func back(shrink: CGFloat) -> some View {
      face(accessibilityLabel: Text(verbatim: word.word)) {
        VStack(alignment: .leading, spacing: 0) {
          HStack(spacing: px(4)) {
            // どの単語の訳かを見失わないよう、裏にも小さく出す。
            AppText(word.word, style: AppTextStyle(size: 13, weight: .w600, letterSpacing: 0))
              .foregroundStyle(colors.textSecondary)
              .frame(maxWidth: .infinity, alignment: .leading)
            CardTextButton(label: String(localized: .edit), action: onEdit)
          }
          AppText(word.meaning, style: AppTextStyle(size: 17 - shrink, weight: .w700, height: 1.4))
            .translationGlyphs(code: word.translationLanguage)
            .foregroundStyle(colors.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, px(6))
          if !word.exampleTranslation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            AppText(word.exampleTranslation, style: AppTextStyle(size: 13 - (shrink == 3 ? 1 : 0), height: 1.5))
              .translationGlyphs(code: word.translationLanguage)
              .foregroundStyle(colors.textAlpha(70))
              .fixedSize(horizontal: false, vertical: true)
              .padding(.top, px(8))
          }
          Spacer(minLength: px(12))
          footer
        }
      }
    }

    // MARK: - 共通

    private func face(accessibilityLabel: Text, @ViewBuilder content: () -> some View) -> some View {
      let shape = RoundedRectangle(cornerRadius: px(12))
      return content()
        .padding(EdgeInsets(top: px(16), leading: px(18), bottom: px(12), trailing: px(18)))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
          shape.fill(colors.surface)
            .appShadows(isHovered ? hoverShadow : colors.elevation, in: shape, scale: px.factor)
            // 裏返す操作は読み上げからも押せるよう、地にボタンの役割を持たせる。
            .accessibilityElement()
            .accessibilityLabel(accessibilityLabel)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { flip() }
        }
    }

    /// 下段(両面で同じ)。文字・アイコンの端が本文の端に揃うよう、ボタンの余白の分だけ外へ出す。
    private var footer: some View {
      HStack(spacing: 0) {
        CardTextButton(
          label: String(localized: .rememberedCheck), systemImage: "checkmark", filled: checked,
          action: checked ? {} : onLearned)
        Spacer(minLength: 0)
        PronunciationButton(word: word.word).padding(.trailing, px(-6))
      }
    }

    private func flip() {
      onFlip()
      withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.45)) { revealed.toggle() }
    }

    private var hasExample: Bool { !word.exampleEn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// 単語の文字の大きさ。いちばん狭いカード(260)でも長い 1 語が途中で折れないよう、長さに合わせて小さくする。
    private var wordSize: CGFloat {
      switch word.word.split(separator: " ").map(\.count).max() ?? 0 {
      case ...13: 22
      case ...16: 19
      default: 16
      }
    }
  }

  /// カードの中の文字だけのボタン(「✓ 覚えた」「編集」)。ホバーで淡い地を敷く。
  /// 全カードに並ぶので、ふだんは地を敷かず、青い文字で押せることを示す。`filled` は押した直後の青い地。
  private struct CardTextButton: View {
    let label: String
    var systemImage: String?
    var filled = false
    let action: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    var body: some View {
      let shape = RoundedRectangle(cornerRadius: px(8))
      HStack(spacing: px(4)) {
        if let systemImage {
          Image(systemName: systemImage).font(.system(size: px(10), weight: .bold)).accessibilityHidden(true)
        }
        AppText(label, style: AppTextStyle(size: 13, weight: .w600)).lineLimit(1)
      }
      .foregroundStyle(filled ? .white : colors.accentOnSoft)
      .padding(.horizontal, px(8))
      .frame(height: px(28))
      .background(shape.fill(filled ? colors.accent : isHovered ? colors.accentSoft : .clear))
      .scaleEffect(filled && !reduceMotion ? 1.06 : 1)
      .animation(.spring(response: 0.25, dampingFraction: 0.5), value: filled)
      .hoverTap($isHovered, in: shape, action: action)
      .pointerStyle(.link)
      .accessibilityElement()
      .accessibilityLabel(Text(verbatim: label))
      .accessibilityAddTraits(.isButton)
      .accessibilityAction(.default, action)
      // 地の余白を幅に数えない(文字の端を本文と揃える)。
      .padding(.horizontal, px(-8))
      .padding(.vertical, px(-3))
    }
  }
#endif

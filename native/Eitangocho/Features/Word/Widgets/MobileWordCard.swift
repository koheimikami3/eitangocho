#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版の学習中カード 1 枚(設定に応じて 1 列 / 2 列に並ぶ)。単語カードのように裏返して訳を見る(試作)。
  ///
  /// 表は単語・IPA・品詞・例文、裏は訳と例文の訳。表も裏も、ボタン以外のどこを押しても裏返る。
  /// 発音は、裏返しても位置が変わらないよう両面とも右下に置く。編集は裏の右上から開く。
  /// 例文は表でも省略しない。裏には英語の例文を繰り返さない(裏だけ長くなり、高さを合わせる表に空きができるため)。
  /// 高さは表に合わせ、裏は訳が長いほど文字を小さくして表の高さに収める(収まらないときだけ裏に合わせて伸ばす。
  /// CardFaces)。同じ行のカードともそろえる(一覧の側が行の高さを配る)。
  /// 裏返しても高さが変わらず、下のカードが動かないようにするため。
  /// 見た目は引き締め、親しみやすさは裏返す・払う動きで出す。青は押せる所と品詞だけに使う。
  /// どちらの面かはカードの中に持つ(画面を切り替えたら戻ってよい。macOS 版の訳の表示と同じ方針)。
  struct MobileWordCard: View {
    let word: Word
    /// IPA を出すか(設定 showIpa。word.ipa が空なら出さない)。
    let showIpa: Bool
    /// 1 列表示か。文字を大きくする。
    let singleColumn: Bool
    /// 「覚えた」を押した直後か(チェックを付けて見せる。カードを払う動きは一覧の側が付ける)。
    let checked: Bool
    let onLearned: () -> Void
    let onEdit: () -> Void
    let onFlip: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false
    @State private var pressed = false
    /// 表の単語に使える幅。
    @State private var wordWidth: CGFloat?
    @Environment(\.textScale) private var textScale

    private static var radius: CGFloat { 12 }

    var body: some View {
      CardFaces {
        front.modifier(CardFace(progress: revealed ? 1 : 0, isBack: false, rotates: !reduceMotion))
        back.modifier(CardFace(progress: revealed ? 1 : 0, isBack: true, rotates: !reduceMotion))
      }
      .scaleEffect(pressed ? MobilePressStyle.card.scale : 1)
      .animation(.easeOut(duration: 0.1), value: pressed)
    }

    // MARK: - 表

    private var front: some View {
      face(
        // この端末の設定ではなく単語自身の訳の言語で文言を決める。
        accessibilityLabel: Text(
          TranslationLanguage.fromStorageCode(word.translationLanguage).showMeaningShortLabel)
      ) {
        VStack(alignment: .leading, spacing: 0) {
          AppText(word.word, style: Self.wordStyle(fittedWordSize))
            .foregroundStyle(palette.text)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { wordWidth = $0 }
            .allowsHitTesting(false)
          Group {
            if hasIpa {
              MobileShrinkingIpaText(ipa: word.ipa).padding(.top, 4)
            }
            MobilePosBadge(partsOfSpeech: word.partsOfSpeech).padding(.top, 8)
            if hasExample {
              AppText(word.exampleEn, style: exampleStyle)
                .foregroundStyle(palette.textAlpha(70))
                // カードの高さを配るときに 1 行分しか渡らず、余白があるのに省略されることがあるため、要る高さを必ず取る。
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
            }
          }
          .allowsHitTesting(false)
          Spacer(minLength: 10)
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
          HStack(spacing: 4) {
            // どの単語の訳かを見失わないよう、裏にも小さく出す。
            AppText(word.word, style: AppTextStyle(size: 13, weight: .w600, letterSpacing: 0))
              .foregroundStyle(palette.textAlpha(60))
              .frame(maxWidth: .infinity, alignment: .leading)
              .allowsHitTesting(false)
            MobilePressable(style: .text, action: onEdit) {
              AppText(.edit, style: AppTextStyle(size: 13, weight: .w600))
                .foregroundStyle(palette.accentOnSoft)
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
            }
            .accessibilityLabel(Text(.editWordTitle))
            // 押せる範囲は 44pt のまま、行の高さは文字の分だけにする。
            .padding(.vertical, -10)
          }
          Group {
            AppText(word.meaning, style: AppTextStyle(size: (singleColumn ? 18 : 16) - shrink, weight: .w700, height: 1.4))
              .translationGlyphs(code: word.translationLanguage)
              .foregroundStyle(palette.text)
              .fixedSize(horizontal: false, vertical: true)
              .padding(.top, 6)
            if !word.exampleTranslation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
              AppText(
                word.exampleTranslation,
                style: AppTextStyle(size: (singleColumn ? 14 : 12) - (shrink == 3 ? 1 : 0), height: 1.5)
              )
                .translationGlyphs(code: word.translationLanguage)
                .foregroundStyle(palette.textAlpha(70))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            }
          }
          .allowsHitTesting(false)
          Spacer(minLength: 10)
          footer
        }
      }
    }

    // MARK: - 共通

    /// 面の地。地そのものを裏返すボタンにし、中のボタンはその上に別々に置く
    /// (カード全体を 1 つのボタンで包むと、VoiceOver から中のボタンを個別に押せないため)。
    private func face(accessibilityLabel: Text, @ViewBuilder content: () -> some View) -> some View {
      let shape = RoundedRectangle(cornerRadius: Self.radius)
      let inset: CGFloat = singleColumn ? 18 : 14
      return content()
        .padding(EdgeInsets(top: 14, leading: inset, bottom: 6, trailing: inset))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
          Button(action: flip) {
            shape.fill(palette.surface)
              .appShadows(palette.elevation, in: shape, scale: 1)
              .contentShape(shape)
          }
          .buttonStyle(MobilePressReportingStyle(pressed: $pressed))
          .accessibilityLabel(accessibilityLabel)
        }
    }

    /// 下段(両面で同じ)。
    private var footer: some View {
      HStack(spacing: 0) {
        learnedButton
        Spacer(minLength: 0)
        MobilePronunciationButton(word: word.word, variant: .plain)
      }
    }

    /// 選んでおく印ではなく、押すとカードが飛んでいく操作なので、チェックの丸にはしない。
    /// 全カードに並ぶので、ふだんは地を敷かず、「編集」・発音と同じ青で押せることを示す。押した瞬間だけ青い地を出す。
    private var learnedButton: some View {
      MobilePressable(action: checked ? nil : onLearned) {
        HStack(spacing: 4) {
          Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).accessibilityHidden(true)
          AppText(.rememberedCheck, style: AppTextStyle(size: 13, weight: .w600))
            .lineLimit(1)
            // 訳語の長い言語で文字を大きくすると、発音と並べて収まらずカードごと右へはみ出すため、足りないときだけ縮める。
            .minimumScaleFactor(0.7)
        }
        .foregroundStyle(checked ? .white : palette.accentOnSoft)
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(
          RoundedRectangle(cornerRadius: 8)
            .fill(checked ? palette.accent : .clear))
        .scaleEffect(checked && !reduceMotion ? 1.06 : 1, anchor: .leading)
        .frame(minHeight: 44)
        // 地の余白を幅に数えない。右は発音との間を余分に取らず、左は、ふだんはチェックの左端を、
        // 地が見えている間は地の左端を、上の例文に揃える(地がカードの余白へはみ出して見えないように)。
        .padding(.leading, checked ? 0 : -10)
        .padding(.trailing, -10)
        .animation(.spring(response: 0.25, dampingFraction: 0.5), value: checked)
      }
      // checkmark の絵が「選択中」の特性を持ち込むので外す(まだ押していないのに選択中と読まれるため)。
      .accessibilityRemoveTraits(.isSelected)
      .accessibilityLabel(Text(.rememberedCheck))
    }

    private func flip() {
      onFlip()
      withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.45)) { revealed.toggle() }
    }

    private var hasIpa: Bool { showIpa && !word.ipa.isEmpty }

    private var hasExample: Bool { !word.exampleEn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private var exampleStyle: AppTextStyle { AppTextStyle(size: singleColumn ? 14 : 12, height: 1.45) }

    private static func wordStyle(_ size: CGFloat) -> AppTextStyle {
      AppTextStyle(size: size, weight: .w700, height: 1.25, letterSpacing: 0)
    }

    /// 実際に使う単語の文字の大きさ。OS の文字サイズを大きくした人では `wordSize` でも幅を越えることがあるので、
    /// いちばん長い 1 語が収まるまで縮める(MobileShrinkingIpaText と同じ測り方)。
    private var fittedWordSize: CGFloat {
      var size = wordSize
      guard let wordWidth else { return size }
      let parts = word.word.split(separator: " ").map(String.init)
      while size > 10,
        parts.contains(where: { Self.wordStyle(size).width(of: $0, scale: .none, textScale: textScale) > wordWidth })
      {
        size -= 1
      }
      return size
    }

    /// 単語の文字の大きさ。2 列では、いちばん長い 1 語が途中で折れないよう長さに合わせて小さくする。
    private var wordSize: CGFloat {
      if singleColumn { return 26 }
      switch word.word.split(separator: " ").map(\.count).max() ?? 0 {
      case ...10: return 22
      case ...13: return 19
      case ...15: return 16
      default: return 14
      }
    }
  }

  /// 押している間かを外へ伝えるだけのボタンの書式(地のボタンを押したとき、カード全体を縮めるため)。
  private struct MobilePressReportingStyle: ButtonStyle {
    @Binding var pressed: Bool

    func makeBody(configuration: Configuration) -> some View {
      configuration.label
        .onChange(of: configuration.isPressed) { _, isPressed in pressed = isPressed }
    }
  }
#endif

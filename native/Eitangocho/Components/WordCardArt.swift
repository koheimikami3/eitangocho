import EitangochoData
import SwiftUI

/// 絵として置く単語カード 1 枚(学習中のカードと同じ作り)。始まりの場面の飾りに使う(起動・登録の入口・0 語の画面・案内)。
struct WordCardTile: View {
  let word: String
  let ipa: String
  let pos: PartOfSpeech
  /// 下段の「覚えた」と発音のアイコンを出すか。背の低い場所では省く。
  var showsActions = true

  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(verbatim: word)
        .font(.system(size: px(18), weight: .bold))
        .foregroundStyle(palette.textAlpha(90))
      Text(verbatim: ipa)
        .font(.custom("Andika", fixedSize: px(11)))
        .foregroundStyle(palette.textAlpha(60))
        .padding(.top, px(1))
      HStack(spacing: px(4)) {
        Circle().fill(pos.dotColor(isDark: palette.isDark)).frame(width: px(6), height: px(6))
        Text(pos.label)
          .font(.system(size: px(10), weight: .semibold))
          .foregroundStyle(palette.textAlpha(65))
      }
      .padding(.top, px(5))
      if showsActions {
        HStack(spacing: px(3)) {
          Image(systemName: "checkmark").font(.system(size: px(9), weight: .bold))
          Text(.rememberedCheck).font(.system(size: px(11), weight: .semibold)).minimumScaleFactor(0.7)
          Spacer(minLength: px(4))
          Image(systemName: "speaker.wave.2.fill").font(.system(size: px(11)))
        }
        .foregroundStyle(palette.accentOnSoft)
        .padding(.top, px(16))
      }
    }
    .lineLimit(1)
    .padding(EdgeInsets(top: px(11), leading: px(12), bottom: px(11), trailing: px(12)))
    .frame(width: px(116), alignment: .leading)
    .modifier(RaisedArtSurface(radius: 12))
  }
}

/// 傾いた単語カード 3 枚の絵。横長なら左右に、縦長(`isTall`)なら上下に互い違いに並べる。
///
/// 色は今のテーマカラー 1 色だけにする(1 枚ずつ変えると、実際の画面ではありえない混ざり方で違和感がある)。
struct WordCardTrio: View {
  var cards: [WordCardTile] = Self.samples
  var isTall = false

  @Environment(\.uiScale) private var px

  static let samples = [
    WordCardTile(word: "journey", ipa: "/ˈdʒɜːrni/", pos: .noun),
    WordCardTile(word: "discover", ipa: "/dɪˈskʌvər/", pos: .verb),
    WordCardTile(word: "gentle", ipa: "/ˈdʒentl/", pos: .adjective),
  ]

  var body: some View {
    let layout = isTall ? AnyLayout(VStackLayout(spacing: px(-6))) : AnyLayout(HStackLayout(spacing: px(-4)))
    layout {
      ForEach(Array(cards.enumerated()), id: \.offset) { index, card in
        card
          .rotationEffect(.degrees(isTall ? [-5, 4, -3][index % 3] : [-5, 0, 5][index % 3]))
          .offset(offset(isMiddle: index == 1))
          .zIndex(index == 1 ? 1 : 0)
      }
    }
    .fixedSize()
    .accessibilityHidden(true)
  }

  private func offset(isMiddle: Bool) -> CGSize {
    isTall
      ? CGSize(width: px(isMiddle ? 30 : -30), height: 0)
      : CGSize(width: 0, height: px(isMiddle ? -5 : 7))
  }
}

/// 絵の中の白い面を影で浮かせる。
struct RaisedArtSurface: ViewModifier {
  /// 角丸(uiScale を掛ける前の値)。
  let radius: CGFloat

  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  func body(content: Content) -> some View {
    let shape = RoundedRectangle(cornerRadius: px(radius))
    content.background(shape.fill(palette.surface).appShadows(palette.elevation, in: shape, scale: px.factor))
  }
}

/// ダイアログの上端に敷く、淡い色の面と絵の帯。
struct DialogArtBand<Art: View>: View {
  let height: CGFloat
  @ViewBuilder let art: () -> Art

  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  var body: some View {
    art()
      .frame(maxWidth: .infinity)
      .frame(height: px(height))
      .background(palette.accentSoft)
      .clipped()
      .accessibilityHidden(true)
  }
}

/// Pro 版の一覧・空の画面のタイル・単語セットの行で使う、淡い色の四角に載せた印。
struct SoftIconBox<Content: View>: View {
  let size: CGFloat
  @ViewBuilder let content: () -> Content

  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  var body: some View {
    content()
      .foregroundStyle(palette.accentOnSoft)
      .frame(width: px(size), height: px(size))
      .background(RoundedRectangle(cornerRadius: px(size * 0.29)).fill(palette.accentSoft))
      .accessibilityHidden(true)
  }
}

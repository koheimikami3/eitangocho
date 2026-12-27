import SwiftUI

/// Pro 版の案内の一番上に大きく置く絵(iOS・macOS で共用)。押した機能で何ができるかを、文字を読む前に伝える。
///
/// 飾りなので読み上げの対象から外す。
struct ProHero: View {
  /// 鍵を押した機能(設定から開いたときと登録単語数の案内では nil。学習中のカードの絵を出す。
  /// 特定の機能を押して開いたものではないので、アプリの中で見慣れたものを見せる)。
  let highlight: ProHighlight?

  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  /// 縦長に置くか。iOS はシートの上に横長、macOS はダイアログの左に縦長で置くので、並べ方を変える。
  #if os(macOS)
    private static let isTall = true
  #else
    private static let isTall = false
  #endif

  /// 絵の中の単語。`learned` は学習済み、`grouped` はブックマークしたもの。
  private struct Word: Hashable {
    let text: String
    var learned = false
    var grouped = false
  }

  /// 縦長のときは 1 段に 2 語ずつ並べ直す。横長のときは 1 段に 4 語。
  private static var wordRows: [[Word]] {
    guard isTall else { return rows }
    let words = rows.flatMap { $0 }
    return stride(from: 0, to: words.count, by: 2).map { Array(words[$0..<min($0 + 2, words.count)]) }
  }

  private static let rows: [[Word]] = [
    [Word(text: "journey", learned: true), Word(text: "curious", grouped: true), Word(text: "improve"), Word(text: "bridge", learned: true)],
    [Word(text: "habit"), Word(text: "discover", learned: true, grouped: true), Word(text: "gentle"), Word(text: "weather", learned: true)],
    [Word(text: "receive", learned: true), Word(text: "ocean"), Word(text: "effort", grouped: true), Word(text: "borrow")],
  ]

  var body: some View {
    art
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .clipped()
      .accessibilityHidden(true)
  }

  @ViewBuilder
  private var art: some View {
    switch highlight {
    case .quiz(.countThirty): quizScreen(count: "1 / \(QuizQuestionCount.thirty.limit)")
    case .quiz(.countFifty): quizScreen(count: "1 / \(QuizQuestionCount.fifty.limit)")
    // 全部は出題元の語数で変わるので、数の代わりに選択肢の名前を出す。
    case .quiz(.countAll): quizScreen(count: String(localized: QuizQuestionCount.all.label))
    case .quiz(.sourceAll): wordCloud(groupedOnly: false)
    case .quiz(.sourceGroup): wordCloud(groupedOnly: true)
    case .themeColor: swatches
    case .group: groupCards
    case nil: WordCardTrio(isTall: Self.isTall)
    }
  }

  // MARK: - クイズの出題元

  /// 単語の札を段違いに並べる。横長のときは、幅の狭い iPhone でも 4 語が端で切れないよう、札とずらす幅を小さめにする。
  /// 学習済みにはチェックを付ける。グループの案内では、入っている語だけを濃く見せる。
  private func wordCloud(groupedOnly: Bool) -> some View {
    VStack(spacing: px(10)) {
      ForEach(Array(Self.wordRows.enumerated()), id: \.offset) { index, row in
        HStack(spacing: px(Self.isTall ? 8 : 7)) {
          ForEach(row, id: \.self) { word in chip(word, groupedOnly: groupedOnly) }
        }
        .fixedSize()
        .offset(x: px((Self.isTall ? [-14, 16, -4] : [-8, 9, -5])[index % 3]))
      }
    }
  }

  private func chip(_ word: Word, groupedOnly: Bool) -> some View {
    let icon: String? = groupedOnly ? (word.grouped ? "bookmark.fill" : nil) : (word.learned ? "checkmark" : nil)
    return HStack(spacing: px(5)) {
      if let icon {
        Image(systemName: icon)
          .font(.system(size: px(11), weight: .bold))
          .foregroundStyle(palette.accentOnSoft)
      }
      Text(verbatim: word.text)
        .font(.system(size: px(Self.isTall ? 15 : 14), weight: .semibold))
        .foregroundStyle(palette.textAlpha(85))
    }
    .padding(.horizontal, px(Self.isTall ? 13 : 11))
    .padding(.vertical, px(8))
    .modifier(RaisedArtSurface(radius: 11))
    .opacity(groupedOnly && !word.grouped ? 0.4 : 1)
  }

  // MARK: - 問題数

  /// 出題中の画面を小さくしたもの(進み具合の棒と、カード 1 枚)。
  /// 大きな数字や ∞ を置くと作り物めいて見えたので、見慣れた画面のまま、棒の横の数だけで違いを見せる。
  private func quizScreen(count: String) -> some View {
    VStack(spacing: px(11)) {
      HStack(spacing: px(9)) {
        Capsule()
          .fill(palette.surface)
          .frame(height: px(6))
          .overlay(alignment: .leading) { Capsule().fill(palette.accent).frame(width: px(16)) }
        Text(verbatim: count)
          .font(.system(size: px(13), weight: .semibold))
          .monospacedDigit()
          .foregroundStyle(palette.textAlpha(65))
          .fixedSize()
      }
      VStack(spacing: px(4)) {
        Text(verbatim: "discover")
          .font(.system(size: px(24), weight: .bold))
          .foregroundStyle(palette.textAlpha(90))
        Text(verbatim: "/dɪˈskʌvər/")
          .font(.custom("Andika", fixedSize: px(13)))
          .foregroundStyle(palette.textAlpha(60))
      }
      .frame(maxWidth: .infinity)
      .frame(height: px(Self.isTall ? 140 : 112))
      .modifier(RaisedArtSurface(radius: 14))
    }
    .frame(width: px(Self.isTall ? 170 : 220))
  }

  // MARK: - テーマカラー

  private var swatches: some View {
    let perRow = Self.isTall ? 2 : 4
    return VStack(spacing: px(14)) {
      ForEach(Array(stride(from: 0, to: ThemeColor.allCases.count, by: perRow)), id: \.self) { start in
        HStack(spacing: px(16)) {
          ForEach(ThemeColor.allCases[start..<min(start + perRow, ThemeColor.allCases.count)], id: \.self) { theme in
            Circle()
              .fill(theme.artColor)
              .frame(width: px(48), height: px(48))
              .overlay { Circle().strokeBorder(palette.surface, lineWidth: px(3)) }
              .appShadows(palette.elevation, in: Circle(), scale: px.factor)
          }
        }
      }
    }
  }

  // MARK: - グループ

  /// 一覧をグループで絞り込んだところ(選んだ札と、そのグループの単語のカード)。
  /// 作ったグループを選ぶとその単語だけが並ぶ、という使い方をそのまま見せる。
  private var groupCards: some View {
    VStack(spacing: px(Self.isTall ? 20 : 18)) {
      HStack(spacing: px(6)) {
        groupPill(.proArtGroupTravel)
        groupPill(.proArtGroupWork, isOn: true)
        groupPill(.proArtGroupFood)
      }
      WordCardTrio(
        cards: [
          WordCardTile(word: "meeting", ipa: "/ˈmiːtɪŋ/", pos: .noun, showsActions: false),
          WordCardTile(word: "invoice", ipa: "/ˈɪnvɔɪs/", pos: .noun, showsActions: false),
          WordCardTile(word: "negotiate", ipa: "/nɪˈɡoʊʃieɪt/", pos: .verb, showsActions: false),
        ], isTall: Self.isTall)
    }
  }

  private func groupPill(_ name: LocalizedStringResource, isOn: Bool = false) -> some View {
    Text(name)
      .font(.system(size: px(12), weight: .bold))
      .foregroundStyle(isOn ? Color.white : palette.textAlpha(75))
      .lineLimit(1)
      .padding(.horizontal, px(13))
      .frame(height: px(28))
      .background(Capsule().fill(isOn ? palette.accent : palette.surface))
      .fixedSize()
  }
}

/// Pro 版の案内の一覧の 1 行(アイコン + 機能の名前)。`feature` が nil なら「今後も機能を追加予定」。
/// アイコンはアクセント色で揃える(機能ごとに色を変えると、上の絵や購入ボタンより目立ってうるさくなるため)。
struct ProOfferFeatureRow: View {
  let feature: ProFeature?

  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  var body: some View {
    HStack(spacing: px(isMac ? 10 : 12)) {
      Image(systemName: feature?.icon ?? "plus")
        .font(.system(size: px(isMac ? 13 : 15), weight: .semibold))
        .foregroundStyle(iconColor)
        .frame(width: px(isMac ? 28 : 34), height: px(isMac ? 28 : 34))
        .background(RoundedRectangle(cornerRadius: px(isMac ? 8 : 10)).fill(feature == nil ? palette.textAlpha(8) : palette.accentSoft))
        .accessibilityHidden(true)
      AppText(feature?.label ?? .proFeatureMore, style: AppTextStyle(size: isMac ? 13 : 15, weight: feature == nil ? .w400 : .w600))
        .foregroundStyle(feature == nil ? palette.textAlpha(60) : primaryText)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
  }

  /// macOS は文字の大きさがひと回り小さいので、行も詰める。
  private var isMac: Bool {
    #if os(macOS)
      true
    #else
      false
    #endif
  }

  private var primaryText: Color {
    #if os(iOS)
      palette.text
    #else
      palette.textPrimary
    #endif
  }

  private var iconColor: Color { feature == nil ? palette.textAlpha(60) : palette.accentOnSoft }
}

extension ProFeature {
  fileprivate var icon: String {
    switch self {
    case .noAds: "rectangle.slash"
    case .themeColors: "paintpalette.fill"
    // タブのクイズと同じ絵柄にする。
    case .quizOptions: "rectangle.portrait.on.rectangle.portrait.angled.fill"
    case .groups: "folder.fill"
    }
  }
}

extension ThemeColor {
  /// 絵の中で色そのものを見せるときの塗り。
  fileprivate var artColor: Color { Color(argb: 0xFF00_0000 | tones.accent) }
}

/// 購入ボタンの上に置く、作者からの一言の吹き出し(しっぽはボタンを指す)。
struct ProCoffeeBubble: View {
  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  var body: some View {
    AppText(.proCoffeeNote, style: AppTextStyle(size: 12, weight: .w600))
      .foregroundStyle(palette.accentOnSoft)
      .multilineTextAlignment(.center)
      .padding(.horizontal, px(14))
      .padding(.vertical, px(7))
      .padding(.bottom, px(Self.tail))
      .background(BubbleShape(radius: px(14), tail: px(Self.tail)).fill(palette.accentSoft))
  }

  private static let tail: CGFloat = 6
}

/// 下の中央にしっぽの付いた角丸。半透明の色でも重なりが濃くならないよう 1 つの線で描く。
private nonisolated struct BubbleShape: Shape {
  let radius: CGFloat
  let tail: CGFloat

  func path(in rect: CGRect) -> Path {
    let body = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height - tail)
    var triangle = Path()
    triangle.move(to: CGPoint(x: rect.midX - tail, y: body.maxY))
    triangle.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
    triangle.addLine(to: CGPoint(x: rect.midX + tail, y: body.maxY))
    triangle.closeSubpath()
    return Path(roundedRect: body, cornerRadius: radius).union(triangle)
  }
}

/// 設定の Pro の欄の、未購入のときの 1 行の中身(王冠 + 見出し + 主な機能)。右端の › と押す動きは OS ごとの行が持つ。
struct ProSettingsLabel: View {
  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  var body: some View {
    HStack(spacing: px(12)) {
      Image(systemName: "crown.fill")
        .font(.system(size: px(20)))
        .foregroundStyle(Color(argb: 0xFFF2_B92E))
        .frame(width: px(28))
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: px(3)) {
        AppText(.proUpgradeTitle, style: AppTextStyle(size: 15, weight: .w700))
          .foregroundStyle(palette.textAlpha(100))
        AppText(Self.summary, style: AppTextStyle(size: 12))
          .foregroundStyle(palette.textAlpha(60))
      }
      .multilineTextAlignment(.leading)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }

  /// macOS には広告が無いので、広告のことは書かない。
  private static var summary: LocalizedStringResource {
    #if os(iOS)
      .proSettingsSummary
    #else
      .proSettingsSummaryMac
    #endif
  }
}

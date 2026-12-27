import EitangochoData
import SwiftUI

/// 登録の入口に置く、これから作る単語カードの絵(iOS・macOS で共用)。打っている単語がそのままカードに出る。
///
/// 単語の下には自動入力で埋まる項目を空の線で並べ、何が入るかを説明文なしで伝える。
/// 辞書を引いている間は、線が上から順に書き込まれる(読み込み中の印を別に出さない)。
struct RegistrationCardPreview: View {
  let word: String
  let language: TranslationLanguage
  let isLoading: Bool

  @Environment(\.uiScale) private var px
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  /// 読み込みを始めた時刻。線の動きを必ず頭から始めるために持つ。
  @State private var loadingStart: Date?

  /// カードが欠けずに収まる、面の高さの下限。
  static let minimumHeight: CGFloat = 136

  var body: some View {
    card
      .rotationEffect(.degrees(-3))
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(palette.accentSoft)
      .clipped()
      // 打った文字は入力欄が読み上げるので、カードは飾りとして外す。読み込み中だけ、何をしているかを伝える。
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(Text(.fetchingDictionary))
      .accessibilityHidden(!isLoading)
      .onChange(of: isLoading) { _, loading in
        loadingStart = loading ? .now : nil
        if loading { AccessibilityNotification.Announcement(String(localized: .fetchingDictionary)).post() }
      }
  }

  private var card: some View {
    let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
    return VStack(alignment: .leading, spacing: 0) {
      Text(verbatim: trimmed.isEmpty ? "apple" : trimmed)
        .font(.system(size: px(21), weight: .bold))
        .foregroundStyle(palette.textAlpha(trimmed.isEmpty ? 28 : 90))
        .minimumScaleFactor(0.5)
      TimelineView(.animation(paused: !isLoading)) { context in
        let time = loadingStart.map { max(context.date.timeIntervalSince($0), 0) } ?? 0
        Grid(alignment: .leading, horizontalSpacing: px(8), verticalSpacing: px(7)) {
          row(.cardPreviewPronunciation, width: 62, index: 0, time: time)
          row(language.usesDefinition ? .tableDefinition : .cardPreviewMeaning, width: 88, index: 1, time: time)
          row(.tableExample, width: 118, index: 2, time: time)
        }
      }
      .padding(.top, px(9))
    }
    .lineLimit(1)
    .padding(EdgeInsets(top: px(11), leading: px(15), bottom: px(13), trailing: px(15)))
    .frame(width: px(236), alignment: .leading)
    .modifier(RaisedArtSurface(radius: 13))
  }

  private func row(_ label: LocalizedStringResource, width: CGFloat, index: Int, time: Double) -> some View {
    GridRow {
      Text(label)
        .font(.system(size: px(10), weight: .semibold))
        .foregroundStyle(palette.textAlpha(60))
      Capsule()
        .fill(palette.textAlpha(12))
        .overlay(alignment: .leading) {
          if isLoading {
            let stroke = stroke(index: index, time: time)
            Capsule()
              .fill(palette.accent)
              .frame(width: px(width) * stroke.length)
              .opacity(stroke.opacity)
          }
        }
        .frame(width: px(width), height: px(7))
    }
  }

  /// 書き込まれる線の長さ(0〜1)と濃さ。
  ///
  /// 辞書に載る語の読み込みは 0.5 秒(WordRegistrationModel の minimumLoading)で終わるので、3 行がその中で
  /// 書き終わる速さにする(途中で切れると、ちらついたように見える)。通信で長引くときは、消してまた頭から書く。
  private func stroke(index: Int, time: Double) -> (length: Double, opacity: Double) {
    // 動きを減らす設定では伸ばさず、揃ってゆっくり明滅させる。
    if reduceMotion { return (1, 0.45 - 0.4 * cos(time / 0.9 * 2 * .pi)) }
    let cycle = 1.3
    let fadeOut = 0.2
    let phase = time.truncatingRemainder(dividingBy: cycle)
    let progress = min(max((phase - Double(index) * 0.14) / 0.18, 0), 1)
    return (1 - pow(1 - progress, 2), min((cycle - phase) / fadeOut, 1))
  }
}

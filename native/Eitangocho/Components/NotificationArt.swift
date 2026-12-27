import SwiftUI

/// 学習のリマインダーの案内の絵。ロック画面に、このアプリの通知が届いたところを描く。
///
/// 何を許可するのかを文字を読む前に伝えるため、実際に届く通知と同じ並び(アイコン・アプリ名・本文)と本文にする。
/// macOS は通知が画面の隅に出てスマホの形が合わないので、通知だけを描く。
struct NotificationArt: View {
  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  /// 絵を敷く帯(DialogArtBand)の高さ。
  #if os(iOS)
    static let bandHeight: CGFloat = 150
  #else
    static let bandHeight: CGFloat = 118
  #endif

  /// 絵に出す単語の数(例)。
  private static let sampleCount = 12

  var body: some View {
    #if os(iOS)
      ZStack(alignment: .top) {
        phone.padding(.top, 18)
        banner.padding(.top, 78)
      }
      // 帯より長いスマホを上でそろえ、はみ出す下側を帯に切らせる。
      .frame(height: Self.bandHeight, alignment: .top)
    #else
      banner
    #endif
  }

  #if os(iOS)
    /// 下が切れたスマホ。時刻は、通知が届く時刻(夜 8 時)に合わせる。
    private var phone: some View {
      let shape = UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30, style: .continuous)
      return VStack(spacing: 7) {
        Capsule().fill(palette.textAlpha(80)).frame(width: 46, height: 13)
        Text(verbatim: "20:00")
          .font(.system(size: 27, weight: .semibold, design: .rounded))
          .foregroundStyle(palette.textAlpha(55))
      }
      .padding(.top, 10)
      .frame(width: 212, height: 170, alignment: .top)
      .background(shape.fill(palette.surface))
      .overlay(shape.strokeBorder(palette.textAlpha(22), lineWidth: 3))
    }
  #endif

  private var banner: some View {
    HStack(spacing: px(10)) {
      appIcon
      VStack(alignment: .leading, spacing: px(1)) {
        Text(verbatim: appName)
          .font(.system(size: px(12), weight: .semibold))
          .foregroundStyle(palette.textAlpha(90))
          .lineLimit(1)
        Text(verbatim: ReminderScheduler.body(learningCount: Self.sampleCount))
          .font(.system(size: px(11)))
          .foregroundStyle(palette.textAlpha(75))
          .lineLimit(2)
          .minimumScaleFactor(0.85)
          .multilineTextAlignment(.leading)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(.horizontal, px(12))
    .padding(.vertical, px(10))
    .frame(width: px(270))
    .modifier(RaisedArtSurface(radius: 18))
  }

  /// アプリのアイコン。地の色は shared/AppIcon.icon に合わせる(テーマカラーを変えてもアイコンは変わらないので、固定の色にする)。
  private var appIcon: some View {
    WordCardsMark(size: px(36), color: .white)
      .background(Color(red: 0.2902, green: 0.59608, blue: 0.8902))
      .clipShape(RoundedRectangle(cornerRadius: px(8.5), style: .continuous))
  }

  private var appName: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? ""
  }
}

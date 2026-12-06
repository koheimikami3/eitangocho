#if os(iOS)
  import GoogleMobileAds
  import SwiftUI
  import UIKit

  /// タブバーのすぐ上に常設するアンカー型アダプティブバナー(Flutter 版の MobileBannerAd)。
  ///
  /// Flutter 版はタブバーと一体の帯(地・ぼかし・影を共有)だったが、タブバーが標準の TabView
  /// (iOS 26 以降は Liquid Glass)になって一体にできないため、タブバーとは別の全幅の帯にする
  /// (面の色の地・上端に影。Phase 6 の案 A)。
  ///
  /// 固定の 320x50 ではなく端末幅に合わせたサイズを Google に決めさせる。高さは読み込みが終わるまで
  /// 分からないため、確定したら `onHeightChange` で帯の高さを返し、シェルがコンテンツの下余白に足す。
  ///
  /// 隠す条件(`visible` が false のとき・キーボードが出ている間)では枠ごと外す。キーボードの間は
  /// タブバーごとキーボードの下に隠れるので、見えない広告のインプレッションを避ける。外しても広告は
  /// 捨てずに持ち(`loader`)、隠す条件が解けたらその場で出し直す。捨てて読み込み直すと、シートを閉じる
  /// たびに 0.5〜1 秒バナーが無くなり、出た瞬間に一覧の下端が持ち上がるため。
  struct MobileBannerAd: View {
    /// シートや押して進む画面に覆われていない・クイズ結果でない(TabBarBannerVisibility)か。
    let visible: Bool
    /// シート・押して進む画面・ダイアログに覆われて隠しているか。覆われている間は下余白を 0 にせず残す。
    /// 0 にすると裏の画面が詰め直され、高さいっぱいのクイズのカードの文字や一覧がシートの裏で動いて見えるため。
    var covered = false
    /// 帯の高さ(広告 + 上下の余白)。出ていない間は 0。
    let onHeightChange: (CGFloat) -> Void

    @Environment(\.palette) private var palette
    @State private var keyboardShown = false
    /// 表示する広告。隠している間も持ち続ける。
    @State private var loader = MobileAdLoader()

    /// デザインの余白(padding:8px 12px)。高さの計算にも使う。
    private static let verticalPadding: CGFloat = 8
    private static let horizontalPadding: CGFloat = 12

    /// 幅 `width`(帯の全幅)で出したときの帯の高さ。読み込みの前から分かる(アダプティブの高さは幅だけで決まる)。
    /// 右下の ＋ を最初からこの高さぶん上げておき、読み込めた瞬間に跳ね上がらないようにするのに使う。
    static func expectedHeight(width: CGFloat) -> CGFloat {
      let adWidth = (width - horizontalPadding * 2).rounded(.down)
      return AdSize.currentOrientationAnchoredAdaptive(width: adWidth).size.height + verticalPadding * 2
    }

    var body: some View {
      Group {
        if visible, !keyboardShown {
          MobileAdSlot(
            adUnitId: AdUnitIds.tabBarBanner,
            // 常設のこの枠だけ通常サイズのアンカー型アダプティブにする(大型は常に居座るには大きすぎる)。
            resolveSize: { .currentOrientationAnchoredAdaptive(width: $0.rounded(.down)) },
            horizontalInset: Self.horizontalPadding,
            onHeightChange: { height in
              onHeightChange(height.map { $0 + Self.verticalPadding * 2 } ?? 0)
            },
            loader: loader
          ) { adView in
            let shape = Rectangle()
            adView
              .padding(.vertical, Self.verticalPadding)
              .padding(.horizontal, Self.horizontalPadding)
              .frame(maxWidth: .infinity)
              .background(palette.surface)
              .appShadows(palette.bottomBarShadow, in: shape, scale: 1)
          }
        } else {
          // 消えている間は下余白も返す(覆われて隠しているだけの間は残す。covered を参照)。
          Color.clear.frame(height: 0)
            .onAppear { if !covered { onHeightChange(0) } }
            // 覆いが外れても出さない条件(クイズ結果など)が残っていれば、そこで下余白を返す。
            .onChange(of: covered) { _, isCovered in if !isCovered { onHeightChange(0) } }
        }
      }
      .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
        keyboardShown = true
      }
      .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
        keyboardShown = false
      }
    }
  }
#endif

#if os(iOS)
  import SwiftUI

  /// iOS 版の読み込み中の印。領域の中央には裏返るカード、行やボタンの中には弾む点を出す。
  ///
  /// iOS の読み込み中はどこもこれに揃える(MobileLoadingIndicator・クイズの広告の待ち・Google 翻訳のシート・同期・購入の処理中)。
  struct MobileSpinner: View {
    var body: some View { CardFlipIndicator() }

    /// 行やボタンの中に置く小さい形。`color` が nil ならテーマカラー(色の付いたボタンの上では白を渡す)。
    static func small(color: Color? = nil) -> some View { SmallSpinner(color: color) }
  }

  private struct SmallSpinner: View {
    let color: Color?

    @Environment(\.palette) private var palette

    var body: some View { BouncingDots(color: color ?? palette.accent) }
  }
#endif

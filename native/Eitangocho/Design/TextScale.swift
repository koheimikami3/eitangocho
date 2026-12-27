import SwiftUI

/// OS の文字サイズの設定に合わせた、文字の大きさの倍率(iOS)。
///
/// Flutter 版は iOS の文字サイズの設定から倍率を作り(engine の `FlutterViewController.textScaleFactor`)、
/// 文字の大きさだけに掛ける(余白・アイコン・字間は変えない)。同じ表で倍率を作り、
/// `AppText` と `AppTextStyle.font` が文字の大きさに掛ける。同梱フォントは `Font(CTFont)` で
/// 組んでいるので、SwiftUI が自分で Dynamic Type の拡大を重ねることはない。
nonisolated enum TextScale {
  /// 反映する文字サイズの上限。通常の設定で選べる最大(約 1.35 倍)で止める。
  /// アクセシビリティの特大サイズ(約 1.6〜3.1 倍)では、2 列のカードなどで単語が途中で折れて崩れるため。
  static let maximum: DynamicTypeSize = .xxxLarge

  /// 本文の大きさ(pt)を既定の L(17pt)で割った値。`maximum` までは Flutter の engine の表と同じ。
  static func factor(for size: DynamicTypeSize) -> CGFloat {
    let body: CGFloat =
      switch min(size, maximum) {
      case .xSmall: 14
      case .small: 15
      case .medium: 16
      case .large: 17
      case .xLarge: 19
      case .xxLarge: 21
      case .xxxLarge: 23
      // 上限より上(アクセシビリティの特大サイズ)は min で来ない。
      default: 17
      }
    return body / 17
  }
}

extension EnvironmentValues {
  /// 文字の大きさの倍率。iOS はルートで OS の文字サイズから決めて配る。macOS は 1 のまま(uiScale が受け持つ)。
  @Entry var textScale: CGFloat = 1
}

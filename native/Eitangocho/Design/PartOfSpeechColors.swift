import EitangochoData
import SwiftUI

nonisolated extension PartOfSpeech {
  /// 品詞を見分ける小さな丸の色。
  /// 文字に色を付けると、読める濃さを保つために暗い色にしかならないので、色は丸に持たせて文字はグレーでそろえる。
  /// 押せる所の青とは紛れないよう、青は使わない。ダークでは、暗い地に沈む色だけを明るくする。
  func dotColor(isDark: Bool) -> Color {
    switch self {
    case .noun: Color(argb: isDark ? 0xFF4D_B6B3 : 0xFF2E_8C8C)
    case .verb: Color(argb: isDark ? 0xFFE5_866A : 0xFFD9_704F)
    case .adjective: Color(argb: 0xFFE3_AE3A)
    case .adverb: Color(argb: isDark ? 0xFFB2_94D6 : 0xFF8C_6BAE)
    case .other: Color(argb: 0xFFA8_9F94)
    }
  }

  /// 選択中のチップを塗る色。上に白い文字を載せる。
  /// 丸の色のままでは白い文字が読みにくい黄色とグレーだけ濃くする。ダークの明るめの丸の色でも
  /// 読みにくくなるので、ライトとダークで同じ色を使う。
  var selectedFill: Color {
    switch self {
    case .noun: Color(argb: 0xFF2E_8C8C)
    case .verb: Color(argb: 0xFFD9_704F)
    case .adjective: Color(argb: 0xFFCF_9120)
    case .adverb: Color(argb: 0xFF8C_6BAE)
    case .other: Color(argb: 0xFF8E_857A)
    }
  }

  /// 表示用ラベル
  var label: LocalizedStringResource {
    switch self {
    case .noun: .posNoun
    case .verb: .posVerb
    case .adjective: .posAdjective
    case .adverb: .posAdverb
    case .other: .posOther
    }
  }
}

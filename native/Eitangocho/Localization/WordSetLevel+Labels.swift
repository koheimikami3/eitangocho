import EitangochoWordInfo
import Foundation

/// 単語セットのレベルごとの文言。
extension WordSetLevel {
  /// 単語セットのシートの行に出す名前(「A1 入門」)。
  var label: LocalizedStringResource {
    switch self {
    case .a1: .wordSetLevelA1
    case .a2: .wordSetLevelA2
    case .b1: .wordSetLevelB1
    case .b2: .wordSetLevelB2
    case .c1: .wordSetLevelC1
    case .c2: .wordSetLevelC2
    }
  }
}

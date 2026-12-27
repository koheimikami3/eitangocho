import SwiftUI

/// 単語セットのレベル名(「A1 入門」)を、行の左の四角に出す「A1」と、見出しに出す「入門」に分ける。
/// どの言語でも「CEFR の記号 + 空白 + 呼び名」の形なので、最初の空白で切る。
struct WordSetLevelLabel {
  let code: String
  let name: String

  init(_ label: String) {
    let parts = label.split(separator: " ", maxSplits: 1).map(String.init)
    code = parts.first ?? label
    name = parts.count > 1 ? parts[1] : label
  }
}

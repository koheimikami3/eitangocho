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

  /// 行の名前の下に出す、そのレベルの単語がどんな場面のものか(「毎日の会話で使う基本の単語」)。
  /// できることの目安(CEFR の尺度)にはしない。自分の力を見積もらせることになり、選ぶ手が止まるため。
  var detail: LocalizedStringResource {
    switch self {
    case .a1: .wordSetLevelA1Detail
    case .a2: .wordSetLevelA2Detail
    case .b1: .wordSetLevelB1Detail
    case .b2: .wordSetLevelB2Detail
    case .c1: .wordSetLevelC1Detail
    case .c2: .wordSetLevelC2Detail
    }
  }

  /// 説明の下に出す、そのレベルに入っている単語の例(各レベルの上位から選んだ 5 語。1 行に収まる長さにする)。知っている語か見てすぐ選べるようにする。
  /// 英単語なのでどの言語でも同じにし、訳さない。続きがあることは「など」ではなく末尾の … で示す(「など」は野暮ったく見えたため)。
  var examples: String {
    switch self {
    case .a1: "time, good, want, home, love …"
    case .a2: "company, support, local, country, level …"
    case .b1: "service, available, policy, career, decision …"
    case .b2: "data, contract, campaign, project, version …"
    case .c1: "legacy, criteria, mechanism, diversity, debut …"
    case .c2: "hypothesis, rhetoric, merit, secular, prone …"
    }
  }
}

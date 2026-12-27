import Testing

@testable import Eitangocho

struct ProHighlightTests {
  @Test func 押した機能を一覧の先頭にしほかの並びは変えない() {
    let features = ProFeature.list()
    let reordered = ProFeature.list(first: .groups)
    #expect(reordered.first == .groups)
    #expect(Array(reordered.dropFirst()) == features.filter { $0 != .groups })
  }

  @Test func 見出しや一覧の行と同じことになる機能には説明を付けない() {
    #expect(ProHighlight.themeColor.detail == nil)
    #expect(ProHighlight.group.detail == nil)
    #expect(ProHighlight.quiz(.countThirty).detail == nil)
    #expect(ProHighlight.quiz(.countFifty).detail == nil)
    #expect(ProHighlight.quiz(.sourceAll).detail != nil)
  }

  @Test func クイズの鍵はどれもクイズの機能の行に当たる() {
    #expect(ProHighlight.quiz(.countThirty).feature == .quizOptions)
    #expect(ProHighlight.quiz(.sourceGroup).feature == .quizOptions)
  }
}

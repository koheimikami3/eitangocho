#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版の品詞選択チップ(複数選択可。Flutter 版の MobilePosChipSelector)。
  ///
  /// 5 つを同じ幅で 1 行に並べる。ラベルが入り切らないとき(英語の adjective や、文字サイズを
  /// 大きくした端末)だけ 3 + 2 の 2 段にする。
  /// 地は MobileChoiceChipBackground(選択中は品詞の色で塗って文字を白に、未選択は細い枠だけ)。
  struct MobilePosChipSelector: View {
    let selected: Set<PartOfSpeech>
    let onToggle: (PartOfSpeech) -> Void

    @Environment(\.textScale) private var textScale
    @State private var width: CGFloat = 0

    private static var gap: CGFloat { 6 }
    /// 1 行に並べるときに文字の左右に残す余白。4 だと英語の adjective が枠ぎりぎりで 1 行に収まってしまう。
    private static var horizontalPadding: CGFloat { 6 }
    /// 1 行に収まらないときの 1 段目の数。残りは 2 段目に同じ幅で左から並べる。
    private static var firstRowCount: Int { 3 }

    var body: some View {
      let values = PartOfSpeech.allCases
      let oneRowWidth = Self.chipWidth(width, count: values.count)
      VStack(alignment: .leading, spacing: Self.gap) {
        if labelsFit(oneRowWidth) {
          row(values[...], chipWidth: oneRowWidth)
        } else {
          let twoRowWidth = Self.chipWidth(width, count: Self.firstRowCount)
          row(values.prefix(Self.firstRowCount), chipWidth: twoRowWidth)
          row(values.dropFirst(Self.firstRowCount), chipWidth: twoRowWidth)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
    }

    /// `count` 個を間隔込みで `width` に並べたときの 1 個の幅。
    private static func chipWidth(_ width: CGFloat, count: Int) -> CGFloat {
      max((width - gap * CGFloat(count - 1)) / CGFloat(count), 0)
    }

    /// すべてのラベルが `chipWidth` のチップに 1 行で収まるか。
    private func labelsFit(_ chipWidth: CGFloat) -> Bool {
      let available = chipWidth - Self.horizontalPadding * 2
      let style = MobilePosChip.textStyle
      return PartOfSpeech.allCases.allSatisfy {
        style.width(of: String(localized: $0.label), scale: .none, textScale: textScale) <= available
      }
    }

    private func row(_ items: ArraySlice<PartOfSpeech>, chipWidth: CGFloat) -> some View {
      HStack(spacing: Self.gap) {
        ForEach(items, id: \.self) { pos in
          MobilePosChip(pos: pos, isSelected: selected.contains(pos)) { onToggle(pos) }
            .frame(width: chipWidth)
        }
      }
    }
  }

  /// 品詞の選択チップ 1 つ。
  private struct MobilePosChip: View {
    let pos: PartOfSpeech
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.palette) private var palette

    /// 太さは選択で変えない(選ぶたびに文字がずれるため)。
    static let textStyle = AppTextStyle(size: 13, weight: .w600)

    var body: some View {
      MobilePressable(action: action) {
        AppText(pos.label, style: Self.textStyle)
          .foregroundStyle(isSelected ? .white : palette.textAlpha(70))
          .lineLimit(1)
          .frame(maxWidth: .infinity)
          .padding(.vertical, 10)
          .background(MobileChoiceChipBackground(isSelected: isSelected, selectedFill: pos.selectedFill))
          .animation(.linear(duration: 0.12), value: isSelected)
      }
      .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
  }
#endif

import EitangochoData
import SwiftUI

/// 品詞の複数選択チップ(横並び・折り返し)。Flutter 版の PosChipSelector。
struct PosChipSelector: View {
  let selected: Set<PartOfSpeech>
  let onToggle: (PartOfSpeech) -> Void

  @Environment(\.uiScale) private var px

  var body: some View {
    FlowLayout(spacing: px(8), runSpacing: px(8)) {
      ForEach(PartOfSpeech.allCases, id: \.self) { pos in
        PosChip(pos: pos, isSelected: selected.contains(pos)) { onToggle(pos) }
      }
    }
  }
}

/// 品詞の選択チップ 1 つ。
struct PosChip: View {
  let pos: PartOfSpeech
  let isSelected: Bool
  let action: () -> Void

  @State private var isHovered = false
  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px

  var body: some View {
    // 選択中は品詞の色で塗り、文字を白にする。未選択はクイズの条件のチップと同じ淡いグレー。縁は付けない。
    // 選択しても太さは変えない。チップは文字の幅に合わせて伸び縮みするため、太字にすると押すたびに並びがずれる。
    AppText(pos.label, style: AppTextStyle(size: 12, weight: .w600))
      .foregroundStyle(isSelected ? .white : colors.textAlpha(70))
      .padding(.horizontal, px(13))
      .padding(.vertical, px(7))
      .background(Capsule().fill(isSelected ? pos.selectedFill : colors.borderAlpha(isHovered ? 11 : 7)))
      .hoverTap($isHovered, in: Capsule(), action: action)
      #if os(macOS)
        .pointerStyle(.link)
      #endif
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
  }
}

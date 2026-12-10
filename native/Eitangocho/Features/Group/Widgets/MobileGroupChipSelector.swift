#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版のグループの選択チップ(編集・登録シートの「グループ」の欄。複数選択可)と、末尾の「＋ 新しいグループ」。
  ///
  /// 品詞のチップ(MobilePosChipSelector)と同じ形・寸法にし、数が決まっていないので左から折り返して並べる。
  /// 選んでいるものはアクセントの淡い地 + 縁(品詞のバッジ色と区別する)。
  struct MobileGroupChipSelector: View {
    let groups: [WordGroup]
    let selected: Set<String>
    let onToggle: (WordGroup) -> Void
    let onAdd: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      FlowLayout(spacing: 6, runSpacing: 6) {
        ForEach(groups) { group in
          let isSelected = selected.contains(group.id)
          MobilePressable(action: { onToggle(group) }) {
            chip(group.name, selected: isSelected)
              .foregroundStyle(isSelected ? palette.accentOnSoft : palette.textAlpha(55))
              .background(Capsule().fill(isSelected ? palette.accentSoft : palette.surface))
              .overlay(Capsule().strokeBorder(isSelected ? palette.accentLine : palette.borderAlpha(28), lineWidth: 1))
              .animation(.linear(duration: 0.12), value: isSelected)
          }
          .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
        MobilePressable(action: onAdd) {
          chip("＋ " + String(localized: .newGroup), selected: false)
            .foregroundStyle(palette.accent)
            .overlay(Capsule().strokeBorder(palette.accentLine, style: StrokeStyle(lineWidth: 1, dash: [3, 3])))
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chip(_ label: String, selected: Bool) -> some View {
      AppText(label, style: AppTextStyle(size: 13, weight: selected ? .w700 : .w500))
        .lineLimit(1)
        .padding(.horizontal, 14)
        .padding(.vertical, 9 + 1)
    }
  }
#endif

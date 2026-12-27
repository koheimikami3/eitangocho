#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版のグループの選択チップ(編集ダイアログ・登録の画面の「グループ」の欄。複数選択可)と、末尾の「＋ 新しいグループ」。
  ///
  /// 品詞のチップ(PosChip)と同じ形・寸法にする。地と文字の色も同じ(選択中は淡いアクセント色、未選択は淡いグレー)。
  struct GroupChipSelector: View {
    let groups: [WordGroup]
    let selected: Set<String>
    let onToggle: (WordGroup) -> Void
    let onAdd: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      FlowLayout(spacing: px(8), runSpacing: px(8)) {
        ForEach(groups) { group in
          let isSelected = selected.contains(group.id)
          chip(group.name)
            .foregroundStyle(isSelected ? colors.accentOnSoft : colors.textAlpha(70))
            .background(Capsule().fill(isSelected ? colors.accentSoftButton : colors.borderAlpha(7)))
            .contentShape(Capsule())
            .onTapGesture { onToggle(group) }
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        }
        chip("＋ " + String(localized: .newGroup))
          .foregroundStyle(colors.accentOnSoft)
          .background(Capsule().fill(colors.borderAlpha(7)))
          .contentShape(Capsule())
          .onTapGesture(perform: onAdd)
          .accessibilityAddTraits(.isButton)
      }
      .pointerStyle(.link)
    }

    private func chip(_ label: String) -> some View {
      // 品詞のチップと同じく、選んでも太さは変えない(幅が変わって並びがずれるため)。
      AppText(label, style: AppTextStyle(size: 12, weight: .w600))
        .lineLimit(1)
        .padding(.horizontal, px(14 + 1))
        .padding(.vertical, px(5 + 1))
    }
  }
#endif

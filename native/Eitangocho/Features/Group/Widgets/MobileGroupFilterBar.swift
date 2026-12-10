#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版の全単語の絞り込み(ヘッダの 2 段目)。🔖 の丸の横に利用者のグループのチップを並べ、末尾の ＋ でグループの編集シートを開く。
  ///
  /// 押すとそのグループだけに絞り、もう一度押すと外す(絞れるのは 1 つだけ)。メニューに隠さず並べるのは、
  /// どのグループがあるか・どれで絞っているかが開かなくても見えるため(2026-12-10 のユーザー判断)。
  /// 入り切らなければ横にスクロールし、両端は画面の端まで流れる(並び替えはタイトルの行へ移した。2026-12-11 のユーザー判断)。
  /// 🔖 は文字を付けない丸のまま(2026-11-08 のユーザー判断)。グループが 1 つも無ければ ＋ を「＋ グループ」にして、
  /// 何のボタンかを文字で伝える。
  /// どれもヘッダ右上の 🔍・⚙ と同じガラスにし、絞っているものはアクセント色を付けたガラス(右下の ＋ と同じ)にする。
  struct MobileGroupFilterBar: View {
    let shell: MainShellModel
    let store: WordStore
    let onEditGroups: () -> Void

    @Environment(\.palette) private var palette

    /// 丸・チップの高さ。
    static let diameter: CGFloat = 36
    private static var spacing: CGFloat { 8 }
    /// ガラスの影がスクロールの枠で切れないよう、上下に空けておく幅。
    private static var shadowInset: CGFloat { 8 }

    var body: some View {
      let current = store.liveGroupFilter(shell.groupFilter)
      ScrollView(.horizontal) {
        HStack(spacing: Self.spacing) {
          bookmarkButton(isOn: current == WordGroup.bookmarkID)
          ForEach(store.groups) { group in
            groupChip(group, isOn: current == group.id)
          }
          addButton
        }
        .padding(.vertical, Self.shadowInset)
      }
      .scrollIndicators(.hidden)
      // 両端はヘッダの余白の外(画面の端)までスクロールさせ、余白の所で唐突に切れて見えないようにする。
      .contentMargins(.horizontal, AppDimensions.mobilePadding, for: .scrollContent)
      .padding(.horizontal, -AppDimensions.mobilePadding)
      .padding(.vertical, -Self.shadowInset)
    }

    private func bookmarkButton(isOn: Bool) -> some View {
      MobileGlassCircleButton(
        accessibilityLabel: String(localized: .bookmarksFilter), size: Self.diameter, prominent: isOn,
        customIcon: AnyView(BookmarkIcon(filled: isOn, color: isOn ? Color.white : palette.text, height: 16))
      ) {
        toggle(WordGroup.bookmarkID)
      }
      .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func groupChip(_ group: WordGroup, isOn: Bool) -> some View {
      Button {
        toggle(group.id)
      } label: {
        AppText(group.name, style: AppTextStyle(size: 12, weight: .w700))
          .foregroundStyle(isOn ? Color.white : palette.text)
          .lineLimit(1)
          .padding(.horizontal, 14)
          .frame(height: Self.diameter)
          .modifier(MobileFilterGlass(isOn: isOn))
      }
      .buttonStyle(.plain)
      .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    @ViewBuilder private var addButton: some View {
      if store.groups.isEmpty {
        Button(action: onEditGroups) {
          AppText("＋ " + String(localized: .groupsTitle), style: AppTextStyle(size: 12, weight: .w700))
            .foregroundStyle(palette.text)
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(height: Self.diameter)
            .modifier(MobileFilterGlass(isOn: false))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(.editGroups))
      } else {
        // 絵柄は丸に対する比をヘッダ右上の丸(44pt に 20pt)と揃え、隣の 🔖(高さ 16)とも並べて釣り合う大きさにする。
        MobileGlassCircleButton(
          systemName: "plus", accessibilityLabel: String(localized: .editGroups), iconSize: 16, size: Self.diameter,
          action: onEditGroups)
      }
    }

    /// 押したものに絞る。絞っているものを押したら外す。
    private func toggle(_ groupId: String) {
      let current = store.liveGroupFilter(shell.groupFilter)
      shell.setGroupFilter(current == groupId ? nil : groupId)
    }
  }

  /// チップの地。🔖 の丸(MobileGlassCircleButton)と同じ作り分けをカプセルで行う。
  private struct MobileFilterGlass: ViewModifier {
    let isOn: Bool

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
      if #available(iOS 26, *) {
        content.glassEffect(isOn ? .regular.tint(palette.accent).interactive() : .regular.interactive(), in: .capsule)
      } else if isOn {
        content
          .background(Capsule().fill(palette.buttonFill))
          .appShadows(palette.buttonShadow, in: Capsule(), scale: 1)
      } else {
        content
          .background(Capsule().fill(palette.surface))
          .appShadows(palette.elevation, in: Capsule(), scale: 1)
      }
    }
  }
#endif

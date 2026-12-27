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
  /// どれも影も縁も無い平らな灰色の面にし、絞っているものだけアクセント色で塗る。ヘッダ右上の 並び替え・🔍・⚙ は
  /// ガラスのまま残し、押すと何かが起きるボタン(ガラス)と絞り込みの切り替え(平ら)を見分けられるようにする
  /// (全部ガラスだと 8 個が同じ強さで浮いてごちゃついて見えたため。2026-12-11 のユーザー判断)。
  struct MobileGroupFilterBar: View {
    let shell: MainShellModel
    let store: WordStore
    let onEditGroups: () -> Void

    @Environment(\.palette) private var palette

    /// 丸・チップの高さ。平らにして軽くした分、ヘッダの丸(44pt)より一回り小さくする。
    static let diameter: CGFloat = 32
    private static var spacing: CGFloat { 8 }
    /// 🔖・＋ の絵柄の大きさ(丸に対する比をヘッダの丸の 44pt に 20pt と揃える)。
    private static var iconSize: CGFloat { 14 }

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
      }
      .scrollIndicators(.hidden)
      // 両端はヘッダの余白の外(画面の端)までスクロールさせ、余白の所で唐突に切れて見えないようにする。
      .contentMargins(.horizontal, AppDimensions.mobilePadding, for: .scrollContent)
      .padding(.horizontal, -AppDimensions.mobilePadding)
    }

    private func bookmarkButton(isOn: Bool) -> some View {
      MobilePressable(action: { toggle(WordGroup.bookmarkID) }) { _ in
        // 外形が同じでも、線だけの形は塗りより小さく見えるので、線のときを一回り大きくして揃って見えるようにする。
        BookmarkIcon(
          filled: isOn, color: isOn ? Color.white : palette.text, height: isOn ? Self.iconSize : Self.iconSize + 1.5)
          .frame(width: Self.diameter, height: Self.diameter)
          .modifier(MobileFilterChipFill(isOn: isOn))
      }
      .accessibilityLabel(Text(.bookmarksFilter))
      .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func groupChip(_ group: WordGroup, isOn: Bool) -> some View {
      MobilePressable(action: { toggle(group.id) }) { _ in
        AppText(group.name, style: AppTextStyle(size: 12, weight: .w700))
          .foregroundStyle(isOn ? Color.white : palette.text)
          .lineLimit(1)
          .padding(.horizontal, 14)
          .frame(height: Self.diameter)
          .modifier(MobileFilterChipFill(isOn: isOn))
      }
      .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    @ViewBuilder private var addButton: some View {
      if store.groups.isEmpty {
        MobilePressable(action: onEditGroups) { _ in
          AppText("＋ " + String(localized: .groupsTitle), style: AppTextStyle(size: 12, weight: .w700))
            .foregroundStyle(palette.text)
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(height: Self.diameter)
            .modifier(MobileFilterChipFill(isOn: false))
        }
        .accessibilityLabel(Text(.editGroups))
      } else {
        MobilePressable(action: onEditGroups) { _ in
          Image(systemName: "plus")
            .font(.system(size: Self.iconSize, weight: .semibold))
            .foregroundStyle(palette.text)
            .frame(width: Self.diameter, height: Self.diameter)
            .modifier(MobileFilterChipFill(isOn: false))
        }
        .accessibilityLabel(Text(.editGroups))
      }
    }

    /// 押したものに絞る。絞っているものを押したら外す。
    private func toggle(_ groupId: String) {
      let current = store.liveGroupFilter(shell.groupFilter)
      shell.setGroupFilter(current == groupId ? nil : groupId)
    }
  }

  /// チップの地。影も縁も付けない平らなカプセル(丸は幅と高さが同じカプセル)。絞っているものだけアクセント色で塗る。
  private struct MobileFilterChipFill: ViewModifier {
    let isOn: Bool

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
      content
        .background(Capsule().fill(isOn ? palette.accent : palette.chipFill))
        .contentShape(Capsule())
        .animation(.linear(duration: 0.12), value: isOn)
    }
  }
#endif

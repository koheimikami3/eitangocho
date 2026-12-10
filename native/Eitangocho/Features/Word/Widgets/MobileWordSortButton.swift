#if os(iOS)
  import SwiftUI

  /// iOS 版ヘッダの並び替えボタン(全単語のときだけ出す。Flutter 版の MobileWordSortButton)。
  ///
  /// 並び替えのアイコンだけの丸にし、タイトルの行の 🔍・⚙ の並びに置く(下の行はグループのチップに譲る。
  /// チップの行の右端に置くとチップがその手前で切れて見えたため。2026-12-11 のユーザー判断)。
  /// 今の並び順は開いたメニューのチェックで分かり、既定(登録日が新しい順)以外のときは
  /// アクセント色を付けたガラス(🔖・チップで絞っているときと同じ)にして、並び順を変えていることを知らせる。
  /// 押すと OS 標準のメニューで並び順を選ぶ(試作)。8 つから 1 つ選ぶだけなので、下からせり上がるシートより
  /// 押した所に開くメニューの方が軽く、ファイル・メモなどの並び替えとも同じ作法になる。
  struct MobileWordSortButton: View {
    let settings: SettingsStore

    @Environment(\.palette) private var palette

    /// メニューの区切り。基準(登録日・アルファベット・学習状態・正解数)ごとにまとめ、昇順・降順を 1 組に見せる。
    private static let sections: [[WordSortOrder]] = WordSortOrder.allCases.reduce(into: []) { result, order in
      if let last = result.last?.last, last.group == order.group {
        result[result.count - 1].append(order)
      } else {
        result.append([order])
      }
    }

    var body: some View {
      Menu {
        // 区切りは Section で付ける。Picker(.inline)に入れると Section が平らにならされて線が出ないため、
        // 項目は Toggle にしてメニュー標準のチェックで選んでいるものを示す。
        ForEach(Self.sections, id: \.self) { section in
          Section {
            ForEach(section, id: \.self) { order in
              Toggle(isOn: isSelected(order)) {
                Text(order.label)
              }
            }
          }
        }
      } label: {
        let changed = settings.wordSortOrder != .newest
        // 丸の大きさは隣の 🔍・⚙ と揃える。Material の sort は字面が枠の中で細く小さいので、
        // 絵柄は 🔍・⚙(SF Symbols の 20pt)と見た目の大きさが揃うよう大きめにする。
        let content = MaterialIconView(.sort, size: 26, color: changed ? .white : palette.text)
          .frame(width: MobileGlassCircleButton.diameter, height: MobileGlassCircleButton.diameter)
          .contentShape(Circle())
        if #available(iOS 26, *) {
          content.glassEffect(changed ? .regular.tint(palette.accent).interactive() : .regular.interactive(), in: .circle)
        } else if changed {
          content
            .background(Circle().fill(palette.buttonFill))
            .appShadows(palette.buttonShadow, in: Circle(), scale: 1)
        } else {
          // iOS 18 はガラスが無いので、🔍 などの丸と同じく面の色をカードと同じ影で浮かせる。
          content
            .background(Circle().fill(palette.surface))
            .appShadows(palette.elevation, in: Circle(), scale: 1)
        }
      }
      // アイコンだけなので、読み上げでは今の並び順まで名乗る。
      .accessibilityLabel(Text(.sortOrderLabel(settings.wordSortOrder.label)))
    }

    /// その並び順を選んでいるか。選んだら並び順を切り替える(選んでいるものを押し直しても外れない)。
    private func isSelected(_ order: WordSortOrder) -> Binding<Bool> {
      Binding(get: { settings.wordSortOrder == order }, set: { _ in settings.setWordSortOrder(order) })
    }
  }
#endif

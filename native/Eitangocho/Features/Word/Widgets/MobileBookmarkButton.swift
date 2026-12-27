#if os(iOS)
  import SwiftUI

  /// iOS 版のブックマークの 🔖(全単語の行で、付けた語にだけ 🔊 の左に置く。押すと外れる)。
  ///
  /// タップ領域は 30pt 四方で、絵柄はその中央に置く。🔊 と同じ 44pt 幅にすると、訳に回る幅が削られて早く省略されるため。
  /// 🔊 とはタップ領域を重ねない(重ねると 🔖 の右半分を押しても 🔊 が鳴る。2026-11-08 のユーザーの指摘)。
  struct MobileBookmarkButton: View {
    let isBookmarked: Bool
    let onToggle: (Bool) -> Void

    @Environment(\.palette) private var palette

    /// 塗りつぶしは同じ高さでも大きく見えるので、隣の 🔊 の絵柄と釣り合うまで小さくする。
    private static let iconSize: CGFloat = 13
    private static let tapWidth: CGFloat = 30

    var body: some View {
      let label: LocalizedStringResource = isBookmarked ? .removeBookmark : .addBookmark
      MobilePressable(action: { onToggle(!isBookmarked) }) {
        BookmarkIcon(
          filled: isBookmarked, color: isBookmarked ? palette.accent : palette.textAlpha(30), height: Self.iconSize)
          .frame(width: Self.tapWidth, height: MobilePronunciationButton.circleDiameter)
          .contentShape(Rectangle())
      }
      .accessibilityLabel(Text(label))
    }
  }
#endif

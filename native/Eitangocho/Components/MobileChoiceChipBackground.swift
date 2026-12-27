#if os(iOS)
  import SwiftUI

  /// 選択チップ(入力のシートの品詞・グループ、クイズの入口の条件)の地。選択中は淡いアクセント色(品詞だけは品詞の色)で塗り(枠なし)、未選択は細い枠だけにする。
  ///
  /// 未選択をグレーで塗ると、白い地に枠だけの入力欄の間で浮き、押せない物にも見えるため。
  struct MobileChoiceChipBackground: View {
    let isSelected: Bool
    /// 未選択の塗り。地が白くない画面に置くときは、白い面の色を渡す。
    var idleFill: Color = .clear
    /// 選択中の塗り。nil なら淡いアクセント色。
    var selectedFill: Color?

    @Environment(\.palette) private var palette

    var body: some View {
      Capsule()
        .fill(isSelected ? selectedFill ?? palette.accentSoftButton : idleFill)
        .overlay { Capsule().strokeBorder(isSelected ? .clear : palette.borderAlpha(16), lineWidth: 1) }
    }
  }
#endif

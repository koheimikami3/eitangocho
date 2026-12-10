#if os(iOS)
  import EitangochoData
  import SwiftUI

  /// iOS 版のグループの編集シートの 1 行(名前・語数・右端の「…」)。
  ///
  /// 名前の入力のアラートに削除のボタンまで積むと 4 段のボタンが縦に並んで重くなったため、
  /// 操作は「…」の OS 標準のメニュー(名前を変更 / 削除)に分け、アラートは「キャンセル」「保存」の 2 つにする
  /// (2026-12-11 のユーザー判断)。行のほかの所を押しても名前の変更を開く(いちばんよく使う操作の近道)。
  /// メニューを行全体に掛けないのは、iOS 26 のメニューが押した物(ラベル)から伸びて開き、
  /// 開いている間はラベルが消えるため。行全体だと名前と語数まで消えて見えた。
  struct MobileGroupRow: View {
    let group: WordGroup
    let wordCount: Int
    let onRename: () -> Void
    let onDelete: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      HStack(spacing: 0) {
        MobilePressable(style: .row, action: onRename) { pressed in
          HStack(spacing: 0) {
            AppText(group.name, style: AppTextStyle(size: 14))
              .foregroundStyle(palette.text)
              .lineLimit(1)
              .layoutPriority(1)
            Spacer(minLength: 12)
            AppText(.wordCount(wordCount), style: AppTextStyle(size: 13))
              .foregroundStyle(palette.textAlpha(40))
              .lineLimit(1)
          }
          .padding(.leading, 14)
          .padding(.vertical, 13)
          .frame(maxWidth: .infinity)
          .background(pressed ? palette.pressBackground : .clear)
        }
        Menu {
          Button(String(localized: .renameGroup), systemImage: "pencil", action: onRename)
          Button(String(localized: .deleteGroup), systemImage: "trash", role: .destructive, action: onDelete)
        } label: {
          Image(systemName: "ellipsis.circle")
            .font(.system(size: 17))
            .foregroundStyle(palette.textAlpha(40))
            // 押せる範囲は行の高さいっぱい・指先の幅(44pt)にする。
            .frame(width: 44)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.trailing, 4)
      }
      .fixedSize(horizontal: false, vertical: true)
    }
  }
#endif

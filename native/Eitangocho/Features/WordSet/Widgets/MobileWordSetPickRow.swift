#if os(iOS)
  import SwiftUI

  /// iOS 版の単語セットの、次に入る語の 1 行(印 + 単語 + 訳)。押すと印を付け外しする。
  ///
  /// 印は学習中のカードの「覚えた」と同じ部品を使う(印の付いた語を足す)。
  struct MobileWordSetPickRow: View {
    let word: String
    let meaning: String
    let checked: Bool
    let action: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      MobilePressable(style: .row, action: action) { pressed in
        HStack(spacing: 12) {
          MobileLearnedCheckbox(value: checked)
          VStack(alignment: .leading, spacing: 2) {
            AppText(word, style: AppTextStyle(size: 15, weight: .w600))
              .foregroundStyle(checked ? palette.text : palette.textAlpha(40))
            AppText(meaning, style: AppTextStyle(size: 12))
              .foregroundStyle(palette.textAlpha(checked ? 50 : 30))
              .lineLimit(1)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(pressed ? palette.pressBackground : .clear)
      }
      .accessibilityAddTraits(checked ? .isSelected : [])
    }
  }
#endif

import SwiftUI

/// 続けて登録するとき、直前の単語を登録できたことをカードの絵の下に出す一言(iOS・macOS で共用)。
struct RegisteredNotice: View {
  let word: String

  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
  #else
    @Environment(\.colors) private var palette
  #endif

  var body: some View {
    HStack(spacing: px(6)) {
      Image(systemName: "checkmark.circle.fill").font(.system(size: px(13))).accessibilityHidden(true)
      AppText(.wordRegistered(word), style: AppTextStyle(size: 13, weight: .w600))
    }
    .foregroundStyle(palette.success)
    .frame(maxWidth: .infinity)
  }
}

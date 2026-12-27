import SwiftUI

/// macOS 版フォームの項目名。入力欄(LabeledTextField)と品詞・グループのチップの見出しで同じ見た目にする
/// (iOS の MobileFieldLabel と同じ濃さ)。
struct FieldLabel: View {
  let label: String

  @Environment(\.colors) private var colors

  var body: some View {
    AppText(label, style: AppTextStyle(size: 12, weight: .w700))
      .foregroundStyle(colors.textAlpha(75))
  }
}

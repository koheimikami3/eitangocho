#if os(iOS)
  import SwiftUI

  /// iOS 版フォームの項目名(Flutter 版の MobileFieldLabel)。
  ///
  /// 入力欄(MobileLabeledField)と品詞チップの見出しで同じ見た目にするため共通化。
  struct MobileFieldLabel: View {
    let label: String

    @Environment(\.palette) private var palette

    var body: some View {
      AppText(label, style: AppTextStyle(size: 12, weight: .w700))
        .foregroundStyle(palette.textAlpha(75))
    }
  }
#endif

#if os(iOS)
  import SwiftUI

  /// アップデート後の最初の起動で出す、その版の変更点(出すかは WhatsNewPrompter が決める)。
  ///
  /// 面・見出し・ボタンは ATT の案内(MobileTrackingPromptDialog)にそろえる。行はストアのリリースノートの
  /// 1 行 = 1 項目なので、箇条書きにする。読むだけのダイアログなので、幕を押しても閉じられる。
  struct MobileWhatsNewDialog: View {
    let version: String
    let lines: [String]
    let onClose: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      AppDialogSurface(cornerRadius: 14) {
        VStack(spacing: 0) {
          DialogArtBand(height: 118) { WordCardTrio().scaleEffect(0.8) }
          VStack(alignment: .leading, spacing: 0) {
            AppText(.whatsNewTitle(version), style: AppTextStyle(size: 19, weight: .w700))
              .foregroundStyle(palette.text)
            VStack(alignment: .leading, spacing: 10) {
              ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .firstTextBaseline, spacing: 9) {
                  // 印は品詞の点と同じ小さな丸にする。チェックは Pro 版の案内で「手に入るもの」に使っているので避ける。
                  Circle().fill(palette.accent).frame(width: 6, height: 6)
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 2.5 }
                    .accessibilityHidden(true)
                  AppText(line, style: AppTextStyle(size: 14, height: 1.5))
                }
              }
            }
            .foregroundStyle(palette.text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 14)
            MobileFilledButton(label: String(localized: .ok), expands: true, action: onClose)
              .padding(.top, 22)
          }
          .multilineTextAlignment(.leading)
          .fixedSize(horizontal: false, vertical: true)
          .padding(EdgeInsets(top: 20, leading: 22, bottom: 22, trailing: 22))
        }
      }
    }

    /// 出す。閉じるのは待たない(通知から開いたときの `AppOverlay.dismissAll()` で消えても、待つ処理が取り残されないように)。
    static func present(version: String, lines: [String], overlay: AppOverlay) {
      overlay.present { dismiss in
        MobileWhatsNewDialog(version: version, lines: lines, onClose: dismiss)
      }
    }
  }
#endif

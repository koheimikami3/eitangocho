#if os(iOS)
  import SwiftUI

  /// アップデート後の最初の起動で出す、その版の変更点(出すかは WhatsNewPrompter が決める)。
  ///
  /// 面・見出し・ボタンは ATT の案内(MobileTrackingPromptDialog)にそろえる。行はストアのリリースノートの
  /// 1 行 = 1 項目なので、左寄せの箇条書きにする。読むだけのダイアログなので、幕を押しても閉じられる。
  struct MobileWhatsNewDialog: View {
    let version: String
    let lines: [String]
    let onClose: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      AppDialogSurface(cornerRadius: 14) {
        VStack(spacing: 0) {
          AppText(.whatsNewTitle(version), style: AppTextStyle(size: 17, weight: .w700))
            .foregroundStyle(palette.text)
            .multilineTextAlignment(.center)
          VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
              HStack(alignment: .firstTextBaseline, spacing: 4) {
                AppText("・", style: AppTextStyle(size: 14))
                AppText(line, style: AppTextStyle(size: 14))
                  .fixedSize(horizontal: false, vertical: true)
              }
            }
            // 機能を並べただけで終わらないよう、どの版でも同じ結びの一文を置く(箇条の点は付けない)。
            AppText(.whatsNewClosing, style: AppTextStyle(size: 14))
              .fixedSize(horizontal: false, vertical: true)
              .padding(.top, 8)
          }
          .foregroundStyle(palette.textAlpha(70))
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.top, 12)
          MobileFilledButton(label: String(localized: .ok), expands: true, action: onClose)
            .padding(.top, 24)
        }
        .padding(EdgeInsets(top: 28, leading: 24, bottom: 24, trailing: 24))
        .frame(width: 328)
      }
    }

    /// 出す。閉じるのは待たない(通知から開いたときの `AppOverlay.dismissAll()` で消えても、待つ処理が取り残されないように)。
    /// 幕は ATT の案内と同じ。
    static func present(version: String, lines: [String], overlay: AppOverlay) {
      overlay.present(barrier: Color(argb: 0x6614_1923)) { dismiss in
        MobileWhatsNewDialog(version: version, lines: lines, onClose: dismiss)
      }
    }
  }
#endif

#if os(macOS)
  import SwiftUI

  /// macOS 版の、アップデート後の最初の起動で出すその版の変更点(出すかは WhatsNewPrompter が決める)。
  ///
  /// 中身は iOS の MobileWhatsNewDialog と同じ(行はストアのリリースノートの 1 行 = 1 項目なので左寄せの箇条書きにし、
  /// どの版でも同じ結びの一文を置く)。面・文字の大きさはリマインダーの許可の案内(ReminderPromptDialog)にそろえる。
  /// 読むだけのダイアログなので、幕を押しても閉じられる。
  struct WhatsNewDialog: View {
    let version: String
    let lines: [String]
    let onClose: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      AppDialogSurface(cornerRadius: 13) {
        VStack(spacing: 0) {
          AppText(.whatsNewTitle(version), style: AppTextStyle(size: 15, weight: .w700))
            .foregroundStyle(colors.textPrimary)
            .multilineTextAlignment(.center)
          VStack(alignment: .leading, spacing: px(6)) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
              HStack(alignment: .firstTextBaseline, spacing: px(4)) {
                AppText("・", style: AppTextStyle(size: 13, height: 1.6))
                AppText(line, style: AppTextStyle(size: 13, height: 1.6))
                  .fixedSize(horizontal: false, vertical: true)
              }
            }
            AppText(.whatsNewClosing, style: AppTextStyle(size: 13, height: 1.6))
              .fixedSize(horizontal: false, vertical: true)
              .padding(.top, px(6))
          }
          .foregroundStyle(colors.textSecondary)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.top, px(10))
          AppFilledButton(label: String(localized: .ok), expands: true, action: onClose)
            .padding(.top, px(20))
        }
        .padding(px(24))
        .frame(width: px(340))
      }
    }

    /// 出す。閉じるのは待たない(通知から開いたときの `AppOverlay.dismissAll()` で消えても、待つ処理が取り残されないように)。
    @MainActor
    static func present(version: String, lines: [String], overlay: AppOverlay) {
      overlay.present { dismiss in
        WhatsNewDialog(version: version, lines: lines, onClose: dismiss)
      }
    }
  }
#endif

#if os(macOS)
  import SwiftUI

  /// macOS 版の、アップデート後の最初の起動で出すその版の変更点(出すかは WhatsNewPrompter が決める)。
  ///
  /// 行はストアのリリースノートの 1 行 = 1 項目なので、左寄せの箇条書きにする(iOS の MobileWhatsNewDialog と同じ)。
  /// 面・文字の大きさはリマインダーの許可の案内(ReminderPromptDialog)にそろえる。
  /// 読むだけのダイアログなので、幕を押しても閉じられる。
  struct WhatsNewDialog: View {
    let version: String
    let lines: [String]
    let onClose: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      AppDialogSurface(cornerRadius: 14) {
        VStack(spacing: 0) {
          DialogArtBand(height: 118) { WordCardTrio().scaleEffect(0.8) }
          VStack(alignment: .leading, spacing: 0) {
            AppText(.whatsNewTitle(version), style: AppTextStyle(size: 19, weight: .w700))
              .foregroundStyle(colors.textPrimary)
              .multilineTextAlignment(.leading)
            VStack(alignment: .leading, spacing: px(8)) {
              ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .firstTextBaseline, spacing: px(9)) {
                  // 印は品詞の点と同じ小さな丸にする(iOS と同じ)。
                  Circle().fill(colors.accent).frame(width: px(6), height: px(6))
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] + px(2) }
                    .accessibilityHidden(true)
                  AppText(line, style: AppTextStyle(size: 13, height: 1.6))
                    .fixedSize(horizontal: false, vertical: true)
                }
              }
            }
            .foregroundStyle(colors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, px(14))
            AppFilledButton(label: String(localized: .ok), expands: true, action: onClose)
              .padding(.top, px(20))
          }
          .padding(px(24))
        }
        .frame(width: px(360))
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

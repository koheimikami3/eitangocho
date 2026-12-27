#if os(macOS)
  import SwiftUI

  /// macOS 版の、学習のリマインダーの許可を求める前の案内(ReminderPrompter の `ask`)。
  ///
  /// iOS の MobileReminderPromptDialog と同じ決まり: ボタンは「次へ」だけにし、押したら必ず OS の許可の確認へ進む
  /// (案内だけ閉じて OS の確認を出さずに済ませる作りは、許可の前置きとして審査で断られることがあるため)。
  /// 断りたい人は OS の確認で断れる。幕を押しても閉じない。面・文字の大きさは Pro の案内(ProOfferDialog)にそろえる。
  struct ReminderPromptDialog: View {
    let onNext: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      AppDialogSurface(cornerRadius: 14) {
        VStack(spacing: 0) {
          DialogArtBand(height: NotificationArt.bandHeight) { NotificationArt() }
          VStack(alignment: .leading, spacing: 0) {
            AppText(.reminderPromptTitle, style: AppTextStyle(size: 19, weight: .w700))
              .foregroundStyle(colors.textPrimary)
            AppText(.reminderPromptBody, style: AppTextStyle(size: 13, height: 1.6))
              .foregroundStyle(colors.textSecondary)
              .fixedSize(horizontal: false, vertical: true)
              .padding(.top, px(10))
            AppFilledButton(label: String(localized: .reminderPromptNext), expands: true, action: onNext)
              .padding(.top, px(20))
          }
          .multilineTextAlignment(.leading)
          .padding(px(24))
        }
        .frame(width: px(360))
      }
    }

    /// 出して、「次へ」が押されるまで待つ。
    @MainActor
    static func show(overlay: AppOverlay) async {
      await withCheckedContinuation { continuation in
        overlay.present(dismissible: false) { dismiss in
          ReminderPromptDialog {
            dismiss()
            continuation.resume()
          }
        }
      }
    }
  }
#endif

#if os(macOS)
  import AppKit
  import SwiftUI

  /// macOS 版の設定の「通知」の欄(今は学習のリマインダーのトグル 1 つ。iOS の MobileReminderRows と同じ)。
  ///
  /// トグルは「設定でオン かつ OS が許可」のときだけオンに見せる。実際に届くかどうかと合わせるため
  /// (OS で拒否されているのにオンに見えると、届かない理由が分からない)。OS の許可はシステム設定で変わりうるので、
  /// アプリが前面に戻るたびに読み直す(macOS の scenePhase はほかのアプリへ切り替えても active のままのため)。
  struct ReminderRows: View {
    let client: any NotificationClient
    let scheduler: ReminderScheduler
    let settings: SettingsStore

    @Environment(\.appOverlay) private var overlay

    /// OS の許可の状態。読むまでは nil(オフに見せる)。
    @State private var authorization: NotificationAuthorization?

    var body: some View {
      SettingsSection(title: String(localized: .sectionNotifications)) {
        SettingsCard {
          SettingsToggleRow(
            label: String(localized: .studyReminder),
            value: settings.reminderEnabled && authorization == .authorized
          ) { isOn in
            Task { await toggle(isOn) }
          }
        }
      }
      .task { authorization = await client.authorization() }
      .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
        Task { authorization = await client.authorization() }
      }
    }

    private func toggle(_ isOn: Bool) async {
      guard isOn else {
        settings.setReminderEnabled(false)
        await scheduler.reschedule()
        return
      }
      switch await client.authorization() {
      case .notDetermined:
        // 許可されなくてもアプリ側はオンのままにする(後でシステム設定で許可すれば、そのまま届くようにするため)。
        settings.setReminderEnabled(true)
        _ = await client.requestAuthorization()
      case .denied:
        // OS の許可はアプリからは戻せないので、システム設定へ案内する。トグルはオフに見えたまま。
        overlay?.present { dismiss in NotificationsDeniedDialog(dismiss: dismiss) }
        return
      case .authorized:
        settings.setReminderEnabled(true)
      }
      authorization = await client.authorization()
      await scheduler.reschedule()
    }
  }

  /// 通知が OS で拒否されているときの案内。2 択の見た目は削除の確認(DeleteConfirmDialog)にそろえる。
  private struct NotificationsDeniedDialog: View {
    let dismiss: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.openURL) private var openURL

    var body: some View {
      AppDialogSurface(cornerRadius: 13) {
        VStack(spacing: 0) {
          AppText(.notificationsDeniedTitle, style: AppTextStyle(size: 15, weight: .w700))
            .foregroundStyle(colors.textPrimary)
          Spacer().frame(height: px(8))
          AppText(.notificationsDeniedBodyMac, style: AppTextStyle(size: 12))
            .foregroundStyle(colors.textSecondary)
          Spacer().frame(height: px(12))
          HStack(spacing: px(10)) {
            AppOutlinedButton(label: String(localized: .cancel), expands: true, action: dismiss)
            AppFilledButton(label: String(localized: .openSystemSettings), expands: true) {
              dismiss()
              // 通知の許可を戻せるのはシステム設定の「通知」の、このアプリの項目だけ。
              if let url = Self.notificationSettingsURL { openURL(url) }
            }
          }
        }
        .multilineTextAlignment(.center)
        .frame(width: px(380))
        .padding(px(24))
      }
    }

    /// システム設定の「通知」の、このアプリの項目(`id` に bundle ID を渡すと、その項目を開く)。
    private static var notificationSettingsURL: URL? {
      let base = "x-apple.systempreferences:com.apple.Notifications-Settings.extension"
      guard let id = Bundle.main.bundleIdentifier else { return URL(string: base) }
      return URL(string: "\(base)?id=\(id)")
    }
  }
#endif

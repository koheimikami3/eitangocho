#if os(iOS)
  import SwiftUI
  import UIKit

  /// iOS 版の設定の「通知」の欄(今は学習のリマインダーのトグル 1 つ。通知の項目を足すときはこの欄に並べる)。
  ///
  /// トグルは「設定でオン かつ OS が許可」のときだけオンに見せる。実際に届くかどうかと合わせるため
  /// (OS で拒否されているのにオンに見えると、届かない理由が分からない)。OS の許可は設定アプリで変わりうるので、
  /// 前面に戻るたびに読み直す。
  struct MobileReminderRows: View {
    let client: any NotificationClient
    let scheduler: ReminderScheduler
    let settings: SettingsStore

    @Environment(\.scenePhase) private var scenePhase

    /// OS の許可の状態。読むまでは nil(オフに見せる)。
    @State private var authorization: NotificationAuthorization?

    var body: some View {
      VStack(spacing: 8) {
        MobileSettingsSection(title: String(localized: .sectionNotifications)) {
          MobileSettingsToggleRow(
            label: String(localized: .studyReminder),
            value: settings.reminderEnabled && authorization == .authorized
          ) { isOn in
            Task { await toggle(isOn) }
          }
        }
        MobileSettingsCaption(text: String(localized: .studyReminderCaption))
      }
      .onChange(of: scenePhase, initial: true) { _, phase in
        guard phase == .active else { return }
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
        // 許可されなくてもアプリ側はオンのままにする(後で設定アプリで許可すれば、そのまま届くようにするため)。
        settings.setReminderEnabled(true)
        _ = await client.requestAuthorization()
      case .denied:
        // OS の許可はアプリからは戻せないので、設定アプリへ案内する。トグルはオフに見えたまま。
        presentDeniedAlert()
        return
      case .authorized:
        settings.setReminderEnabled(true)
      }
      authorization = await client.authorization()
      await scheduler.reschedule()
    }

    /// 通知が OS で拒否されているときの案内(OS のアラート。2 択の確認は削除の確認と同じく OS のものにそろえる)。
    private func presentDeniedAlert() {
      guard let presenter = UIApplication.shared.topViewController else { return }
      let alert = UIAlertController(
        title: String(localized: .notificationsDeniedTitle), message: String(localized: .notificationsDeniedBody),
        preferredStyle: .alert)
      alert.addAction(UIAlertAction(title: String(localized: .cancel), style: .cancel))
      let open = UIAlertAction(title: String(localized: .openSettingsApp), style: .default) { _ in
        // 通知の許可を戻せるのは設定アプリのこのアプリの「通知」だけ。
        guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
        UIApplication.shared.open(url)
      }
      alert.addAction(open)
      alert.preferredAction = open
      presenter.present(alert, animated: true)
    }
  }
#endif

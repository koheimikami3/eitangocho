#if os(iOS)
  import UIKit

  /// 保存していない入力を捨ててよいかの確認(登録・編集シート)。削除の確認(MobileDeleteConfirmDialog)と同じく OS のアラートで出す。
  enum MobileDiscardConfirmDialog {
    @MainActor
    static func present(onDiscard: @escaping () -> Void) {
      guard let presenter = UIApplication.shared.topViewController else { return }
      let alert = UIAlertController(
        title: String(localized: .discardConfirmTitle), message: nil, preferredStyle: .alert)
      alert.addAction(UIAlertAction(title: String(localized: .discardConfirmCancel), style: .cancel))
      alert.addAction(UIAlertAction(title: String(localized: .discardConfirmOk), style: .destructive) { _ in onDiscard() })
      presenter.present(alert, animated: true)
    }
  }
#endif

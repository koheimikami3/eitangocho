#if os(iOS)
  import EitangochoData
  import UIKit

  /// iOS 版のグループの名前の入力(作る・名前を変える)。OS のアラートに入力欄を付けて出す。
  ///
  /// 削除の確認(MobileDeleteConfirmDialog)と同じく OS のアラートにする(iOS 26 以降の Liquid Glass に馴染むため)。
  /// アラートは押すと閉じてしまい入力をやり直させられないので、名前が使えない間は確定のボタンを押せなくし、
  /// 理由(長すぎ・重複)を本文に出す。空のときは理由を出さない(打ち始める前から叱らないため)。
  enum MobileGroupNameDialog {
    /// `group` を渡すと名前の変更、nil なら新しく作る。ボタンは「キャンセル」「保存(作成)」の 2 つだけにして横に並べる
    /// (削除はグループの行のメニューから。MobileGroupRow)。
    /// `screen` は計測用で、作るときだけ使う。
    @MainActor
    static func present(
      store: WordStore, group: WordGroup? = nil, screen: GroupScreen = .groups, onCreated: @escaping (WordGroup) -> Void = { _ in }
    ) {
      guard let presenter = UIApplication.shared.topViewController else { return }
      let alert = UIAlertController(
        title: String(localized: group == nil ? .newGroup : .renameGroup), message: nil, preferredStyle: .alert)
      let confirm = UIAlertAction(title: String(localized: group == nil ? .createGroup : .save), style: .default) {
        [weak alert] _ in
        let name = alert?.textFields?.first?.text ?? ""
        // 確定のボタンは使える名前のときだけ押せるが、押すまでにほかの端末から同じ名前が届くこともあるので確かめ直す。
        guard store.validateGroupName(name, excluding: group?.id) == nil else { return }
        Task {
          if let group {
            _ = await store.renameGroup(group, to: name)
          } else if let created = await store.createGroup(named: name, screen: screen) {
            onCreated(created)
          }
        }
      }
      let validator = NameValidator(store: store, excludingId: group?.id, alert: alert, confirm: confirm)
      alert.addTextField { field in
        field.placeholder = String(localized: .groupNamePlaceholder)
        field.text = group?.name
        field.clearButtonMode = .whileEditing
        field.autocapitalizationType = .sentences
        field.returnKeyType = .done
        field.addTarget(validator, action: #selector(NameValidator.textChanged(_:)), for: .editingChanged)
      }
      alert.addAction(UIAlertAction(title: String(localized: .cancel), style: .cancel))
      alert.addAction(confirm)
      alert.preferredAction = confirm
      validator.update(alert.textFields?.first?.text ?? "")
      // アラートが閉じるまで検証の対象を保つ(UITextField は target を弱く持つため)。
      objc_setAssociatedObject(alert, &NameValidator.key, validator, .OBJC_ASSOCIATION_RETAIN)
      presenter.present(alert, animated: true)
    }

    /// 「新しいグループ」を押したとき。Pro なら名前の入力を出し、そうでなければ Pro 版の案内を出す
    /// (グループを作るのは Pro。購入状態がまだ分からない間も案内にする。案内から購入・復元できる)。
    /// `screen` は押した画面(計測用)。
    @MainActor
    static func presentCreate(
      store: WordStore, screen: GroupScreen, purchase: PurchaseModel?, overlay: AppOverlay?,
      onCreated: @escaping (WordGroup) -> Void = { _ in }
    ) {
      guard let purchase else { return }
      if purchase.proUnlocked {
        present(store: store, screen: screen, onCreated: onCreated)
      } else {
        store.groupCreateLocked(screen: screen)
        MobileProOfferDialog.present(purchase: purchase, source: .group, highlight: .group, overlay: overlay)
      }
    }

    /// グループの削除の確認。確定すると消す(単語は消えない)。
    @MainActor
    static func confirmDelete(_ group: WordGroup, store: WordStore) {
      guard let presenter = UIApplication.shared.topViewController else { return }
      let alert = UIAlertController(
        title: String(localized: .deleteGroupConfirmTitle(group.name)),
        message: String(localized: .deleteGroupConfirmBody), preferredStyle: .alert)
      alert.addAction(UIAlertAction(title: String(localized: .deleteConfirmCancel), style: .cancel))
      alert.addAction(
        UIAlertAction(title: String(localized: .deleteConfirmOk), style: .destructive) { _ in
          Task { await store.deleteGroup(group) }
        })
      presenter.present(alert, animated: true)
    }

    /// 入力のたびに名前を確かめ、確定のボタンと本文を切り替える。
    @MainActor
    private final class NameValidator: NSObject {
      nonisolated(unsafe) static var key = 0
      let store: WordStore
      let excludingId: String?
      weak var alert: UIAlertController?
      let confirm: UIAlertAction

      init(store: WordStore, excludingId: String?, alert: UIAlertController, confirm: UIAlertAction) {
        self.store = store
        self.excludingId = excludingId
        self.alert = alert
        self.confirm = confirm
      }

      @objc func textChanged(_ field: UITextField) {
        update(field.text ?? "")
      }

      func update(_ name: String) {
        let error = store.validateGroupName(name, excluding: excludingId)
        confirm.isEnabled = error == nil
        alert?.message =
          switch error {
          case .tooLong: String(localized: .groupNameTooLong(WordGroup.maxNameLength))
          case .duplicate: String(localized: .groupNameDuplicate)
          case .empty, nil: nil
          }
      }
    }
  }
#endif

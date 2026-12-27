#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版のグループの名前の入力(作る・名前を変える)。名前を変えるときは削除のボタンも出す。
  ///
  /// iOS は OS のアラート(MobileGroupNameDialog)だが、macOS は表示倍率に従わず小さく見えるので、
  /// 削除の確認(DeleteConfirmDialog)と同じく自前のダイアログにする。
  /// 名前が使えない理由(長すぎ・重複)は打っている間に欄の下へ出す。空のときは出さない(打ち始める前から叱らないため)。
  struct GroupNameDialog: View {
    let store: WordStore
    /// 名前を変えるグループ。nil なら新しく作る。
    let group: WordGroup?
    /// 作った画面(計測用。名前を変えるときは使わない)。
    let screen: GroupScreen
    let dismiss: () -> Void
    var onCreated: (WordGroup) -> Void = { _ in }

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px
    @Environment(\.appOverlay) private var overlay
    @State private var name: String
    @FocusState private var focused: Bool

    init(
      store: WordStore, group: WordGroup?, screen: GroupScreen = .groups, dismiss: @escaping () -> Void,
      onCreated: @escaping (WordGroup) -> Void = { _ in }
    ) {
      self.store = store
      self.group = group
      self.screen = screen
      self.dismiss = dismiss
      self.onCreated = onCreated
      _name = State(initialValue: group?.name ?? "")
    }

    var body: some View {
      let error = store.validateGroupName(name, excluding: group?.id)
      AppDialogSurface(cornerRadius: 14) {
        VStack(alignment: .leading, spacing: 0) {
          AppText(group == nil ? .newGroup : .editGroupTitle, style: AppTextStyle(size: 19, weight: .w700))
            .foregroundStyle(colors.textPrimary)
          Spacer().frame(height: px(14))
          LabeledTextField(
            label: String(localized: .groupNamePlaceholder), text: $name, hint: String(localized: .groupNamePlaceholder),
            onSubmit: confirm, focus: $focused)
          if let message = Self.message(error) {
            Spacer().frame(height: px(8))
            AppText(message, style: AppTextStyle(size: 12))
              .foregroundStyle(colors.danger)
          }
          Spacer().frame(height: px(18))
          HStack(spacing: px(10)) {
            AppFilledButton(label: String(localized: group == nil ? .createGroup : .save), action: confirm)
            AppOutlinedButton(label: String(localized: .cancel), action: dismiss)
            Spacer(minLength: 0)
            if let group {
              AppOutlinedButton(
                label: String(localized: .deleteGroupEllipsis), textColor: colors.danger,
                hoverBackground: colors.dangerHoverBackground
              ) {
                dismiss()
                GroupDeleteConfirmDialog.present(group, store: store, overlay: overlay)
              }
            }
          }
        }
        .frame(width: px(380))
        .padding(px(24))
      }
      .onAppear { focused = true }
    }

    private static func message(_ error: GroupNameError?) -> String? {
      switch error {
      case .tooLong: String(localized: .groupNameTooLong(WordGroup.maxNameLength))
      case .duplicate: String(localized: .groupNameDuplicate)
      case .empty, nil: nil
      }
    }

    /// 使える名前のときだけ書いて閉じる(使えなければ理由を出したまま開いておく)。
    private func confirm() {
      guard store.validateGroupName(name, excluding: group?.id) == nil else { return }
      let name = name
      dismiss()
      Task {
        if let group {
          _ = await store.renameGroup(group, to: name)
        } else if let created = await store.createGroup(named: name, screen: screen) {
          onCreated(created)
        }
      }
    }

    @MainActor
    static func present(store: WordStore, group: WordGroup? = nil, overlay: AppOverlay?) {
      overlay?.present { dismiss in
        GroupNameDialog(store: store, group: group, dismiss: dismiss)
      }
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
        overlay?.present { dismiss in
          GroupNameDialog(store: store, group: nil, screen: screen, dismiss: dismiss, onCreated: onCreated)
        }
      } else {
        store.groupCreateLocked(screen: screen)
        ProOfferDialog.present(purchase: purchase, source: .group, highlight: .group, overlay: overlay)
      }
    }
  }
#endif

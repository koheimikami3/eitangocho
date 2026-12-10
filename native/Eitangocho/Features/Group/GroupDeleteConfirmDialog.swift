#if os(macOS)
  import EitangochoData
  import SwiftUI

  /// macOS 版のグループの削除の確認(単語の DeleteConfirmDialog と同じ形)。確定すると消す(単語は消えない)。
  struct GroupDeleteConfirmDialog: View {
    let group: WordGroup
    let store: WordStore
    let dismiss: () -> Void

    @Environment(\.colors) private var colors
    @Environment(\.uiScale) private var px

    var body: some View {
      AppDialogSurface(cornerRadius: 13) {
        VStack(spacing: 0) {
          AppText(.deleteGroupConfirmTitle(group.name), style: AppTextStyle(size: 15, weight: .w700))
            .foregroundStyle(colors.textPrimary)
            .multilineTextAlignment(.center)
          Spacer().frame(height: px(8))
          AppText(.deleteGroupConfirmBody, style: AppTextStyle(size: 12))
            .foregroundStyle(colors.textSecondary)
            .multilineTextAlignment(.center)
          Spacer().frame(height: px(12))
          HStack(spacing: px(10)) {
            AppOutlinedButton(label: String(localized: .deleteConfirmCancel), expands: true, action: dismiss)
            AppFilledButton(
              label: String(localized: .deleteConfirmOk), color: colors.danger, hoverColor: colors.dangerHover,
              expands: true
            ) {
              dismiss()
              Task { await store.deleteGroup(group) }
            }
          }
        }
        .frame(width: px(380))
        .padding(px(24))
      }
    }

    @MainActor
    static func present(_ group: WordGroup, store: WordStore, overlay: AppOverlay?) {
      overlay?.present { dismiss in
        GroupDeleteConfirmDialog(group: group, store: store, dismiss: dismiss)
      }
    }
  }
#endif

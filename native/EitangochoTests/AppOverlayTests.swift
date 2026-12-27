import SwiftUI
import Testing

@testable import Eitangocho

/// AppOverlay の層を出すときの振る舞い。
@MainActor
struct AppOverlayTests {
  @Test func ダイアログもシートも押し出す画面も出す前に下の入力欄のフォーカスを外す() {
    let overlay = AppOverlay()
    var endEditingCount = 0
    overlay.endEditing = { endEditingCount += 1 }

    overlay.present { _ in EmptyView() }
    #expect(endEditingCount == 1)
    overlay.presentSheet { _ in EmptyView() }
    #expect(endEditingCount == 2)
    overlay.push { EmptyView() }
    #expect(endEditingCount == 3)
  }

  @Test func シートの未保存の判定は次のシートへ持ち越さない() {
    let overlay = AppOverlay()
    overlay.endEditing = {}
    overlay.presentSheet { _ in EmptyView() }
    overlay.sheetHasUnsavedChanges = { true }
    overlay.presentSheet { _ in EmptyView() }
    #expect(overlay.sheetHasUnsavedChanges == nil)

    overlay.sheetHasUnsavedChanges = { true }
    overlay.dismissSheet()
    #expect(overlay.sheetHasUnsavedChanges == nil)
  }

  @Test func すべて閉じても答えを待っているダイアログは残す() {
    let overlay = AppOverlay()
    overlay.endEditing = {}
    overlay.showMenu(at: .zero, items: [])
    overlay.present { _ in EmptyView() }
    overlay.present(dismissible: false) { _ in EmptyView() }
    overlay.presentSheet { _ in EmptyView() }
    overlay.push { EmptyView() }

    overlay.dismissAll()

    #expect(overlay.menu == nil)
    #expect(overlay.dialogs.map(\.dismissible) == [false])
    #expect(overlay.sheet == nil)
    #expect(overlay.pages.isEmpty)
  }
}

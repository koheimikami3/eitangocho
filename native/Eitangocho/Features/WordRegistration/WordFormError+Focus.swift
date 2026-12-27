#if os(iOS)
  import EitangochoData
  import SwiftUI

  extension WordFormError {
    /// 直す欄へフォーカスを移し、理由を読み上げる。
    /// フォーカスを移すだけでは、スクロールで隠れた欄は見える位置まで戻らないので、`scroll` でも動かす
    /// (欄には `field` を id に付けておく)。
    @MainActor
    func moveFocus(
      word: FocusState<Bool>.Binding, meaning: FocusState<Bool>.Binding, scroll: ScrollViewProxy,
      language: TranslationLanguage
    ) {
      let target = field == .word ? word : meaning
      target.wrappedValue = true
      withAnimation(.easeOut(duration: 0.25)) { scroll.scrollTo(field, anchor: .center) }
      Task {
        // キーボードが出ると見える範囲が狭くなるので、出終わってから位置を合わせ直す。
        try? await Task.sleep(for: .milliseconds(400))
        withAnimation(.easeOut(duration: 0.2)) { scroll.scrollTo(field, anchor: .center) }
        AccessibilityNotification.Announcement(message(language)).post()
      }
    }
  }
#endif

import SwiftUI

/// macOS 版の発音確認ボタン。押すと音声を鳴らす(鳴らせない語は Google 翻訳を別ウィンドウで開く)。
///
/// iOS の MobilePronunciationButton(plain)と同じく、地も縁もないアイコンだけにする(青い丸が並ぶと単語より目立つため)。
/// ホバーで淡い丸を敷き、鳴らしている間は青い丸に白抜き、音声を取っている間はアイコンを薄くする。
///
/// 押したときの処理は環境値 `openPronunciation` で受け取る(ウィンドウを持つのはアプリの側のため)。
/// 自身がクリックを消費するため、カード・行のクリックには伝わらない。
struct PronunciationButton: View {
  let word: String
  /// 押せる範囲(丸)の一辺。
  var size: CGFloat = 28

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px
  @Environment(\.openPronunciation) private var openPronunciation
  @Environment(\.pronunciation) private var pronunciation
  @State private var isHovered = false

  private var isPlaying: Bool { pronunciation?.state == .playing(word) }

  var body: some View {
    SpeakerIcon(size: size * 0.62, color: isPlaying ? .white : colors.accentOnSoft)
      .opacity(pronunciation?.state == .loading(word) ? 0.35 : 1)
      .frame(width: px(size), height: px(size))
      .background(Circle().fill(isPlaying ? colors.accent : isHovered ? colors.accentSoft : .clear))
      .hoverTap($isHovered, in: Circle()) { openPronunciation(word) }
      #if os(macOS)
        .pointerStyle(.link)
      #endif
      // アイコンだけでは用途が読めないため、説明を出す。
      .help(Text(.listenPronunciation))
      .accessibilityElement()
      .accessibilityLabel(Text(.listenPronunciation))
      .accessibilityAddTraits(.isButton)
      .accessibilityAction { openPronunciation(word) }
  }
}

extension EnvironmentValues {
  /// 発音を聞かせる(単語を受け取る)。アプリのルートで差し込む。
  @Entry var openPronunciation: @MainActor (String) -> Void = { _ in }
  /// 発音の再生の状態。ボタンの見た目に使う。
  @Entry var pronunciation: PronunciationController?
}

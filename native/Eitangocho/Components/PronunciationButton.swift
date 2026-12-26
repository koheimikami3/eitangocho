import SwiftUI

/// 発音確認ボタン(Flutter 版の PronunciationButton)。押すと音声を鳴らす
/// (鳴らせない語は Google 翻訳を別ウィンドウで開く)。鳴らしている間は青のベタ、音声を取っている間は中身を薄くする。
///
/// 押したときの処理は環境値 `openPronunciation` で受け取る(ウィンドウを持つのはアプリの側のため)。
/// 自身がクリックを消費するため、カード・行のクリック(編集)には伝わらない。
struct PronunciationButton: View {
  /// 置かれる場所ごとの形。
  enum Variant {
    /// 学習中カードのフッタ。高さ 26 のピル + 「発音」。
    case cardPill
    /// 全単語テーブルの発音列。28×28 の円のアイコンのみ。
    case tableIcon
    /// クイズカードの右上の角。36×36 の円のアイコンのみ(iOS と同じく文字を付けず、主張を抑える)。
    case quizIcon

    /// ピルの高さ / アイコンボタンの一辺。
    var height: CGFloat {
      switch self {
      case .cardPill: 26
      case .tableIcon: 28
      case .quizIcon: 36
      }
    }

    var iconSize: CGFloat {
      switch self {
      case .cardPill: 13
      case .tableIcon: 15
      case .quizIcon: 17
      }
    }

    /// ラベル。アイコンのみの形は nil。
    var label: LocalizedStringResource? {
      switch self {
      case .cardPill: .pronunciationShort
      case .tableIcon, .quizIcon: nil
      }
    }

    var fontSize: CGFloat { self == .cardPill ? 12 : 13 }

    /// アイコンのみは正方形にするため、左右の余白を持たない。
    var horizontalPadding: CGFloat {
      switch self {
      case .cardPill: 10
      case .tableIcon, .quizIcon: 0
      }
    }

    var gap: CGFloat {
      switch self {
      case .cardPill: 5
      case .tableIcon, .quizIcon: 0
      }
    }
  }

  let word: String
  let variant: Variant

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px
  @Environment(\.openPronunciation) private var openPronunciation
  @Environment(\.pronunciation) private var pronunciation
  @State private var isHovered = false

  private var isPlaying: Bool { pronunciation?.state == .playing(word) }
  private var foreground: Color { isPlaying ? .white : colors.accentOnSoft }
  private var background: Color {
    if isPlaying { return colors.accent }
    return isHovered ? colors.accentSoftHover : colors.accentSoft
  }

  var body: some View {
    // すべて丸(ラベル付きはピル、アイコンのみは円。iOS の発音ボタンと形を揃えた)。
    let button = HStack(spacing: px(variant.gap)) {
      SpeakerIcon(size: variant.iconSize, color: foreground)
      if let label = variant.label {
        AppText(label, style: AppTextStyle(size: variant.fontSize, weight: .w600))
          .foregroundStyle(foreground)
      }
    }
    .opacity(pronunciation?.state == .loading(word) ? 0.35 : 1)
    .padding(.horizontal, px(variant.horizontalPadding + 1))
    .frame(width: variant.label == nil ? px(variant.height) : nil, height: px(variant.height))
    .background(Capsule().fill(background))
    .overlay(Capsule().strokeBorder(isHovered ? colors.accentLineHover : colors.accentLine, lineWidth: px(1)))
    .hoverTap($isHovered, in: Capsule()) { openPronunciation(word) }
    #if os(macOS)
      .pointerStyle(.link)
    #endif

    // ラベルが無い形は用途が読めないため、説明を出す。
    if variant.label == nil {
      button.help(Text(.listenPronunciation))
    } else {
      button
    }
  }
}

extension EnvironmentValues {
  /// 発音を聞かせる(単語を受け取る)。アプリのルートで差し込む。
  @Entry var openPronunciation: @MainActor (String) -> Void = { _ in }
  /// 発音の再生の状態。ボタンの見た目に使う。
  @Entry var pronunciation: PronunciationController?
}

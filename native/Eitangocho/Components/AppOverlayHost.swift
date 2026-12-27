import SwiftUI

/// AppOverlay のメニューとダイアログを描く層。シェルの最前面に重ねる。
struct AppOverlayHost: View {
  let overlay: AppOverlay

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
    /// 画面の上下のセーフエリア。ダイアログの層は全面に広げていて中では測れないので、ここで測って下端のシートに渡す。
    @State private var safeArea = EdgeInsets()
    /// 画面の高さ(セーフエリアを含む)。
    @State private var screenHeight: CGFloat = 0
  #endif

  /// ダイアログの後ろに敷く幕の色。
  private var barrier: Color {
    #if os(iOS)
      palette.dialogBarrier
    #else
      colors.barrier
    #endif
  }

  var body: some View {
    ZStack {
      #if os(iOS)
        // シートの上にダイアログを重ねる(編集シートの上に削除の確認を出す)。
        // 押し出した画面は設定のシートの中に描く(MobileSettingsSheet)。
        // シートはキーボードを避ける必要があるので、全面に広げる指定を自分で持つ。
        MobileSheetLayer(overlay: overlay)
      #endif
      ZStack {
        ForEach(overlay.dialogs) { dialog in
          #if os(iOS)
            if dialog.fromBottom {
              // 幕は薄れて、シートは下から出入りするよう、1 つの入れ物にまとめずに並べる。
              barrier
                .contentShape(Rectangle())
                .onTapGesture { if dialog.dismissible { overlay.dismiss(dialog.id) } }
                .accessibilityHidden(true)
                .transition(.opacity)
              dialog.content
                .environment(
                  \.mobileSheetLayout,
                  MobileSheetLayout(
                    availableHeight: screenHeight, bottomSafeArea: safeArea.bottom, topSafeArea: safeArea.top))
                .accessibilityElement(children: .contain)
                .accessibilityHidden(dialog.id != overlay.dialogs.last?.id)
                .accessibilityAction(.escape) { if dialog.dismissible { overlay.dismiss(dialog.id) } }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .transition(.move(edge: .bottom))
            } else {
              centered(dialog)
            }
          #else
            centered(dialog)
          #endif
        }
        if let menu = overlay.menu {
          // メニューの外を押したら閉じる(押したものには届かない。Flutter の showMenu と同じ)。
          Color.clear
            .contentShape(Rectangle())
            .onTapGesture { overlay.closeMenu() }
          MenuPlacement(anchor: menu.anchor, minWidth: menu.minWidth, px: px) {
            PopupMenuBox(items: menu.items) { overlay.closeMenu() }
          }
        }
      }
      .ignoresSafeArea()
      // 下端の全幅に出す(Flutter の SnackBar の既定の fixed)。下から滑り込ませる。
      // 文字は下のセーフエリア(ホームインジケータ)の上に置き、地だけを画面の下端まで伸ばす(Flutter の SnackBar の SafeArea)。
      VStack(spacing: 0) {
        Spacer(minLength: 0)
        if let snackBar = overlay.snackBar {
          SnackBarView(message: snackBar.message)
            .id(snackBar.id)
            .transition(.move(edge: .bottom))
        }
      }
      .ignoresSafeArea(.keyboard)
      .animation(.easeOut(duration: 0.25), value: overlay.snackBar)
    }
    #if os(iOS)
      .onGeometryChange(for: EdgeInsets.self, of: { $0.safeAreaInsets }) { safeArea = $0 }
      .onGeometryChange(for: CGFloat.self, of: { $0.size.height + $0.safeAreaInsets.top + $0.safeAreaInsets.bottom }) {
        screenHeight = $0
      }
    #endif
  }

  /// 中央に出すダイアログと、その後ろの幕。
  private func centered(_ dialog: AppOverlay.Dialog) -> some View {
    ZStack {
      barrier
        .contentShape(Rectangle())
        .onTapGesture { if dialog.dismissible { overlay.dismiss(dialog.id) } }
        .accessibilityHidden(true)
      dialog.content
        .onEscape { if dialog.dismissible { overlay.dismiss(dialog.id) } }
    }
    #if os(iOS)
      // 重ねたときは、いちばん上のダイアログだけを読み上げる。2 本指のスクラブで閉じられるようにもする。
      // contain で区切るのは、外側の accessibilityHidden(false) が、中で隠した飾り(チェックの印など)まで
      // 読み上げの対象に戻してしまうため。
      .accessibilityElement(children: .contain)
      .accessibilityHidden(dialog.id != overlay.dialogs.last?.id)
      .accessibilityAction(.escape) { if dialog.dismissible { overlay.dismiss(dialog.id) } }
    #endif
  }
}

/// スナックバーの帯(Flutter の Material 3 の SnackBar の既定: inverseSurface の地・
/// 本文は bodyMedium・左右 24 と上下 14 の余白・高さ 6 の影・角丸なし)。macOS 26 以降は浮いたガラスのカプセル(glassCapsule)。
private struct SnackBarView: View {
  let message: String

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px

  var body: some View {
    #if os(macOS)
      if #available(macOS 26, *) {
        glassCapsule
      } else {
        bar
      }
    #else
      bar
    #endif
  }

  #if os(macOS)
    /// macOS 26 以降: 下端から少し浮かせた、中央寄せの Liquid Glass のカプセル(ツールバーの部品と同じ素材)。
    /// 全幅の帯だと窓の下端に張り付いて見え、浮いたガラスのサイドバー・ツールバーと揃わないため。
    @available(macOS 26, *)
    private var glassCapsule: some View {
      AppText(message, style: AppTextStyle(size: 14))
        .foregroundStyle(colors.textPrimary)
        .padding(.horizontal, px(20))
        .padding(.vertical, px(12))
        .glassEffect(.regular, in: .capsule)
        .padding(.bottom, px(20))
    }
  #endif

  private var bar: some View {
    AppText(message, style: AppTextStyle(size: 14))
      .foregroundStyle(colors.materialOnInverseSurface)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, px(24))
      .padding(.vertical, px(14))
      .background {
        Rectangle()
          .fill(colors.materialInverseSurface)
          .appShadows(colors.snackBarShadow, in: Rectangle(), scale: px.factor)
          .ignoresSafeArea(edges: .bottom)
      }
  }
}

/// メニューの枠(Flutter の showMenu の Material と、menuPadding 4・角丸 8・枠線)。
private struct PopupMenuBox: View {
  let items: [AppOverlay.MenuItem]
  let close: () -> Void

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px
  @FocusState private var focused: Bool

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: px(8))
    VStack(spacing: 0) {
      ForEach(items) { item in
        if item.isDivider {
          Rectangle().fill(colors.materialOutlineVariant).frame(height: px(1)).padding(.vertical, px(4))
        } else {
          HoverMenuItem(label: item.label, color: item.color, hoverColor: item.hoverColor, checked: item.checked) {
            close()
            item.action()
          }
        }
      }
    }
    .padding(px(4 + 1))
    .modifier(MenuSurface(shape: shape))
    // Esc で閉じる。
    .focusable()
    .focused($focused)
    .focusEffectDisabled()
    .onEscape(perform: close)
    .onAppear { focused = true }
  }
}

/// メニューの箱の地。macOS 26 以降は Liquid Glass(標準のメニューと同じく後ろが透ける)。
/// それより前と iOS は、メニューの地 + 枠線 + 影。
private struct MenuSurface: ViewModifier {
  let shape: RoundedRectangle

  @Environment(\.colors) private var colors
  @Environment(\.uiScale) private var px

  func body(content: Content) -> some View {
    #if os(macOS)
      if #available(macOS 26, *) {
        content.glassEffect(.regular, in: shape)
      } else {
        fallback(content)
      }
    #else
      fallback(content)
    #endif
  }

  private func fallback(_ content: Content) -> some View {
    content
      .background(shape.fill(colors.menuBackground))
      .overlay(shape.strokeBorder(colors.borderAlpha(12), lineWidth: px(1)))
      .appShadows(colors.menuShadow, in: shape, scale: px.factor)
  }
}

/// メニューを anchor に置き、ウィンドウからはみ出すなら内側へ寄せる
/// (Flutter の _PopupMenuRouteLayout と同じく、ウィンドウの端から 8 空ける)。
/// 幅は中身の幅を 56 刻みに切り上げ、minWidth を下限にする(Flutter の IntrinsicWidth(stepWidth: 56)
/// と constraints の minWidth)。
private struct MenuPlacement: Layout {
  let anchor: CGPoint
  let minWidth: CGFloat
  let px: UIScale

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    proposal.replacingUnspecifiedDimensions()
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    guard let menu = subviews.first else { return }
    let step = px(56)
    let intrinsic = menu.sizeThatFits(.unspecified).width
    let width = max(px(minWidth), (intrinsic / step).rounded(.up) * step)
    let size = menu.sizeThatFits(ProposedViewSize(width: width, height: nil))
    let margin = px(8)
    let x = min(max(anchor.x, bounds.minX + margin), bounds.maxX - size.width - margin)
    let y = min(max(anchor.y, bounds.minY + margin), bounds.maxY - size.height - margin)
    menu.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(width: width, height: size.height))
  }
}

/// ダイアログの面(Flutter の Dialog: 面の色・影なし・最小幅 280・画面の縁から 40 / 24 空ける)。
///
/// 幅は、macOS では中身ごとに決める。iOS ではどのダイアログも同じ幅にするため、ここで決める
/// (中身では幅を指定しない)。画面の左右を 20 だけ空けて広く使い、大きい画面で間延びしないよう 400 で止める。
struct AppDialogSurface<Content: View>: View {
  var cornerRadius: CGFloat
  /// 画面の上下の縁から空ける量(Flutter の Dialog の insetPadding の上下。既定は 24)。
  var verticalInset: CGFloat = 24
  @ViewBuilder let content: () -> Content

  #if os(iOS)
    private let horizontalInset: CGFloat = 20
    private let maxWidth: CGFloat? = 400
  #else
    private let horizontalInset: CGFloat = 40
    private let maxWidth: CGFloat? = nil
  #endif

  @Environment(\.uiScale) private var px
  #if os(iOS)
    @Environment(\.palette) private var palette
    private var surface: Color { palette.dialogSurface }
    private var outline: Color { palette.overlayOutline }
  #else
    @Environment(\.colors) private var colors
    private var surface: Color { colors.dialogSurface }
    private var outline: Color { colors.overlayOutline }
  #endif

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: px(cornerRadius))
    content()
      .frame(minWidth: px(280), maxWidth: maxWidth.map { px($0) })
      .background(shape.fill(surface))
      .clipShape(shape)
      .overlay { shape.strokeBorder(outline, lineWidth: 0.5).allowsHitTesting(false) }
      // ダイアログの中のクリックで幕(外側)の閉じる処理が走らないようにする。
      .contentShape(Rectangle())
      .onTapGesture {}
      .padding(.horizontal, px(horizontalInset))
      .padding(.vertical, px(verticalInset))
  }
}

extension View {
  /// Esc で閉じる(macOS の exit command。iOS には無いので何もしない)。
  @ViewBuilder
  fileprivate func onEscape(perform action: @escaping () -> Void) -> some View {
    #if os(macOS)
      onExitCommand(perform: action)
    #else
      self
    #endif
  }
}

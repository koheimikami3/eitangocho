import EitangochoData
import Foundation
import SwiftUI
import Testing

@testable import Eitangocho

/// Flutter 版の test/constants/app_palette_test.dart のうち、macOS の配色のコントラストを移したもの。
struct AppColorsTests {
  @Test(arguments: [AppColors.light, AppColors.dark])
  func 結果の忘れていたの数字はカード地に対して4_5対1以上ある(colors: AppColors) {
    #expect(ColorContrast.ratio(colors.forgot, colors.surface, colors.surface) >= 4.5)
  }

  /// テーマカラーごとのライト / ダーク(2.18.0 から macOS もテーマカラーを選べる)。
  nonisolated private static let themed = ThemeColor.allCases.flatMap { theme in
    [AppColors(isDark: false, theme: theme), AppColors(isDark: true, theme: theme)]
  }

  @Test(arguments: themed)
  func 発音ボタンの文字とアイコンは淡い地に対して4_5対1以上ある(colors: AppColors) {
    // ラベルは 12〜13px で「大きい文字」の 3:1 基準は使えないため 4.5:1 を要求する。
    #expect(ColorContrast.ratio(colors.accentOnSoft, colors.accentSoft, colors.surface) >= 4.5)
    // hover は地が濃くなるぶんコントラストが下がる。ここも割らない。
    #expect(ColorContrast.ratio(colors.accentOnSoft, colors.accentSoftHover, colors.surface) >= 4.5)
  }

  @Test(arguments: themed)
  func カード地に直接載るアクセントの文字は4_5対1以上ある(colors: AppColors) {
    #expect(ColorContrast.ratio(colors.accentOnSoft, colors.surface, colors.surface) >= 4.5)
  }

  @Test(arguments: [false, true])
  func ブルーのアクセント系の値(isDark: Bool) {
    let colors = AppColors(isDark: isDark, theme: .blue)
    let expected: [(Color, UInt32)] = [
      (colors.accent, 0xFF4A_98E3),
      (colors.accentSoft, isDark ? 0x384A_98E3 : 0x1A4A_98E3),
      (colors.accentSoftHover, isDark ? 0x524A_98E3 : 0x334A_98E3),
      (colors.accentLine, isDark ? 0x737E_C2FF : 0x614A_98E3),
      (colors.accentLineHover, isDark ? 0xA67E_C2FF : 0x994A_98E3),
      (colors.accentOnSoft, isDark ? 0xFF7E_C2FF : 0xFF17_6AB4),
      (colors.buttonGradient[0], isDark ? 0xFF4C_99E3 : 0xFF55_9EE5),
      (colors.buttonGradient[1], isDark ? 0xFF3F_8FDC : 0xFF47_96E2),
      (colors.buttonGradientHover[0], 0xFF47_96E2),
    ]
    for (color, argb) in expected {
      #expect(color == Color(argb: argb), "\(String(argb, radix: 16))")
    }
  }

  @Test func 代表の色の値() {
    let accent = ColorContrast.RGBA(AppColors.light.accent)
    #expect(Int((accent.r * 255).rounded()) == 0x4A)
    #expect(Int((accent.g * 255).rounded()) == 0x98)
    #expect(Int((accent.b * 255).rounded()) == 0xE3)
    let menu = ColorContrast.RGBA(AppColors.dark.menuBackground)
    #expect(abs(menu.a - 0.98) < 0.001)
  }
}

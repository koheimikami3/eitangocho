import Foundation

/// Pro 版の案内の一覧に並べる、今使える機能(iOS の MobileProOffer・macOS の ProOffer で共通)。
/// 機能を足したら、ここに 1 つ増やす。
enum ProFeature: CaseIterable {
  /// 広告の非表示。macOS には広告が無いので出さない。
  case noAds
  case themeColors
  /// クイズの入口のグループ(ブックマーク)・すべて・30 問以上(2.18.0)。
  case quizOptions
  /// グループの作成(3.5.0)。
  case groups

  var label: LocalizedStringResource {
    switch self {
    case .noAds: .proFeatureNoAds
    case .themeColors: .proFeatureThemeColors(ThemeColor.allCases.count)
    case .quizOptions: .proFeatureQuizOptions
    case .groups: .proFeatureGroups
    }
  }

  /// 一覧に並べる順。`first` を渡すと、その機能を先頭にする。
  static func list(first: ProFeature? = nil) -> [ProFeature] {
    #if os(macOS)
      let features = allCases.filter { $0 != .noAds }
    #else
      let features = allCases
    #endif
    guard let first else { return features }
    return [first] + features.filter { $0 != first }
  }
}

/// Pro 版の案内の一番上で説明する、鍵を押した機能。
///
/// 一覧だけだと、押したものがどの行のことか・買うと何ができるかが分からないまま閉じられるため、
/// 押した機能を見出しと 1 行の説明で先に伝える(3.6.0)。設定の Pro の欄と、登録が増えた人への案内には出さない
/// (何かを押して開いたものではないため)。
enum ProHighlight: Equatable {
  case quiz(QuizLockedOption)
  case themeColor
  case group

  var feature: ProFeature {
    switch self {
    case .quiz: .quizOptions
    case .themeColor: .themeColors
    case .group: .groups
    }
  }

  var title: LocalizedStringResource {
    switch self {
    case .quiz(.countThirty): .proHighlightCount(QuizQuestionCount.thirty.limit)
    case .quiz(.countFifty): .proHighlightCount(QuizQuestionCount.fifty.limit)
    case .quiz(.countAll): .proHighlightCountAll
    case .quiz(.sourceAll): .proHighlightSourceAll
    case .quiz(.sourceGroup): .proHighlightSourceGroup
    case .themeColor: .proHighlightThemeColor
    case .group: .proHighlightGroup
    }
  }

  var detail: LocalizedStringResource {
    switch self {
    // 登録が少ない人もいるので、必ずその数が出るとは言わず「最大」と書く。
    case .quiz(.countThirty): .proHighlightCountDetail(QuizQuestionCount.thirty.limit)
    case .quiz(.countFifty): .proHighlightCountDetail(QuizQuestionCount.fifty.limit)
    case .quiz(.countAll): .proHighlightCountAllDetail(QuizQuestionCount.all.limit)
    case .quiz(.sourceAll): .proHighlightSourceAllDetail
    case .quiz(.sourceGroup): .proHighlightSourceGroupDetail
    case .themeColor: .proHighlightThemeColorDetail(ThemeColor.allCases.count)
    case .group: .proHighlightGroupDetail
    }
  }
}

#if os(iOS)
  import EitangochoWordInfo
  import SwiftUI

  /// iOS 版の単語セットのシート。レベル(CEFR)を選ぶと、よく使う順に次の語を学習中に足して閉じる。
  ///
  /// 0 語の画面(学習中が 0 語・クイズの登録が 0 語)からだけ開く。行は設定と同じ角丸のカードに並べるので、
  /// 地は設定のシートと同じ薄いグレーにする(シートの面の白のままだとカードが溶ける)。
  struct MobileWordSetSheet: View {
    let model: WordSetModel
    let dismiss: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
      MobileSheet(
        title: String(localized: .wordSetTitle), leftLabel: String(localized: .close), onLeft: dismiss,
        scrollableBody: false, headerBackground: palette.background
      ) {
        ScrollView {
          VStack(alignment: .leading, spacing: 8) {
            MobileSettingsSection(title: nil) {
              ForEach(WordSetLevel.allCases, id: \.self) { level in
                MobileWordSetRow(label: String(localized: level.label), remaining: model.remaining[level]) {
                  add(level)
                }
              }
            }
            MobileSettingsCaption(text: String(localized: .wordSetCaption(WordSetModel.batchSize)))
          }
          .padding(EdgeInsets(top: 14, leading: 18, bottom: 40, trailing: 18))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
      }
      .task { await model.load() }
    }

    private func add(_ level: WordSetLevel) {
      Task {
        // 足せたら閉じ、学習中の一覧で足した語を見せる。足せなかった(書き込みの失敗)ときは開いたままにする。
        if await model.add(level) > 0 { dismiss() }
      }
    }
  }
#endif

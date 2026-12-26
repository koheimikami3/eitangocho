#if os(iOS)
  import SwiftUI

  /// iOS 版の「発音」の画面(声と速さ。設定から押して進む)。
  struct PronunciationViewMobile: View {
    let settings: SettingsStore

    var body: some View {
      MobileSettingsSubpage(title: String(localized: .sectionPronunciation)) {
        MobileSettingsSection(title: String(localized: .pronunciationVoice)) {
          ForEach(PronunciationVoice.allCases, id: \.self) { voice in
            MobileSettingsRadioRow(
              label: String(localized: voice.label), selected: settings.pronunciationVoice == voice
            ) { settings.setPronunciationVoice(voice) }
          }
        }
        // 速さは音声を鳴らすときだけ効くので、Google 翻訳を選んでいる間は出さない。
        if settings.pronunciationVoice.audioFolder != nil {
          MobileSettingsCaption(text: String(localized: .pronunciationCaption))
          MobileSettingsSection(title: String(localized: .pronunciationSpeed)) {
            ForEach(PronunciationSpeed.allCases, id: \.self) { speed in
              MobileSettingsRadioRow(
                label: String(localized: speed.label), selected: settings.pronunciationSpeed == speed
              ) { settings.setPronunciationSpeed(speed) }
            }
          }
          .padding(.top, 14)
        }
      }
    }
  }
#endif

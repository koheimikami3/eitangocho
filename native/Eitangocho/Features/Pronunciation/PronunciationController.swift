import Foundation
import Observation

/// 発音ボタンを押したときの動き。音声があれば鳴らし、鳴らせなければ Google 翻訳を開く。
@Observable
final class PronunciationController {
  enum State: Equatable {
    case idle
    /// 音声を取っている(押された単語)。
    case loading(String)
    /// 鳴らしている(押された単語)。
    case playing(String)
  }

  private(set) var state: State = .idle

  @ObservationIgnored private let store: PronunciationAudioStore
  @ObservationIgnored private let player: any PronunciationPlaying
  /// 取れるのを待つ長さ。過ぎたら Google 翻訳を開く(裏の取得は続き、次に押したときに鳴る)。
  @ObservationIgnored private let timeout: Duration
  /// 押した順の番号。後から別の語を押したら、前の語の取得が終わっても鳴らさない。
  @ObservationIgnored private var request = 0

  init(store: PronunciationAudioStore, player: any PronunciationPlaying, timeout: Duration = .seconds(3)) {
    self.store = store
    self.player = player
    self.timeout = timeout
  }

  /// ボタンが押された。`openGoogle` は Google 翻訳を開く処理、`log` はどう聞かせたかの記録。
  /// 同じ語の取得中・再生中にもう一度押したら止める。
  func tap(
    _ word: String, voice: PronunciationVoice, speed: PronunciationSpeed,
    openGoogle: @escaping () -> Void, log: @escaping (PronunciationMethod) -> Void
  ) {
    let wasActive = state == .loading(word) || state == .playing(word)
    cancel()
    if wasActive { return }

    guard let folder = voice.audioFolder else {
      log(.google)
      openGoogle()
      return
    }
    let fallBack = { (method: PronunciationMethod) in
      log(method)
      openGoogle()
    }
    let play = { (url: URL) in
      do {
        try self.player.play(url, rate: speed.rate) { [weak self] in self?.state = .idle }
        self.state = .playing(word)
        log(voice == .male ? .audioMale : .audioFemale)
      } catch {
        self.state = .idle
        fallBack(.googleFetchFailed)
      }
    }
    if let url = store.saved(word, folder: folder) {
      play(url)
      return
    }

    state = .loading(word)
    let id = request
    // 取得は途中で止めない(時間切れになっても保存まで進め、次に押したときにすぐ鳴らす)。
    Task {
      let outcome = try? await store.audio(for: word, folder: folder)
      guard id == request else { return }
      request += 1
      state = .idle
      switch outcome {
      case .ready(let url): play(url)
      case .notInDictionary: fallBack(.googleNotInDictionary)
      case nil: fallBack(.googleFetchFailed)
      }
    }
    Task {
      try? await Task.sleep(for: timeout)
      guard id == request else { return }
      request += 1
      state = .idle
      fallBack(.googleFetchFailed)
    }
  }

  private func cancel() {
    request += 1
    player.stop()
    state = .idle
  }
}

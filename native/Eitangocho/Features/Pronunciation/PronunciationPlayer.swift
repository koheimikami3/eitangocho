import AVFoundation

/// 音声ファイルを鳴らす(テストで差し替える)。
protocol PronunciationPlaying: AnyObject {
  /// `rate` 倍の速さで鳴らす。鳴り終わったら `onFinish` を呼ぶ(`stop` で止めたときは呼ばない)。
  func play(_ url: URL, rate: Float, onFinish: @escaping () -> Void) throws
  func stop()
}

/// AVAudioPlayer による実体。速さを変えても声の高さは変わらない。
final class PronunciationPlayer: NSObject, PronunciationPlaying {
  enum PlaybackError: Error {
    case cannotPlay
  }

  private var player: AVAudioPlayer?
  private var onFinish: (() -> Void)?

  func play(_ url: URL, rate: Float, onFinish: @escaping () -> Void) throws {
    stop()
    let player = try AVAudioPlayer(contentsOf: url)
    player.enableRate = true
    player.rate = rate
    player.delegate = self
    #if os(iOS)
      // 発音は音を聞くために押すものなので、消音スイッチが入っていても鳴らす。ほかのアプリの音は止めずに下げる。
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
      try session.setActive(true)
    #endif
    guard player.play() else {
      deactivateSession()
      throw PlaybackError.cannotPlay
    }
    self.player = player
    self.onFinish = onFinish
  }

  func stop() {
    guard let player else { return }
    player.delegate = nil
    player.stop()
    self.player = nil
    onFinish = nil
    deactivateSession()
  }

  private func finished(_ id: ObjectIdentifier) {
    // 終わりの知らせが届く前に次の音声を鳴らしていたら、古い方の知らせは捨てる。
    guard let player, ObjectIdentifier(player) == id else { return }
    let onFinish = onFinish
    stop()
    onFinish?()
  }

  /// 下げていたほかのアプリの音を戻す。
  private func deactivateSession() {
    #if os(iOS)
      try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    #endif
  }
}

extension PronunciationPlayer: AVAudioPlayerDelegate {
  nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    let id = ObjectIdentifier(player)
    Task { @MainActor in self.finished(id) }
  }

  nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {
    let id = ObjectIdentifier(player)
    Task { @MainActor in self.finished(id) }
  }
}

import Foundation
import Testing

@testable import Eitangocho

/// 発音の音声の取得・保存と、ボタンを押したときの振り分け。
@MainActor
final class PronunciationTests {
  /// 取得の呼び出しを記録し、決めた応答を返す。
  private actor Server {
    private(set) var urls: [URL] = []
    var response: Result<(Data, Int), URLError> = .success((Data([0xFF, 0xF3, 0x44, 0xC4]), 200))
    var delay: Duration = .zero

    func set(_ response: Result<(Data, Int), URLError>) { self.response = response }
    func set(delay: Duration) { self.delay = delay }

    func get(_ url: URL) async throws -> (Data, Int) {
      urls.append(url)
      if delay > .zero { try await Task.sleep(for: delay) }
      return try response.get()
    }
  }

  private final class FakePlayer: PronunciationPlaying {
    var played: [(url: URL, rate: Float)] = []
    var stops = 0
    var onFinish: (() -> Void)?

    func play(_ url: URL, rate: Float, onFinish: @escaping () -> Void) throws {
      played.append((url, rate))
      self.onFinish = onFinish
    }
    func stop() { stops += 1 }
  }

  private let directory = FileManager.default.temporaryDirectory.appending(path: "PronunciationTests-\(UUID().uuidString)")
  private let server = Server()
  private let player = FakePlayer()
  private var methods: [PronunciationMethod] = []
  private var googleOpened = 0

  deinit { try? FileManager.default.removeItem(at: directory) }

  /// 辞書には apple と polish だけがあることにする。
  private func makeStore(version: String = "1") -> PronunciationAudioStore {
    PronunciationAudioStore(
      directory: directory, baseURL: URL(string: "https://example.test")!, appVersion: version,
      headword: { word in ["apple", "polish"].first { $0 == word.lowercased() } },
      download: { [server] in try await server.get($0) })
  }

  private func tap(
    _ controller: PronunciationController, _ word: String, voice: PronunciationVoice = .female,
    speed: PronunciationSpeed = .normal
  ) {
    controller.tap(
      word, voice: voice, speed: speed, openGoogle: { self.googleOpened += 1 }, log: { self.methods.append($0) })
  }

  private func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<500 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
    #expect(condition())
  }

  // MARK: - 保存

  /// 期待値は tool/pronunciation/common.py の audio_path で作った。
  @Test func ファイル名は生成ツールと同じになる() {
    #expect(PronunciationAudioStore.fileName("polish") == "8a741eb9c8922e9e08fc1b0538535461c44d22bd48e1ed6bd7424f3fe7d78745.mp3")
    #expect(PronunciationAudioStore.fileName("Polish") == "770341d6e89e04e8bb79afe2847b082492c9750dbe8f43725bbc5ee4afbffab5.mp3")
    #expect(PronunciationAudioStore.fileName("café") == "850f7dc43910ff890f8879c0ed26fe697c93a067ad93a7d50f466a7028a9bf4e.mp3")
  }

  @Test func 見出しの音声を一度だけ取って登録の表記で保存する() async throws {
    let store = makeStore()
    let first = try await store.audio(for: "Apple", folder: "female")
    let second = try await store.audio(for: "Apple", folder: "female")
    let saved = try #require(store.saved("Apple", folder: "female"))
    #expect(first == .ready(saved))
    #expect(second == .ready(saved))
    #expect(store.saved("Apple", folder: "male") == nil)
    #expect(await server.urls == [store.remoteURL(headword: "apple", folder: "female")])
  }

  @Test func 音声でない応答は保存しない() async {
    let store = makeStore()
    for response in [(Data("<html>".utf8), 200), (Data([0xFF, 0xF3, 0x44]), 404)] {
      await server.set(.success(response))
      await #expect(throws: PronunciationAudioStore.DownloadError.self) {
        try await store.audio(for: "apple", folder: "female")
      }
    }
    #expect(store.saved("apple", folder: "female") == nil)
  }

  @Test func 辞書に無い語は覚えて版が上がったら調べ直す() async throws {
    #expect(try await makeStore().audio(for: "zzz", folder: "female") == .notInDictionary)
    #expect(await makeStore().missing(["zzz", "apple"], folder: "female") == ["apple"])
    #expect(await makeStore(version: "2").missing(["zzz", "apple"], folder: "female") == ["zzz", "apple"])
    #expect(await server.urls.isEmpty)
  }

  // MARK: - 裏の取得

  @Test func 足りない語だけを取り声を変えたら取り直す() async throws {
    let store = makeStore()
    _ = try await store.audio(for: "apple", folder: "female")
    let prefetcher = PronunciationPrefetcher(store: store)
    prefetcher.update(words: ["apple", "polish", "zzz"], folder: "female")
    await prefetcher.waitUntilIdle()
    #expect(await server.urls.count == 2)
    prefetcher.update(words: ["apple", "polish", "zzz"], folder: "male")
    await prefetcher.waitUntilIdle()
    #expect(await server.urls.count == 4)
    #expect(store.saved("polish", folder: "male") != nil)
    prefetcher.update(words: ["apple", "polish", "zzz"], folder: nil)
    await prefetcher.waitUntilIdle()
    #expect(await server.urls.count == 4)
  }

  @Test func オフラインで取れなかった語をやり直す() async {
    let store = makeStore()
    await server.set(.failure(URLError(.notConnectedToInternet)))
    let prefetcher = PronunciationPrefetcher(store: store)
    prefetcher.update(words: ["apple"], folder: "female")
    await prefetcher.waitUntilIdle()
    #expect(store.saved("apple", folder: "female") == nil)
    await server.set(.success((Data([0xFF, 0xF3, 0x44, 0xC4]), 200)))
    prefetcher.retry()
    await prefetcher.waitUntilIdle()
    #expect(store.saved("apple", folder: "female") != nil)
  }

  // MARK: - ボタン

  @Test func 保存済みならすぐ鳴らし終わったら戻る() async throws {
    let store = makeStore()
    _ = try await store.audio(for: "apple", folder: "male")
    let controller = PronunciationController(store: store, player: player)
    tap(controller, "apple", voice: .male, speed: .slow)
    #expect(controller.state == .playing("apple"))
    #expect(player.played.map(\.rate) == [0.75])
    #expect(methods == [.audioMale])
    player.onFinish?()
    #expect(controller.state == .idle)
  }

  @Test func 再生中にもう一度押すと止まる() async throws {
    let store = makeStore()
    _ = try await store.audio(for: "apple", folder: "female")
    let controller = PronunciationController(store: store, player: player)
    tap(controller, "apple")
    tap(controller, "apple")
    #expect(controller.state == .idle)
    #expect(player.played.count == 1)
    #expect(player.stops == 2)
    #expect(methods == [.audioFemale])
  }

  @Test func 未保存なら取ってから鳴らす() async throws {
    let controller = PronunciationController(store: makeStore(), player: player)
    tap(controller, "apple")
    #expect(controller.state == .loading("apple"))
    try await waitUntil { controller.state == .playing("apple") }
    #expect(googleOpened == 0)
  }

  @Test func 鳴らせないときはGoogle翻訳を開き理由を分けて送る() async throws {
    let controller = PronunciationController(store: makeStore(), player: player)
    tap(controller, "apple", voice: .google)
    #expect(methods == [.google])
    tap(controller, "zzz")
    try await waitUntil { self.googleOpened == 2 }
    await server.set(.failure(URLError(.notConnectedToInternet)))
    tap(controller, "apple")
    try await waitUntil { self.googleOpened == 3 }
    #expect(methods == [.google, .googleNotInDictionary, .googleFetchFailed])
    #expect(player.played.isEmpty)
  }

  @Test func 時間切れならGoogle翻訳を開き取得は続ける() async throws {
    let store = makeStore()
    await server.set(delay: .milliseconds(300))
    let controller = PronunciationController(store: store, player: player, timeout: .milliseconds(50))
    tap(controller, "apple")
    try await waitUntil { self.googleOpened == 1 }
    try await waitUntil { store.saved("apple", folder: "female") != nil }
    #expect(methods == [.googleFetchFailed])
    #expect(player.played.isEmpty)
  }

  @Test func 取得中に別の語を押したら後の語だけを鳴らす() async throws {
    let store = makeStore()
    await server.set(delay: .milliseconds(100))
    let controller = PronunciationController(store: store, player: player)
    tap(controller, "apple")
    tap(controller, "polish")
    try await waitUntil { controller.state == .playing("polish") }
    try await waitUntil { store.saved("apple", folder: "female") != nil }
    #expect(player.played.count == 1)
    #expect(googleOpened == 0)
  }
}

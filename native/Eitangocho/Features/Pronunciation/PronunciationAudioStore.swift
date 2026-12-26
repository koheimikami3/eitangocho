import CryptoKit
import EitangochoWordInfo
import Foundation
import OSLog

/// 発音の音声(事前に作った MP3)を配信元から取り、端末に保存する。
///
/// 音声があるのは同梱の事前生成辞書の見出しだけ(tool/pronunciation で作る)。
/// 端末のファイルは登録した表記で名前を付け、辞書を引かずに有無が分かるようにする
/// (辞書は約 17 MB あり、保存済みの音声を鳴らすためだけに読み込みたくないため)。
actor PronunciationAudioStore {
  enum Outcome: Equatable, Sendable {
    /// 端末にある(今取ったものを含む)。
    case ready(URL)
    /// 辞書に無く、音声を作っていない語。
    case notInDictionary
  }

  enum DownloadError: Error {
    /// 音声ではない応答(404、配信が止まっているときの案内のページなど)。
    case invalidResponse(Int)
  }

  /// URL の中身と HTTP の状態を返す(テストで差し替える)。
  typealias Download = @Sendable (URL) async throws -> (Data, Int)

  /// 配信元。課金の無い専用の Firebase プロジェクトに置く(docs/design.md「発音の音声」)。
  static let defaultBaseURL = URL(string: "https://eitangocho-audio.web.app")!
  /// 配信パスの版(tool/pronunciation/common.py の PATH_VERSION と合わせる)。
  private static let pathVersion = "v1"

  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "pronunciation")

  private let directory: URL
  private let baseURL: URL
  private let appVersion: String
  private let headword: @Sendable (String) async -> String?
  private let download: Download
  /// 取得中のもの。登録直後の裏の取得とボタンの取得が重なっても 1 回で済ませる。
  private var inFlight: [URL: Task<Outcome, any Error>] = [:]
  /// 辞書に無いと分かった語。
  private var misses: Misses?

  /// 辞書は版が上がると語が増えるので、アプリの版と一緒に持ち、版が変わったら調べ直す。
  private struct Misses: Codable {
    var appVersion: String
    var words: Set<String>
  }

  init(
    directory: URL, baseURL: URL = PronunciationAudioStore.defaultBaseURL, appVersion: String,
    headword: @escaping @Sendable (String) async -> String?, download: @escaping Download
  ) {
    self.directory = directory
    self.baseURL = baseURL
    self.appVersion = appVersion
    self.headword = headword
    self.download = download
  }

  /// アプリで使う保存先。消えると取り直しになるのでキャッシュには置かず、バックアップからは外す。
  static var defaultDirectory: URL {
    URL.applicationSupportDirectory.appending(path: "pronunciation", directoryHint: .isDirectory)
  }

  /// 見出しのファイル名。配信側(tool/pronunciation/common.py の audio_path)と同じ決まり。
  nonisolated static func fileName(_ word: String) -> String {
    SHA256.hash(data: Data(word.utf8)).map { String(format: "%02x", $0) }.joined() + ".mp3"
  }

  /// 配信元の URL。`folder` は声ごとのフォルダ(PronunciationVoice.audioFolder)。
  nonisolated func remoteURL(headword: String, folder: String) -> URL {
    baseURL.appending(path: "\(Self.pathVersion)/\(folder)/\(Self.fileName(headword))")
  }

  /// 保存済みの音声。押したらすぐ鳴らせるよう、待たずに調べられる形にする。
  nonisolated func saved(_ word: String, folder: String) -> URL? {
    let url = localURL(word, folder: folder)
    return FileManager.default.fileExists(atPath: url.path) ? url : nil
  }

  private nonisolated func localURL(_ word: String, folder: String) -> URL {
    directory.appending(path: "\(Self.pathVersion)/\(folder)/\(Self.fileName(word))")
  }

  /// まだ取っていない語(辞書に無いと分かっている語を除く)。
  func missing(_ words: [String], folder: String) -> [String] {
    let known = loadedMisses().words
    return words.filter { !known.contains($0) && saved($0, folder: folder) == nil }
  }

  /// 保存済みならそれを、無ければ取得して返す。
  func audio(for word: String, folder: String) async throws -> Outcome {
    let destination = localURL(word, folder: folder)
    if saved(word, folder: folder) != nil { return .ready(destination) }
    if loadedMisses().words.contains(word) { return .notInDictionary }
    if let task = inFlight[destination] { return try await task.value }
    let task = Task { try await fetch(word, folder: folder, to: destination) }
    inFlight[destination] = task
    defer { inFlight[destination] = nil }
    return try await task.value
  }

  private func fetch(_ word: String, folder: String, to destination: URL) async throws -> Outcome {
    guard let headword = await headword(word) else {
      remember(miss: word)
      return .notInDictionary
    }
    let (data, status) = try await download(remoteURL(headword: headword, folder: folder))
    guard status == 200, Self.isMP3(data) else { throw DownloadError.invalidResponse(status) }
    try prepareDirectory(destination.deletingLastPathComponent())
    try data.write(to: destination, options: .atomic)
    return .ready(destination)
  }

  /// MP3 の先頭(ID3 タグかフレームの同期)か。壊れた応答を保存すると、ずっと鳴らなくなるので確かめる。
  static func isMP3(_ data: Data) -> Bool {
    let head = [UInt8](data.prefix(3))
    guard head.count == 3 else { return false }
    return head == [0x49, 0x44, 0x33] || (head[0] == 0xFF && head[1] & 0xE0 == 0xE0)
  }

  private func prepareDirectory(_ folder: URL) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var root = directory
    var values = URLResourceValues()
    // いつでも取り直せるので、利用者のバックアップの容量を使わない。
    values.isExcludedFromBackup = true
    try root.setResourceValues(values)
  }

  // MARK: - 辞書に無い語の記録

  private var missesURL: URL { directory.appending(path: "misses.json") }

  private func loadedMisses() -> Misses {
    if let misses { return misses }
    let stored = (try? Data(contentsOf: missesURL)).flatMap { try? JSONDecoder().decode(Misses.self, from: $0) }
    let loaded = stored?.appVersion == appVersion ? stored! : Misses(appVersion: appVersion, words: [])
    misses = loaded
    return loaded
  }

  private func remember(miss word: String) {
    var updated = loadedMisses()
    updated.words.insert(word)
    misses = updated
    do {
      try prepareDirectory(directory)
      try JSONEncoder().encode(updated).write(to: missesURL, options: .atomic)
    } catch {
      // 書けなくても次の起動で調べ直すだけなので、続ける。
      Self.logger.error("辞書に無い語を記録できない: \(String(describing: error), privacy: .public)")
    }
  }
}

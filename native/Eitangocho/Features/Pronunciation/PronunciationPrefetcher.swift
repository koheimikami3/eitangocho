import Foundation
import SwiftUI

/// 登録した単語の音声を、押される前に裏で取っておく。
///
/// 登録の処理に組み込まず単語の一覧の変化を見るのは、登録・単語セット・同期・読み込み・見出しの編集の
/// どれで増えた語も 1 か所で拾うため。更新前から登録してある語もここで補う。
final class PronunciationPrefetcher {
  /// 同時に取る数。登録直後の操作の通信を邪魔しないよう少なくする。
  private static let concurrency = 4

  private let store: PronunciationAudioStore
  private var task: Task<Void, Never>?
  private var words: [String] = []
  private var folder: String?

  init(store: PronunciationAudioStore) {
    self.store = store
  }

  /// 単語か声が変わった。`words` は取る順(新しい順)。声が Google 翻訳(`folder` が nil)なら何も取らない。
  func update(words: [String], folder: String?) {
    self.words = words
    self.folder = folder
    restart()
  }

  /// 取れなかった分をやり直す(アプリに戻ったとき。オフラインで登録した語を補う)。
  func retry() {
    restart()
  }

  /// 進んでいる取得が終わるのを待つ(テスト用)。
  func waitUntilIdle() async {
    await task?.value
  }

  private func restart() {
    task?.cancel()
    guard let folder, !words.isEmpty else {
      task = nil
      return
    }
    let words = words
    task = Task(priority: .utility) { [store] in
      let missing = await store.missing(words, folder: folder)
      await withTaskGroup(of: Bool.self) { group in
        var remaining = missing.makeIterator()
        func addNext() {
          guard let word = remaining.next() else { return }
          group.addTask { await Self.fetch(word, folder: folder, store: store) }
        }
        for _ in 0..<Self.concurrency { addNext() }
        for await canContinue in group {
          // 通信できない・配信が止まっているなら残りも失敗するので、そこで止める(次にアプリに戻ったときにやり直す)。
          guard canContinue, !Task.isCancelled else { break }
          addNext()
        }
      }
    }
  }

  /// 1 語を取る。残りの語も取れない見込みの失敗なら false(404 はその語だけの問題なので続ける)。
  private nonisolated static func fetch(
    _ word: String, folder: String, store: PronunciationAudioStore
  ) async -> Bool {
    do {
      _ = try await store.audio(for: word, folder: folder)
      return true
    } catch PronunciationAudioStore.DownloadError.invalidResponse(404) {
      return true
    } catch {
      return false
    }
  }
}

/// 単語の一覧と声の変化を拾って `PronunciationPrefetcher` に渡す(起動に成功した後の画面に付ける)。
struct PronunciationPrefetching: ViewModifier {
  let prefetcher: PronunciationPrefetcher
  let words: WordStore
  let settings: SettingsStore

  private struct Trigger: Equatable {
    let words: [String]
    let folder: String?
  }

  func body(content: Content) -> some View {
    content.onChange(
      of: Trigger(words: words.words.map(\.word), folder: settings.pronunciationVoice.audioFolder), initial: true
    ) { _, trigger in
      prefetcher.update(words: trigger.words, folder: trigger.folder)
    }
  }
}

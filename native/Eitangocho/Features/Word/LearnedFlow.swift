import EitangochoData
import SwiftUI

/// 学習中のカードの「覚えた」から「元に戻す」までの状態と手順(iOS・macOS 共通)。払う動きの見た目は画面の側が付ける。
@Observable
final class LearnedFlow {
  /// 直前に「覚えた」にした単語。同じ単語を続けて「覚えた」にしても出し直せるよう、回ごとに id を分ける。
  struct Undoable: Equatable {
    let id = UUID()
    let word: Word
  }

  /// 「覚えた」を押してから一覧から消えるまでのカード(チェックを付けて見せる)。
  private(set) var checkedIDs: Set<Int64> = []
  /// 払っている最中のカード。
  private(set) var flyingIDs: Set<Int64> = []
  /// 学習済みにしたが、払う動きが終わるまで一覧に残しておくカード(WordListing.filteredLearning に渡す)。
  private(set) var heldIDs: Set<Int64> = []
  /// 「元に戻す」を出している間だけ持つ。
  private(set) var undoable: Undoable?

  @ObservationIgnored private let undoDuration: (_ voiceOver: Bool) -> Duration

  /// `undoDuration` はテストで短くするために差し替えられるようにしている。
  init(undoDuration: @escaping (_ voiceOver: Bool) -> Duration = { LearnedFlow.defaultUndoDuration(voiceOver: $0) }) {
    self.undoDuration = undoDuration
  }

  /// 「元に戻す」を出しておく時間。VoiceOver では読み上げを聞いてからボタンまで移る分だけ長くする。
  static func defaultUndoDuration(voiceOver: Bool) -> Duration { .seconds(voiceOver ? 15 : 5) }

  /// 「覚えた」。チェックを見せてからカードを払い、飛びきったところで一覧から消す。
  /// 学習済みの保存は押した時点で始める(動きの後に回すと、直後にアプリを終了したときに失われるため)。
  func learn(_ word: Word, store: WordStore, voiceOver: Bool) {
    guard checkedIDs.insert(word.id).inserted else { return }
    heldIDs.insert(word.id)
    let saving = Task { @MainActor in await store.setLearned(word, true) }
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(250))
      withAnimation(.easeIn(duration: 0.4)) { _ = flyingIDs.insert(word.id) }
      try? await Task.sleep(for: .milliseconds(400))
      let saved = await saving.value
      heldIDs.remove(word.id)
      if saved { showUndo(word, voiceOver: voiceOver) }
      // 一覧から消えるのを待ってから戻す。保存に失敗したときは、カードが元の位置に現れる。
      try? await Task.sleep(for: .milliseconds(500))
      checkedIDs.remove(word.id)
      flyingIDs.remove(word.id)
    }
  }

  /// 「元に戻す」。カードは元の並びの位置に戻る。
  func undo(_ word: Word, store: WordStore) {
    undoable = nil
    // 飛んだ直後に押されても、払った後の位置ではなく元の位置に出るようにする。
    checkedIDs.remove(word.id)
    flyingIDs.remove(word.id)
    Task { await store.setLearned(word, false, isUndo: true) }
  }

  /// 帯を出して読み上げ、しばらくしたら消す。
  /// 画面の `.task` に任せると、タブを離れたときに取り消されて帯が残るため、期限はここで持つ。
  private func showUndo(_ word: Word, voiceOver: Bool) {
    let shown = Undoable(word: word)
    undoable = shown
    AccessibilityNotification.Announcement(String(localized: .learnedNotice(word.word))).post()
    Task { @MainActor in
      try? await Task.sleep(for: undoDuration(voiceOver))
      // 続けて別の単語を「覚えた」にしたときは、新しい帯を消さない。
      if undoable == shown { undoable = nil }
    }
  }
}

import EitangochoData
import Foundation
import OSLog

/// アップデート後の最初の起動で、その版の変更点を出すかを決める(出すのは iOS だけ)。
///
/// 参照モデルは `ProPrompter`(UserDefaults で 1 回きり・失敗でアプリを止めない)。
/// 何版か飛ばして更新した人にも、今の版の分だけを出す。
@MainActor
final class WhatsNewPrompter {
  /// UserDefaults のキー。前回起動した版(`2.11.1` の形)を持つ。
  static let lastVersionKey = "whatsNewLastVersion"

  private let notes: WhatsNewNotes?
  private let defaults: UserDefaults
  /// 今の版(ダイアログの見出しに出す)。
  let currentVersion: String
  private let platform: WhatsNewNotes.Platform
  private let language: AppLocale.Language

  private static let logger = Logger(subsystem: "com.kohei.mikami.eitangocho", category: "whatsNew")

  /// 既定値は本番の値で、テストからだけ差し替える。
  init(
    notes: WhatsNewNotes? = .bundled, defaults: UserDefaults = .standard, currentVersion: String = AppVersion.display,
    platform: WhatsNewNotes.Platform = .current, language: AppLocale.Language = AppLocale.current
  ) {
    self.notes = notes
    self.defaults = defaults
    self.currentVersion = currentVersion
    self.platform = platform
    self.language = language
  }

  /// 前回起動した版(診断画面に出す)。
  var lastVersion: String? { defaults.string(forKey: Self.lastVersionKey) }

  /// 起動のたびに呼ぶ。出すべき行を返し、今の版を記録する。
  ///
  /// 版は出す前に記録する。出す前にアプリが落ちても、次の起動で同じ変更点を繰り返さないため(1 回きりを優先)。
  /// `importOutcome` は新規インストールを見分けるのに使う(`isExistingInstall`)。
  func linesToShow(importOutcome: DatabaseImportOutcome) -> [String]? {
    let last = lastVersion
    guard last != currentVersion, !currentVersion.isEmpty else { return nil }
    defaults.set(currentVersion, forKey: Self.lastVersionKey)
    guard last != nil || Self.isExistingInstall(importOutcome) else {
      log("新規インストールのため変更点を出しません")
      return nil
    }
    guard let lines = notes?.lines(version: currentVersion, platform: platform, language: language) else {
      log("\(currentVersion) の変更点が無いため出しません")
      return nil
    }
    log("\(last ?? "記録なし") から \(currentVersion) への更新なので変更点を出します")
    return lines
  }

  /// 前の版を使っていた利用者か(前回の版の記録が無いときの見分け方)。
  ///
  /// この機能が入った 3.3.0 では、既存の利用者にも前回の版の記録が無い。そこで DB の引き継ぎの結果を使う。
  /// 前の起動までにネイティブ版を使っていた(`alreadyImported`)か、この起動で Flutter 版から引き継いだ
  /// (`imported`)なら既存、どちらでもなければ新規インストール。
  nonisolated static func isExistingInstall(_ outcome: DatabaseImportOutcome) -> Bool {
    switch outcome {
    case .alreadyImported: true
    case .performed(let record): record.kind == .imported
    }
  }

  private func log(_ message: String) {
    Self.logger.info("\(message, privacy: .public)")
  }
}

#if DEBUG
  import EitangochoData
  import EitangochoSync
  import SwiftUI

  /// Dev ビルドだけの診断画面。Flutter 版からの引き継ぎの結果・DB の状態・
  /// 設定のキーの有無を出し、同期と混在同期の確認用の操作を置く。
  struct DiagnosticsView: View {
    let session: AppModel.Session
    @State private var model: DiagnosticsModel
    /// 予約中の学習のリマインダー(翌日まで待たずに予約の時刻を確かめるため)。
    @State private var reminders: [ReminderRequest] = []
    @Environment(\.appOverlay) private var overlay

    init(session: AppModel.Session) {
      self.session = session
      _model = State(initialValue: DiagnosticsModel(database: session.database, sourceURL: session.locations.source))
    }

    var body: some View {
      List {
        importSection
        sourceSection
        databaseSection
        preferencesSection
        syncSection
        actionsSection
        remindersSection
        whatsNewSection
        wordsSection
      }
      .task { reminders = await SystemNotificationClient().pendingReminders() }
      .task { await model.observe() }
    }

    // MARK: - 引き継ぎ

    private var importSection: some View {
      Section {
        switch session.importOutcome {
        case .performed(let record):
          row("結果", "この起動で実行")
          recordRows(record)
        case .alreadyImported(let record):
          row("結果", "済み")
          if let record { recordRows(record) }
        }
      } header: {
        Text(verbatim: "引き継ぎ")
      }
    }

    @ViewBuilder
    private func recordRows(_ record: DatabaseImportRecord) -> some View {
      row("種類", record.kind.rawValue)
      row("日時", record.importedAt.formatted())
      row("元の user_version", record.sourceUserVersion.map(String.init) ?? "-")
      row("元のサイズ", record.sourceSize.map { "\($0) bytes" } ?? "-")
      row("元の更新日時", record.sourceModifiedAt?.formatted() ?? "-")
      row("付属ファイル", record.sourceSidecars.isEmpty ? "なし" : record.sourceSidecars.joined(separator: ", "))
      if let counts = record.counts {
        countsRow(counts)
      }
    }

    // MARK: - 元ファイル・DB

    private var sourceSection: some View {
      Section {
        row("パス", session.locations.source.path)
        if let source = model.source {
          row("有無", source.exists ? "あり" : "なし")
          row("サイズ", source.size.map { "\($0) bytes" } ?? "-")
          row("更新日時", source.modifiedAt?.formatted() ?? "-")
          row("付属ファイル", source.sidecars.isEmpty ? "なし" : source.sidecars.joined(separator: ", "))
        }
      } header: {
        Text(verbatim: "元ファイル(Flutter 版)")
      }
    }

    private var databaseSection: some View {
      Section {
        row("パス", session.locations.destination.path)
        if let inspection = model.inspection {
          row("user_version", "\(inspection.userVersion)")
          row("journal_mode", inspection.journalMode)
          countsRow(inspection.counts)
        }
        if let error = model.errorMessage {
          row("エラー", error)
        }
      } header: {
        Text(verbatim: "DB(App Group)")
      }
    }

    private var preferencesSection: some View {
      Section {
        ForEach(model.preferenceTypes, id: \.key) { item in
          row(item.key, item.type ?? "なし")
        }
      } header: {
        Text(verbatim: "設定のキー(型だけ)")
      }
    }

    // MARK: - 同期

    private var syncSection: some View {
      let sync = session.sync
      return Section {
        Toggle(
          isOn: Binding(get: { sync.enabled }, set: { enabled in Task { await sync.setEnabled(enabled) } })
        ) {
          Text(verbatim: "iCloud 同期")
        }
        Button {
          Task { await sync.syncNow() }
        } label: {
          Text(verbatim: sync.syncing ? "同期中…" : "今すぐ同期")
        }
        .disabled(!sync.enabled || sync.syncing)
        row("最終同期", sync.lastSyncedAt?.formatted() ?? "-")
        if let failure = sync.failure {
          row("失敗", "\(failure.reason.rawValue) \(failure.detail ?? "")")
        }
      } header: {
        Text(verbatim: "同期")
      }
    }

    private var actionsSection: some View {
      Section {
        Button { Task { await model.addTestWord() } } label: { Text(verbatim: "テスト用の単語を追加") }
        Button { Task { await model.editFirstWord() } } label: { Text(verbatim: "先頭の単語の訳を書き換え") }
        Button(role: .destructive) { Task { await model.deleteFirstWord() } } label: {
          Text(verbatim: "先頭の単語を削除")
        }
      } header: {
        Text(verbatim: "混在同期の確認")
      }
    }

    private var wordsSection: some View {
      Section {
        ForEach(model.words) { word in
          VStack(alignment: .leading) {
            Text(verbatim: word.word)
            Text(verbatim: "\(word.meaning) [\(word.translationLanguage)]")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
        }
      } header: {
        Text(verbatim: "単語(\(model.words.count))")
      }
    }

    // MARK: - リマインダー

    private var remindersSection: some View {
      Section {
        if reminders.isEmpty {
          Text(verbatim: "予約なし")
        }
        ForEach(reminders, id: \.identifier) { reminder in
          Button {
            Task { try? await SystemNotificationClient().fireNow(reminder) }
          } label: {
            row(
              reminder.identifier,
              "\(reminder.fireDate.formatted(date: .abbreviated, time: .shortened)) \(reminder.body)")
          }
          .tint(.primary)
        }
      } header: {
        Text(verbatim: "学習のリマインダー(予約中)")
      } footer: {
        Text(verbatim: "押すと同じ中身の通知をすぐ出します(予約はそのまま)。通知を押すと学習中のタブが開きます。")
      }
    }

    // MARK: - 変更点

    private var whatsNewSection: some View {
      Section {
        row("前回起動した版", session.whatsNew.lastVersion ?? "記録なし")
        if let overlay, let notes = WhatsNewNotes.bundled, let version = notes.latestVersion,
          let lines = Self.previewLines(notes, version: version)
        {
          Button {
            #if os(iOS)
              MobileWhatsNewDialog.present(version: version, lines: lines, overlay: overlay)
            #else
              WhatsNewDialog.present(version: version, lines: lines, overlay: overlay)
            #endif
          } label: {
            Text(verbatim: "\(version) の変更点を出す")
          }
        }
      } header: {
        Text(verbatim: "変更点のダイアログ")
      } footer: {
        Text(verbatim: "WhatsNew.json のいちばん新しい版の文面を、今の版に関わらずすぐ出します。")
      }
    }

    /// 見た目を確かめるための文面。今の言語の文面が無い版(不具合の修正だけの言語)は日本語で、
    /// この OS の文面が無い版(片方の OS だけで出した版)は iOS の文面で代える。
    private static func previewLines(_ notes: WhatsNewNotes, version: String) -> [String]? {
      for platform in [WhatsNewNotes.Platform.current, .ios] {
        for language in [AppLocale.current, .ja] {
          if let lines = notes.lines(version: version, platform: platform, language: language) { return lines }
        }
      }
      return nil
    }

    private func countsRow(_ counts: DatabaseImportRecord.Counts) -> some View {
      row("件数", "単語 \(counts.words) / 削除 \(counts.deletions) / EJDict \(counts.ejdict) / キャッシュ \(counts.dictionaryCache)")
    }

    private func row(_ title: String, _ value: String) -> some View {
      LabeledContent {
        Text(verbatim: value)
          .textSelection(.enabled)
      } label: {
        Text(verbatim: title)
      }
    }
  }
#endif

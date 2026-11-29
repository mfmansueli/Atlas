//
//  ResultRestorer.swift
//  Atlas
//

import Foundation

/// Restore on Results (board 98): the value from before a change goes
/// back into Review & Push — the push's own restore requests for texts and
/// prices, the kept set for screenshots. Nothing is pushed. Kinds without
/// a way back show no Restore.
@MainActor
enum ResultRestorer {
    /// Whether `change` has something to put back on this Mac.
    static func canRestore(_ change: MeasuredChange, records: [PushRecord], push: PushController) -> Bool {
        guard let record = record(of: change, in: records) else { return false }
        if change.kind == .screenshots { return push.screenshots.backup(for: record) != nil }
        return !restoring(change, record: record).isEmpty
    }

    /// Queues the old value; the toast to show, or nil when nothing went in.
    static func restore(_ change: MeasuredChange, records: [PushRecord], push: PushController, queue: ChangeQueue) async -> ToastMessage? {
        guard let record = record(of: change, in: records) else { return nil }
        if change.kind == .screenshots {
            guard let backup = push.screenshots.backup(for: record) else { return nil }
            var queued = 0
            for locale in change.localeCodes.compactMap(StoreLocaleCatalog.locale(code:)) {
                let isQueued = await push.screenshots.queueRestore(locale: locale, from: backup, appID: record.appID)
                queued += isQueued ? 1 : 0
            }
            return queued == 0 ? nil : ToastMessage(text: ActivityText.restored(queued))
        }
        let changes = restoring(change, record: record)
        guard !changes.isEmpty else { return nil }
        queue.upsert(contentsOf: changes)
        return ToastMessage(text: ActivityText.restored(changes.count))
    }

    private static func record(of change: MeasuredChange, in records: [PushRecord]) -> PushRecord? {
        guard let id = change.recordID else { return nil }
        return records.first { $0.id == id }
    }

    /// The push's changes of this kind, as their old values.
    private static func restoring(_ change: MeasuredChange, record: PushRecord) -> [PendingChange] {
        record.pushed.filter { ChangeLog.kind(of: $0) == change.kind }.compactMap { $0.restoring(at: .now) }
    }
}

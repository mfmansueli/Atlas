//
//  ScreenshotPushState.swift
//  Atlas
//

import Foundation

/// What Review & Push remembers about one app's screenshots between
/// launches, besides the document: renders discarded to keep what's live,
/// and restores waiting to be pushed.
struct ScreenshotPushState: Codable, Hashable, Sendable {
    /// Discarded renders by cell: the render key that was discarded. A
    /// cell comes back to review as soon as its render key changes.
    var kept: [ScreenshotCellKey: RenderKey] = [:]
    var restores: [ScreenshotRestoreRequest] = []
    /// Kept screenshots discarded from a queued restore, by backup image
    /// ID: they stay out of the push until Undo.
    var keptRestores: Set<String> = []
    /// Changes made by hand discarded in review, by plan item ID: what
    /// each was (its file's checksum, the screenshot it deletes, the
    /// order). They stay out of the push until they change or Undo. Nil in
    /// states from before them.
    var keptHand: [String: String]?

    var isEmpty: Bool { kept.isEmpty && restores.isEmpty && keptRestores.isEmpty && (keptHand ?? [:]).isEmpty }

    /// Whether a change made by hand was discarded as it is now.
    func isKept(_ item: ScreenshotPlanItem) -> Bool {
        guard let fingerprint = item.handFingerprint else { return false }
        return keptHand?[item.id] == fingerprint
    }

    /// The locale's restore that's about `display`, or any.
    func restore(for locale: String, on display: ScreenshotDisplayType? = nil) -> ScreenshotRestoreRequest? {
        restores.first { $0.locale == locale && (display.map($0.covers) ?? true) }
    }

    /// Whether a restore still has something to do to `locale`'s screenshots
    /// on a device: not when everything it puts back was discarded.
    func isRestoring(_ locale: String, on display: ScreenshotDisplayType) -> Bool {
        restores.contains { request in
            guard request.locale == locale, request.covers(display) else { return false }
            let images = request.images.filter { $0.displayType == display }
            return images.isEmpty || images.contains { !keptRestores.contains($0.id) }
        }
    }

    /// Queues `request`, replacing an earlier one for the same screenshots.
    mutating func queue(_ request: ScreenshotRestoreRequest) {
        for other in restores where other.overlaps(request) { remove(other) }
        // Chosen again after a discard: it's wanted now.
        keptRestores.subtract(request.images.map(\.id))
        restores.append(request)
    }

    /// Drops a restore and its discards.
    private mutating func remove(_ request: ScreenshotRestoreRequest) {
        keptRestores.subtract(request.images.map(\.id))
        restores.removeAll { $0.id == request.id }
    }

    /// Takes what a push sent (`done`) out of its locales' restores, and
    /// drops each one with nothing left to send. `waiting` are the locales
    /// where screenshots still have to leave for the restored ones: their
    /// restore stays, so the next push deletes them.
    mutating func settleRestores(done: [ScreenshotPlanItem], waiting: Set<String>) {
        for image in done.compactMap(\.content.backupImage) {
            guard let index = restores.firstIndex(where: { request in request.images.contains { $0.id == image.id } }) else { continue }
            restores[index].images.removeAll { $0.id == image.id }
        }
        let sent = Dictionary(grouping: done.filter(\.isRestore), by: \.cell.locale).mapValues { Set($0.map(\.cell.displayType)) }
        for request in restores {
            guard let displays = sent[request.locale], request.displays.isEmpty || displays.contains(where: request.covers) else { continue }
            // Its Apple Watch screenshots are back, but the other size's haven't left.
            if waiting.contains(request.locale), request.covers(.watch) { continue }
            if request.images.allSatisfy({ keptRestores.contains($0.id) }) { remove(request) }
        }
    }

    /// Drops restores for locales that went back to the template (Use
    /// Template Again unpinned them); one that never pinned its
    /// locale stays. Returns whether anything changed.
    mutating func pruneRestores(keeping isPinned: (String) -> Bool) -> Bool {
        let unpinned = restores.filter { $0.pinsLocale != false && !isPinned($0.locale) }
        for request in unpinned { remove(request) }
        return !unpinned.isEmpty
    }
}

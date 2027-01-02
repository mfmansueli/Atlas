//
//  PushProgressNote+Live.swift
//  Atlas
//

import Foundation

/// The notes of the pushes going now: the extras run's pause, cancel and
/// room for the next upload, the screenshot run's pause or what it did to
/// the live sets, what a set's last steps couldn't do, the day approved
/// subscriptions' prices start, and why extras couldn't be noted in their
/// set.
@MainActor
extension PushProgressNote {
    static func notes(for push: PushController, subtitle: String) -> [PushProgressNote] {
        var notes: [PushProgressNote] = []
        if push.isSample, push.isRunning {
            notes.append(PushProgressNote(identifier: "push.note.sample", text: SampleText.skippingDetail, systemImage: "info.circle"))
        }
        let extras = push.screenshots.extras
        if let run = extras.run {
            if let pause = run.pauseTitle {
                notes.append(PushProgressNote(identifier: "review.extras.progress.pause", text: pause, systemImage: "pause.circle", tone: .warning))
            } else if let cancelling = run.cancellingTitle {
                notes.append(PushProgressNote(identifier: "review.extras.progress.cancelling", text: cancelling, systemImage: "stop.circle"))
            } else if let room = run.roomTitle {
                notes.append(PushProgressNote(identifier: "review.extras.progress.room", text: room, systemImage: "hourglass"))
            }
            if run.phase == .finished, let reason = run.stopReason {
                notes.append(PushProgressNote(identifier: "push.note.extras", text: reason, systemImage: "info.circle"))
            }
        }
        if let run = push.screenshots.run { notes += screenshots(run, subtitle: subtitle) }
        if let day = push.priceStarts.accepted.flatMap(AnalyticsDay.init(iso:)) {
            let text = String(localized: "Prices start on \(PricingText.date(day.date)), the first day Apple allows.", comment: "kind:banner")
            notes.append(PushProgressNote(identifier: "push.note.priceStart", text: text, systemImage: "calendar"))
        }
        if let error = extras.recordError {
            notes.append(PushProgressNote(identifier: "push.note.extrasRecord", text: error, systemImage: "exclamationmark.triangle", tone: .danger))
        }
        return notes
    }

    private static func screenshots(_ run: ScreenshotPushRun, subtitle: String) -> [PushProgressNote] {
        guard run.phase == .finished else {
            guard run.pausedUntil != nil || run.shortPauseUntil != nil else { return [] }
            return [PushProgressNote(identifier: "push.note.shots", text: run.subtitle, systemImage: "pause.circle", tone: .warning)]
        }
        let done = PushProgressNote(identifier: "push.note.shots", text: run.subtitle, systemImage: "photo.on.rectangle")
        return (run.subtitle == subtitle ? [] : [done]) + sets(of: run)
    }

    /// What a set's last steps couldn't do, like its order or deleting the
    /// old copies. Sets with the same trouble share a line.
    static func sets(of run: ScreenshotPushRun) -> [PushProgressNote] {
        let troubled = run.groupOrder.compactMap { run.sets[$0] }.filter { $0.note != nil }
        let summaries = Dictionary(grouping: troubled) { RefreshProblem.copy(fromText: $0.note ?? "").summary }
        return summaries.sorted { $0.key < $1.key }.enumerated().map { index, entry in
            let (summary, sets) = entry
            let text = if sets.count == 1, let group = sets.first?.group {
                String(
                    localized: "\(group.locale.name) · \(group.displayType.title): \(summary)",
                    comment: "kind:banner · Push progress, one set of screenshots: “German · iPhone Duo: The set’s order didn’t change.”"
                )
            } else {
                String(localized: "\(sets.count) sets: \(summary)", comment: "kind:banner · Push progress, several sets of screenshots with the same trouble")
            }
            return PushProgressNote(identifier: "push.note.set.\(index + 1)", text: text, systemImage: "exclamationmark.triangle", tone: .warning)
        }
    }
}

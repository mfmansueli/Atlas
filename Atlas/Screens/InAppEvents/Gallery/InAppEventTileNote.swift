//
//  InAppEventTileNote.swift
//  Atlas
//

import Foundation

/// The last line of an event's tile in the gallery (board 40): what the
/// event still needs ("Event details image missing · 9 languages
/// suggested"), "Ready to submit", or how it went. Each thing keeps its
/// own colour: amber for what's missing or needs a fix, purple for what
/// an assistant brought.
struct InAppEventTileNote: Hashable, Sendable {
    enum Tone: Hashable, Sendable {
        case secondary
        case suggestion
        case warning
    }

    /// One thing the event needs; `isWarning` for a missing image or dates
    /// to fix.
    struct Part: Hashable, Sendable {
        var text: String
        var isWarning = false

        var tone: Tone { isWarning ? .warning : .suggestion }
    }

    /// What goes between two parts, in neither's colour.
    static let separator = " · "

    /// One or more, in order.
    private(set) var segments: [Segment]

    /// A stretch of the line in one colour.
    struct Segment: Hashable, Sendable {
        var text: String
        var tone: Tone
    }

    init(text: String, tone: Tone) {
        segments = [Segment(text: text, tone: tone)]
    }

    private init(segments: [Segment]) {
        self.segments = segments
    }

    /// The whole line, as VoiceOver reads it.
    var text: String {
        segments.map(\.text).joined(separator: Self.separator)
    }

    /// The parts joined with " · ", each in its own colour; `done` when
    /// there are none.
    static func make(_ parts: [Part], done: String) -> Self {
        guard !parts.isEmpty else { return InAppEventTileNote(text: done, tone: .secondary) }
        return InAppEventTileNote(segments: parts.map { Segment(text: $0.text, tone: $0.tone) })
    }
}

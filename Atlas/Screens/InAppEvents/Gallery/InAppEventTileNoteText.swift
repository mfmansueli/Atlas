//
//  InAppEventTileNoteText.swift
//  Atlas
//

import SwiftUI

/// An event's note on its tile, each thing in its own colour: what's
/// missing in amber beside what an assistant suggested in purple.
struct InAppEventTileNoteText: View {
    let note: InAppEventTileNote

    var body: some View {
        Text(Self.line(note))
            .font(.footnote)
    }

    static func line(_ note: InAppEventTileNote) -> AttributedString {
        var line = AttributedString()
        for segment in note.segments {
            if !line.characters.isEmpty {
                var separator = AttributedString(InAppEventTileNote.separator)
                separator.foregroundColor = Palette.label2
                line += separator
            }
            var text = AttributedString(segment.text)
            text.foregroundColor = color(segment.tone)
            if segment.tone != .secondary { text.font = .footnote.weight(.semibold) }
            line += text
        }
        return line
    }

    static func color(_ tone: InAppEventTileNote.Tone) -> Color {
        switch tone {
        case .secondary: Palette.label2
        case .suggestion: Palette.ai
        case .warning: Palette.warn
        }
    }
}

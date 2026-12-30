//
//  SubmitNoteView.swift
//  Atlas
//

import SwiftUI

/// The sheet's one neutral note, under the list: "One answer for all 5".
struct SubmitNoteView: View {
    let note: SubmitNote
    let perform: (SubmitAction) -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(note.title)
                    .atlasTextStyle(.headline)
                Text(note.text)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("submit.note")
            if let button = note.button {
                SubmitRowButton(button: button, rowTitle: note.title, perform: perform)
                    .accessibilityIdentifier("submit.note.button")
            }
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

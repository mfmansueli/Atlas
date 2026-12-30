//
//  SubmitRowButton.swift
//  Atlas
//

import SwiftUI

/// A row's or the note's one button: blue text for what's only looked at or
/// chosen, a neutral capsule for a fix.
struct SubmitRowButton: View {
    let button: SubmitRow.Button
    /// Said after the button's name: "Change Build…, Lumen 1.4".
    let rowTitle: String
    let perform: (SubmitAction) -> Void

    var body: some View {
        Group {
            if button.isLink {
                label.plainButton()
            } else {
                label.secondaryButton()
                    .controlSize(.regular)
            }
        }
        .fixedSize()
        .accessibilityLabel(Text("\(button.title), \(rowTitle)"))
    }

    private var label: some View {
        Button(button.title) { perform(button.action) }
    }
}

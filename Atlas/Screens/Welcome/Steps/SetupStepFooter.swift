//
//  SetupStepFooter.swift
//  Atlas
//

import SwiftUI

/// The bottom of a first-run step: what's safe about it, with a shield, and
/// the step's buttons at the trailing edge.
struct SetupStepFooter<Actions: View>: View {
    let note: String
    var help: String?
    @ViewBuilder let actions: () -> Actions

    var body: some View {
        HStack(spacing: Spacing.large) {
            HStack(alignment: .center, spacing: Spacing.small) {
                Image(systemName: "checkmark.shield")
                    .foregroundStyle(Palette.label2)
                    .accessibilityHidden(true)
                Text(note)
                    .atlasTextStyle(.footnote)
                    .foregroundStyle(Palette.label2)
                    // Not a fixed height: under the step's scroll view it
                    // would set how short the window can get.
                    .lineLimit(3)
            }
            .help(help ?? "")
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("setup.note")
            Spacer(minLength: Spacing.small)
            HStack(spacing: Spacing.small, content: actions)
                .controlSize(.large)
                .fixedSize()
        }
    }
}

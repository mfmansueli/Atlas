//
//  PushProgressStepRow.swift
//  Atlas
//

import SwiftUI

/// One step of a change: its state (the row above has the only spinner),
/// its name, "173 of 175" when it goes to
/// many countries or languages, and the chevron that lists them.
struct PushProgressStepRow: View {
    let step: PushProgressStep
    let identifier: String
    let disclosure: PushRowDisclosure?

    var body: some View {
        HStack(spacing: Spacing.small) {
            HStack(spacing: Spacing.small) {
                PushStatusIcon(state: step.state, isStill: true)
                Text(step.title)
                    .lineLimit(1)
                Spacer(minLength: Spacing.small)
                if let count = step.countText {
                    Text(count)
                        .monospacedDigit()
                        .foregroundStyle(Palette.label2)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text([step.title, step.state.title, step.countText].compactMap(\.self).joined(separator: ", ")))
            .accessibilityIdentifier(identifier)
            ZStack {
                if let disclosure {
                    PushDisclosureButton(disclosure: disclosure)
                }
            }
            .frame(width: Metrics.pushChevron, height: Metrics.pushStateWidth)
        }
        .font(.subheadline)
    }
}

//
//  PageTestHeader.swift
//  Atlas
//

import SwiftUI

/// The top of the page test: back to Screenshots, the test's name and what
/// it's doing, and the day it's on while it runs.
struct PageTestHeader: View {
    let model: PageTestModel
    let onBack: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Button(action: onBack) {
                Label(String(localized: "Screenshots", comment: "kind:button · back from the page test"), systemImage: "chevron.backward")
            }
            .buttonBorderShape(.capsule)
            .help(Text("Back to the app’s screenshots", comment: "kind:tooltip · page test"))
            .accessibilityIdentifier("pageTest.back")
            WrappingRow(spacing: Spacing.large, pinsFirst: true) {
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(model.title)
                        .atlasTextStyle(.title2)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("pageTest.title")
                    if model.snapshot != nil {
                        Text(model.subtitle)
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                            .accessibilityIdentifier("pageTest.subtitle")
                    }
                }
                .growsInRow(minWidth: Metrics.pageTestTextMinWidth)
                if let day = model.dayText {
                    VStack(alignment: .trailing, spacing: Spacing.tiny) {
                        Text(day)
                            .atlasTextStyle(.title3)
                            .monospacedDigit()
                        Text("of 90 at most", comment: "kind:caption · page test, under “Day 12”")
                            .atlasTextStyle(.subheadline)
                            .foregroundStyle(Palette.label2)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("pageTest.day")
                }
            }
        }
    }
}

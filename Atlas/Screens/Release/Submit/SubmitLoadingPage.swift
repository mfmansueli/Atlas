//
//  SubmitLoadingPage.swift
//  Atlas
//

import SwiftUI

/// The Submit sheet while it reads what's ready for the first time: what
/// it checks, ticked one by one over a bar that moves a step at a time.
struct SubmitLoadingPage: View {
    let done: Set<SubmitReadingStep>
    let onCancel: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var steps: [SubmitReadingStep] { SubmitReadingStep.allCases }
    /// The one with the spinner: they're read side by side.
    private var current: SubmitReadingStep? { steps.first { !done.contains($0) } }

    var body: some View {
        SubmitPage(
            title: String(localized: "Submit for Review", comment: "kind:button · Submit sheet, nothing checked"),
            sentence: String(localized: "Atlas is reading what’s ready.", comment: "kind:loading · Submit sheet")
        ) {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                progress
                VStack(alignment: .leading, spacing: Spacing.small) {
                    ForEach(steps) { step in
                        SubmitReadingRow(title: step.title, isDone: done.contains(step), isCurrent: step == current)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Atlas is reading what’s ready.", comment: "kind:loading · Submit sheet"))
            .accessibilityValue(Text([SubmitReadingStep.count(done), current?.title].compactMap(\.self).joined(separator: ", ")))
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityIdentifier("submit.reading")
        } buttons: {
            Button(String(localized: "Cancel"), action: onCancel)
                .secondaryButton()
                .accessibilityIdentifier("submit.close")
        }
    }

    private var progress: some View {
        HStack(spacing: Spacing.small) {
            ProgressView(value: Double(done.count), total: Double(steps.count))
                .progressViewStyle(.linear)
                .tint(Palette.accent)
                .animation(reduceMotion ? nil : MotionTiming.step.animation, value: done.count)
            Text(SubmitReadingStep.count(done))
                .atlasTextStyle(.callout)
                .monospacedDigit()
                .foregroundStyle(Palette.label2)
        }
    }
}

#Preview {
    SubmitLoadingPage(done: [.version, .submissions, .events]) {}
        .frame(width: Metrics.submitSheetWidth)
}

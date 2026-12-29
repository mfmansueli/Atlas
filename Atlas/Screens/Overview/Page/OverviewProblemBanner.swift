//
//  OverviewProblemBanner.swift
//  Atlas
//

import SwiftUI

/// "Apple didn’t answer. This is from today at 14:32." with Try Again.
struct OverviewProblemBanner: View {
    let problem: OverviewProblem
    let onTryAgain: () -> Void

    @State private var showsDetails = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Banner(kind: problem.kind, title: problem.title, message: problem.message, isInline: true) {
                if problem.details != nil {
                    Button(showsDetails ? String(localized: "Hide Details") : String(localized: "Show Details")) { showsDetails.toggle() }
                        .plainButton()
                        .accessibilityIdentifier("overview.error.details")
                }
                Button(String(localized: "Try Again"), action: onTryAgain)
                    .secondaryButton()
                    .accessibilityIdentifier("overview.error.tryAgain")
            }
            // Its edges are the cards'.
            .padding(.horizontal, -Spacing.large)
            .padding(.vertical, -Spacing.small)
            if showsDetails, let details = problem.details {
                Text(details)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Spacing.medium)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("overview.error")
    }
}

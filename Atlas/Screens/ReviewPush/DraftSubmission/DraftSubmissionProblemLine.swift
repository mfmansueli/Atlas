//
//  DraftSubmissionProblemLine.swift
//  Atlas
//

import SwiftUI

/// Taking something out of a draft didn't work: what happened, with Apple's
/// own words behind Details.
struct DraftSubmissionProblemLine: View {
    let text: String

    @State private var showsDetails = false

    var body: some View {
        let copy = RefreshProblem.copy(fromText: text)
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Label(copy.summary, systemImage: "exclamationmark.circle.fill")
                .foregroundStyle(Palette.err)
                .fixedSize(horizontal: false, vertical: true)
            if let details = copy.details {
                ErrorCopyDetailsButton(details: details, isPresented: $showsDetails)
            }
        }
        .font(.subheadline)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.draft.problem")
    }
}

#Preview {
    DraftSubmissionProblemLine(text: "It’s still in the draft submission.\nDetails: STATE_ERROR")
        .padding()
}

//
//  ScreenshotActivityFailure.swift
//  Atlas
//

import SwiftUI

/// An image that failed in a push, in Activity: "German · iPhone · 1 Today:
/// The image wasn’t pushed. …", with Apple's own words behind Details.
struct ScreenshotActivityFailure: View {
    /// As the push kept it (`AppleErrorCopy.text`).
    let text: String

    @State private var showsDetails = false

    var body: some View {
        let copy = RefreshProblem.copy(fromText: text)
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Text(copy.summary)
                .foregroundStyle(Palette.err)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            if let details = copy.details {
                ErrorCopyDetailsButton(details: details, isPresented: $showsDetails)
            }
        }
        .atlasTextStyle(.subheadline)
    }
}

#Preview {
    ScreenshotActivityFailure(text: "German · iPhone · 1 Today: The image wasn’t pushed. Try again in a minute.\nDetails: HTTP 503")
        .padding()
}

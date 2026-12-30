//
//  SampleToggleButton.swift
//  Atlas
//

import SwiftUI

/// Help's way into the Sample App next to an account, and back: "Open
/// Sample App", or "Back to Habitat" while it's open.
struct SampleToggleButton: View {
    let sample: SampleSession
    let account: TeamAccount

    var body: some View {
        if sample.isOpen {
            Button(sample.backTitle(account: account) ?? SampleText.close, systemImage: "arrow.uturn.backward") { sample.close() }
                .accessibilityIdentifier("help.leaveSample")
        } else {
            Button(SampleText.open, systemImage: "book.closed") { sample.open() }
                .accessibilityIdentifier("help.openSample")
        }
    }
}

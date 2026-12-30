//
//  SampleLeaveButton.swift
//  Atlas
//

import SwiftUI

/// The way out of the Sample App, on its Overview's toolbar: "Connect Your
/// Account…", or "Back to Habitat" next to an account.
struct SampleLeaveButton: View {
    /// Nil in previews and DEBUG scenes.
    @Environment(SampleSession.self) private var sample: SampleSession?
    @Environment(AppSession.self) private var session: AppSession?

    var body: some View {
        if let back = sample?.backTitle(account: session?.account) {
            Button(back) { sample?.close() }
                .buttonStyle(.glass)
                .toolbarItemFit(back)
                .accessibilityIdentifier("sample.back")
        } else {
            Button(SampleText.connect) { sample?.connectAccount() }
                .buttonStyle(.glass)
                .toolbarItemFit(SampleText.connect)
                .accessibilityIdentifier("sample.connect")
        }
    }
}

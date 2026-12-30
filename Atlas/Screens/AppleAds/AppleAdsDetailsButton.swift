//
//  AppleAdsDetailsButton.swift
//  Atlas
//

import SwiftUI

/// "Details" beside an Apple Ads problem: Apple's own code and message in a
/// popover, never as the message itself.
struct AppleAdsDetailsButton: View {
    let details: String
    @State private var isShown = false

    var body: some View {
        Button(String(localized: "Details", comment: "kind:button")) { isShown.toggle() }
            .plainButton()
            .atlasTextStyle(.callout)
            .popover(isPresented: $isShown, arrowEdge: .bottom) {
                Text(details)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: Metrics.wordAppsWidth, alignment: .leading)
                    .padding(Spacing.medium)
            }
            .accessibilityHint(Text("Shows Apple’s own message.", comment: "kind:accessibility-label"))
    }
}

//
//  LeftOutFailureBanner.swift
//  Atlas
//

import SwiftUI

/// Leaving a territory out couldn't be worked out (board 96, b-err): the
/// amber banner says it's still counted and the answer is kept, with Try
/// Again (Secondary) and what went wrong under Show Details.
struct LeftOutFailureBanner: View {
    let title: String
    var message: String?
    var details: String?
    let onTryAgain: () -> Void

    @State private var showsDetails = false

    var body: some View {
        Banner(kind: .warning, title: title, message: message) {
            if let details {
                Button(String(localized: "Show Details", comment: "kind:button")) { showsDetails.toggle() }
                    .plainButton()
                    .popover(isPresented: $showsDetails, arrowEdge: .bottom) {
                        Text(details)
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: Metrics.inspectorWidth, alignment: .leading)
                            .padding(Spacing.medium)
                    }
            }
            Button(String(localized: "Try Again", comment: "kind:button"), action: onTryAgain)
                .secondaryButton()
                .accessibilityIdentifier("analytics.ownTraffic.tryAgain")
        }
        .padding(.horizontal, -Spacing.large)
        .padding(.vertical, -Spacing.small)
        .accessibilityIdentifier("analytics.ownTraffic.failed")
    }
}

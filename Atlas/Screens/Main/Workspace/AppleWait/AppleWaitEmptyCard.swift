//
//  AppleWaitEmptyCard.swift
//  Atlas
//

import SwiftUI

/// "Reviews load at 15:10": the small empty state (README-DS §14) of a
/// section that was never read, when the key used up its hour (§35).
struct AppleWaitEmptyCard: View {
    let text: AppleWaitText
    let onWhy: () -> Void

    var body: some View {
        Card(padding: 0) {
            EmptyStateView(text.emptyTitle, systemImage: "clock", text: text.emptyMessage, size: .inline) {
                Button(String(localized: "Why This Happens", comment: "kind:button · Plain, a section waits for Apple"), action: onWhy)
                    .secondaryButton()
                    .accessibilityIdentifier("appleWait.why")
            }
        }
        .accessibilityIdentifier("appleWait.empty")
    }
}

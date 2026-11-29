//
//  AnalyticsNoticeBanner.swift
//  Atlas
//

import SwiftUI

/// Analytics' one notice above the content (README-DS §16): the design
/// system's banner, with the notice's button (Check Again, Add Vendor
/// Number…, See How to Fix…, Reports from Apple…, Try Again). A failed
/// check keeps Apple's code under Show Details (AppleErrorCopy, board 95).
struct AnalyticsNoticeBanner: View {
    let notice: AnalyticsPageNotice
    let appName: String
    var now: Date = .now
    /// A check is running: Check Again waits for it.
    var isChecking = false
    let onAction: (AnalyticsNoticeAction) -> Void

    @State private var showsDetails = false

    var body: some View {
        Banner(kind: notice.bannerKind, title: notice.title(appName: appName), message: notice.message(now: now)) {
            if let details = notice.details {
                Button(String(localized: "Show Details", comment: "kind:button")) { showsDetails.toggle() }
                    .plainButton()
                    .popover(isPresented: $showsDetails, arrowEdge: .bottom) {
                        Text(details)
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: Metrics.inspectorWidth, alignment: .leading)
                            .padding(Spacing.medium)
                    }
                    .accessibilityIdentifier("analytics.notice.details")
            }
            if let action = notice.action {
                if action == .tryAgain {
                    Button(action.title) { onAction(action) }
                        .secondaryButton()
                        .disabled(isChecking)
                        .accessibilityIdentifier(action.identifier)
                } else {
                    Button(action.title) { onAction(action) }
                        .disabled(action == .checkAgain && isChecking)
                        .accessibilityIdentifier(action.identifier)
                }
            }
        }
        // The banner keeps its own inset for a page's full width; here the
        // page's margin is already there.
        .padding(.horizontal, -Spacing.large)
        .padding(.vertical, -Spacing.small)
        .accessibilityIdentifier(notice.identifier)
    }
}

//
//  OverviewLoopCards.swift
//  Atlas
//

import SwiftUI

/// The top of an app's Overview (boards 97 and 98): Next up, what needs
/// the person ranked by impact, then Results, how each pushed change does
/// in its 28 days live. Today's lists follow.
struct OverviewLoopCards: View {
    let app: StoreApp
    let services: any StorePageServices
    let release: ReleaseViewModel?
    let content: StorePageContent?
    let counts: SectionBadgeCounts
    let appCount: Int
    let isLoading: Bool
    let failed: Bool

    var body: some View {
        OverviewNextUpCard(
            app: app, services: services, release: release, content: content, counts: counts, appCount: appCount, isLoading: isLoading, failed: failed
        )
        OverviewResultsCard(app: app, content: content)
    }
}

//
//  RetentionPageSwitch.swift
//  Atlas
//

import SwiftUI

/// Prices | Retention | Results, with Retention tagged New. On every page, so the
/// person can go back and forth.
struct RetentionPageSwitch: View {
    @Binding var page: PricingPage

    var body: some View {
        RetentionSegmentedControl(
            label: String(localized: "Pricing page"),
            segments: [
                RetentionSegment(value: .prices, title: PricingPage.prices.title, identifier: "pricing.page.prices"),
                RetentionSegment(
                    value: .retention, title: PricingPage.retention.title, badge: String(localized: "New"), identifier: "pricing.page.retention"
                ),
                RetentionSegment(value: .results, title: PricingPage.results.title, identifier: "pricing.page.results"),
            ],
            selection: $page,
            identifier: "pricing.page"
        )
    }
}

//
//  TwoPathSplitBar.swift
//  Atlas
//

import SwiftUI

/// The bar under Downloads (README-DS §18.1): the share from the page in
/// analytics.page, the share straight from search results in
/// analytics.search. The hint beside it says the counts, so colour is
/// never the only signal.
struct TwoPathSplitBar: View {
    /// From the page, 0…1.
    let pageShare: Double

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: Spacing.tiny) {
                if pageShare > 0 {
                    Capsule().fill(Palette.analyticsPage).frame(width: segment(proxy.size.width, share: pageShare))
                }
                if pageShare < 1 {
                    Capsule().fill(Palette.analyticsSearch)
                }
            }
        }
        .frame(height: Metrics.twoPathSplitBar)
        .accessibilityHidden(true)
    }

    private func segment(_ width: CGFloat, share: Double) -> CGFloat {
        let room = share < 1 ? width - Spacing.tiny : width
        return max(0, room * share)
    }
}

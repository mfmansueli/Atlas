//
//  View+OverviewNextUpTourTip.swift
//  Atlas
//

import SwiftUI

// Where the tour's last tip, “Start here” (board 102), points: Next up's
// first item (or its empty or loading card), at the top of Overview.
extension View {
    /// Points the tour's “Start here” tip at this view, from above.
    func overviewNextUpTourTip() -> some View {
        tourTip(.startHere, arrowEdge: .top)
            .accessibilityIdentifier(OverviewNextUpCard.anchorIdentifier)
    }
}

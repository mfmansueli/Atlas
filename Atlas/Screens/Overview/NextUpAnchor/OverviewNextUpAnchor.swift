//
//  OverviewNextUpAnchor.swift
//  Atlas
//

import SwiftUI

/// Where the tour's last tip, “Start here” (board 102), points: the top
/// of Overview, where Next up (board 97) opens the page. A one-point strip
/// across the column for now; when Next up is built, its first item takes
/// `.overviewNextUpTourTip()` and this strip goes.
struct OverviewNextUpAnchor: View {
    /// The anchor's name, for the Next up card and the UI tests.
    static let identifier = "overview.nextUp"

    var body: some View {
        Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: 1)
            .overviewNextUpTourTip()
    }
}

extension View {
    /// Points the tour's “Start here” tip at this view, from above.
    func overviewNextUpTourTip() -> some View {
        tourTip(.startHere, arrowEdge: .top)
            .accessibilityIdentifier(OverviewNextUpAnchor.identifier)
    }
}

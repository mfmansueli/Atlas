//
//  SectionCountBadge.swift
//  Atlas
//

import SwiftUI

/// A section's count: amber for what blocks App Review or needs the person
/// (it wins over the rest, board 97), purple for suggestions to accept, gray for new
/// findings to read. Nothing at zero.
struct SectionCountBadge: View {
    let count: Int
    var isNeutral = false
    var blockers = 0

    var body: some View {
        if blockers > 0 {
            SuggestionBadge(count: blockers, tone: .blocker)
                .accessibilityIdentifier("sidebar.blockerBadge")
        } else if count > 0 {
            if isNeutral {
                NeutralCountPill(count: count)
            } else {
                SuggestionBadge(count: count)
            }
        }
    }
}

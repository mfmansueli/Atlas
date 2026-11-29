//
//  SectionBadgeCounts+Busiest.swift
//  Atlas
//

import Foundation

// Where open suggestions wait, for Review & Push's "Nothing to push":
// accepting them is what fills it.
extension SectionBadgeCounts {
    /// The section with the most suggestions to accept (the first in the
    /// sidebar's order on a tie), and how many; nil when none waits.
    /// Analytics' findings aren't suggestions, so they don't count.
    var busiestSuggestionSection: (section: AppWorkspaceSection, count: Int)? {
        var busiest: (section: AppWorkspaceSection, count: Int)?
        for section in AppWorkspaceSection.allCases where !isNeutral(section) {
            let count = count(for: section)
            if count > (busiest?.count ?? 0) { busiest = (section, count) }
        }
        return busiest
    }
}

//
//  SubmissionBlocker+Sections.swift
//  Atlas
//

import Foundation

// Where the sidebar's amber count goes (board 97): each blocker counts in
// the section that fixes it, as many as it waits on (“App Information, 4
// answers block App Review”). The build and the encryption answer are
// the Submit sheet's, so no section counts them.
extension SubmissionBlocker {
    static func sectionCounts(_ blockers: [SubmissionBlocker]) -> [AppWorkspaceSection: Int] {
        var counts: [AppWorkspaceSection: Int] = [:]
        for blocker in blockers {
            guard case let .section(section, _) = blocker.destination else { continue }
            counts[section, default: 0] += blocker.count
        }
        return counts
    }

    /// The sidebar's amber counts for a version still being prepared.
    @MainActor
    static func sectionCounts(of release: ReleaseViewModel?) -> [AppWorkspaceSection: Int] {
        guard let release, release.phase == .prepare else { return [:] }
        return sectionCounts(release.submissionBlockers)
    }
}

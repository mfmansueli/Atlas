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
            var count = blocker.count
            // A filing or a license some country asks for doesn't stop App
            // Review: only the questions the version card asks count.
            if case let .appCompliance(_, _, asked) = blocker { count = asked }
            if count > 0 { counts[section, default: 0] += count }
        }
        return counts
    }

    /// The sidebar's amber counts for a version still being prepared: what
    /// the version card counts ("2 answers left"), so an answer kept on
    /// this Mac is given.
    @MainActor
    static func sectionCounts(of release: ReleaseViewModel?, drafts: OverviewQuestionDraftStore = .shared) -> [AppWorkspaceSection: Int] {
        guard let release, release.phase == .prepare else { return [:] }
        let blockers = release.submissionBlockers
        let kept = drafts.answers(for: release.app.id, to: OverviewVersionFacts.questions(release: release, blockers: blockers)).count
        var counts = sectionCounts(blockers)
        if kept > 0, let count = counts[.appInformation] { counts[.appInformation] = count > kept ? count - kept : nil }
        return counts
    }
}

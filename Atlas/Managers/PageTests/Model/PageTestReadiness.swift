//
//  PageTestReadiness.swift
//  Atlas
//

import Foundation

/// Checks a test before it goes to Apple: a test that can't start shouldn't
/// take the place of the one Apple allows.
enum PageTestReadiness {
    static func problems(_ draft: PageTestDraft, in snapshot: PageTestSnapshot) -> [PageTestProblem] {
        guard snapshot.liveVersion != nil else { return [.noLivePage] }
        guard !draft.versions.isEmpty else { return [.noVersions] }
        return draft.versions.compactMap { version in
            let title = draft.title(of: version)
            if let icon = version.icon, !snapshot.hasIcon(named: icon.name) {
                return .iconMissing(version: version.id, title: title, buildNumber: snapshot.buildNumber)
            }
            return version.news.isEmpty ? .nothingNew(version: version.id, title: title) : nil
        }
    }
}

//
//  ReviewPushViewModel+Version.swift
//  Atlas
//

import Foundation

// After a push of texts that go live with a version: what the done line
// says, and Submit for Review… when the version can go.
extension ReviewPushViewModel {
    /// The version whose texts this push sent, when every change went.
    var pushedVersion: ReviewPushVersion? {
        guard let version = editableVersion(), push.phase == .finished, push.failedCount == 0 else { return nil }
        let sent = push.items.contains { $0.status == .done && version.holds($0.change) }
        return sent ? version : nil
    }

    /// "Goes live after 1.4’s review."
    var versionDoneNote: String? {
        pushedVersion.map(Self.versionDoneNote)
    }

    static func versionDoneNote(_ version: ReviewPushVersion) -> String {
        String(
            localized: "Goes live after \(version.versionString)’s review.",
            comment: "kind:status · Review & Push, under a push of a version's texts"
        )
    }

    /// Submit for Review… shows: the texts went and a build is ready.
    var offersSubmit: Bool {
        pushedVersion?.canSubmit == true
    }
}

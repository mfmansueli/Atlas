//
//  ReviewPushViewModel+Version.swift
//  Atlas
//

import Foundation

// After a push of Store Page texts: whether people see them now or once
// their version is out, and Submit for Review… when the version can go.
extension ReviewPushViewModel {
    /// The version whose texts this push sent, when every change went.
    var pushedVersion: ReviewPushVersion? {
        guard let version = editableVersion(), push.phase == .finished, push.failedCount == 0 else { return nil }
        return sent(version.holds) ? version : nil
    }

    /// The push changed the App Store version's Promotional Text.
    private var sentLiveText: Bool { push.phase == .finished && sent(ListingChangeBuilder.isLiveText) }

    private func sent(_ isIncluded: (PendingChange) -> Bool) -> Bool {
        push.items.contains { $0.status == .done && isIncluded($0.change) }
    }

    /// "Goes live after 1.4’s review.", or for the App Store version's
    /// Promotional Text "On the App Store now.": Apple doesn't review it.
    var versionDoneNote: String? {
        guard sentLiveText else { return pushedVersion.map(Self.versionDoneNote) }
        guard let version = pushedVersion else {
            return String(
                localized: "On the App Store now.",
                comment: "kind:status · Review & Push, after a push of the App Store version's promotional text"
            )
        }
        return String(
            localized: "Promotional Text is on the App Store now. The rest goes live after \(version.versionString)’s review.",
            comment: "kind:status · Review & Push, after a push of a live promotional text with the next version's texts"
        )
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

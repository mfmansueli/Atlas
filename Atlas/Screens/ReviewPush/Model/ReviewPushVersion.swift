//
//  ReviewPushVersion.swift
//  Atlas
//

import Foundation

/// The selected app's version that can still change (Prepare for
/// Submission, or sent back by App Review), as its release model read it:
/// what a push of its texts waits on, and whether Submit for Review… can
/// follow the push.
struct ReviewPushVersion: Hashable, Sendable {
    var appID: StoreApp.ID
    var versionID: String
    var versionString: String
    /// A build is ready to go with it, so the Submit sheet can send it.
    var canSubmit: Bool

    /// The version of `status`, when it can still change.
    init?(_ status: ReleaseStatus, appID: StoreApp.ID) {
        guard status.phase == .prepare || status.phase == .rejected else { return nil }
        self.appID = appID
        versionID = status.version.id
        versionString = status.version.versionString
        canSubmit = status.builds.contains(where: \.isSelectable)
    }

    init(appID: StoreApp.ID, versionID: String, versionString: String, canSubmit: Bool) {
        self.appID = appID
        self.versionID = versionID
        self.versionString = versionString
        self.canSubmit = canSubmit
    }

    /// A Store Page text of this version that goes live with it: every
    /// version field but Promotional Text, which goes live when pushed.
    func holds(_ change: PendingChange) -> Bool {
        guard change.appID == appID, change.section == .storePage,
              change.id.hasPrefix("storePage.\(appID).version.\(versionID).")
        else { return false }
        return !change.id.hasSuffix(".\(ListingField.promotionalText.rawValue)")
    }
}

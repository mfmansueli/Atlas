//
//  ReviewSnapshot.swift
//  Atlas
//

import Foundation

/// Everything read for the Submit sheet besides the version and the
/// events: the submissions that aren't finished on one platform, and what
/// could go into the next one.
struct ReviewSnapshot: Hashable, Sendable {
    /// What can be left unread without stopping the sheet: Atlas says it
    /// couldn't read it instead of saying there's none.
    enum Part: Hashable, Sendable, CaseIterable {
        case purchases
        case pages
        case pageTests
        case messages
        case artwork
    }

    var platform: String?
    var submissions: [VersionSubmission] = []
    /// The version people have now, "1.3": what Apple tries things on that
    /// go without a version. Nil when the app was never approved.
    var liveVersion: String?
    var purchases: [ReviewPurchase] = []
    /// Pictures uploaded in the place of one Apple rejected
    /// (`PromotedPictureLedger`).
    var replacedPictureIDs: Set<String> = []
    /// The types with a purchase Apple approved before.
    var approvedTypes: Set<ReviewPurchaseType> = []
    var pages: [ReviewPage] = []
    var pageTests: [ProductPageExperiment] = []
    var messages: [ReviewMessage] = []
    var artwork: [ReviewArtwork] = []
    /// What pages and purchases are called, by each of their versions: a
    /// submission's items name only the version.
    var names: [ReviewItemPart: String] = [:]
    var unread: Set<Part> = []

    /// Custom pages, events and page tests are the iPhone and iPad app's.
    var takesPages: Bool { platform == nil || platform == StorePageVersion.iOSPlatform }

    /// The one with `versionID`, or the one with a version at all.
    func submission(with versionID: String?) -> VersionSubmission? {
        submissions.first { $0.versionID != nil && (versionID == nil || $0.versionID == versionID) }
    }

    /// The one without a version that Apple has.
    var withoutVersion: VersionSubmission? {
        submissions.first { $0.versionID == nil && $0.takesPlace }
    }

    /// Drafts nobody sent yet.
    var drafts: [VersionSubmission] { submissions.filter(\.isOpen) }

    func submission(containing part: ReviewItemPart) -> VersionSubmission? {
        submissions.first { $0.contains(part) }
    }
}

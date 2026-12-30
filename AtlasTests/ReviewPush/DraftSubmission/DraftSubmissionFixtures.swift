//
//  DraftSubmissionFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Queued changes of what can be in a draft submission.
enum DraftSubmissionFixtures {
    static let app = "lumen"

    static let eventItem = DraftSubmissionItem(id: "i-event", relationship: "appEvent", resourceID: "event")
    static let pageItem = DraftSubmissionItem(id: "i-page", relationship: "appCustomProductPageVersion", resourceID: "page-2")
    static let annualItem = DraftSubmissionItem(id: "i-annual", relationship: "subscriptionVersion", resourceID: "annual-2")
    static let versionItem = DraftSubmissionItem(id: "i-version", relationship: "appStoreVersion", resourceID: "v14")

    static func artwork(locale: String = "en-US") -> PendingChange {
        let push = InAppEventArtworkPush(
            localizationID: "l-\(locale)", kind: .card, isVideo: false, fileName: "card.png", fileSize: 10, path: "/tmp/card.png", previewFrameTimeCode: nil
        )
        return change("event.\(locale)", section: .inAppEvents, groupID: "event", requests: [push.request])
    }

    static func pageScreenshots(pageID: String = "page") -> PendingChange {
        let push = ProductPageScreenshotsPush(.init(
            appID: app, pageID: pageID, pageName: "Diary", currentDeepLink: nil, locale: "en-US", displayType: .iPhone, files: []
        ))
        return change("page.shots", section: .productPages, groupID: pageID, requests: [push.request])
    }

    static func appPreviews() -> PendingChange {
        AppPreviewHandChange.change(
            .init(appID: app, localizationID: "l-en", locale: "en-US", displayType: .iPhone, slots: [], deletedIDs: ["old"]),
            localeName: "English", liveCount: 1
        )
    }

    /// `owner` as in `InAppTextChangeBuilder`: `product.annual`.
    static func inAppText(_ owner: String, type: String = "subscriptionLocalizations") -> PendingChange {
        change(
            "storePage.\(app).inApp.\(owner).fr-FR.name", section: .storePage, requests: [PushRequest(method: .patch, path: "/v2/\(type)/l")]
        )
    }

    static func retention(_ requests: [PushRequest]) -> PendingChange {
        change(RetentionChangeBuilder.messageChangeID(appID: app, messageID: "message"), section: .subscriptionPricing, requests: requests)
    }

    static func change(_ id: String, section: AppWorkspaceSection, groupID: String? = nil, requests: [PushRequest]) -> PendingChange {
        PendingChange(id: id, appID: app, section: section, group: "Group", groupID: groupID, title: id, oldValue: "old", newValue: "new", requests: requests)
    }
}

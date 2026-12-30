//
//  DraftSubmissionOwnerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which queued changes Apple refuses while what they belong to is in a
/// draft submission.
@Suite("What a change in Review & Push belongs to")
struct DraftSubmissionOwnerTests {
    private typealias Fixtures = DraftSubmissionFixtures

    @Test("Pictures and videos of an event, a page and a version")
    func media() {
        #expect(DraftSubmissionOwner(Fixtures.artwork()) == .event("event"))
        #expect(DraftSubmissionOwner(Fixtures.pageScreenshots()) == .page("page"))
        #expect(DraftSubmissionOwner(Fixtures.appPreviews()) == .versionLanguage("l-en"))
    }

    @Test("In-App Texts, by product or group")
    func inAppTexts() {
        #expect(DraftSubmissionOwner(Fixtures.inAppText("product.annual")) == .subscription("annual"))
        #expect(DraftSubmissionOwner(Fixtures.inAppText("product.lifetime", type: "inAppPurchaseLocalizations")) == .inAppPurchase("lifetime"))
        #expect(DraftSubmissionOwner(Fixtures.inAppText("group.21", type: "subscriptionGroupLocalizations")) == .subscriptionGroup("21"))
    }

    @Test("A retention message counts when its words change, not when it only goes to another subscription")
    func retention() {
        let words = RetentionRequests.updateLocalization(id: "l", text: RetentionText(header: "Stay", body: "Half off"))
        let assign = RetentionRequests.assign(subscriptionID: "s", messageID: "message")
        #expect(DraftSubmissionOwner(Fixtures.retention([words])) == .retentionMessage("message"))
        #expect(DraftSubmissionOwner(Fixtures.retention([assign])) == nil)
        #expect(DraftSubmissionOwner(Fixtures.retention([RetentionRequests.createMessage(appID: "lumen", referenceName: "New"), words])) == nil)
    }

    @Test("Texts of a page or a listing, prices and a page this push creates are Apple's to take")
    func notAffected() {
        #expect(DraftSubmissionOwner(PushFixtures.listing("subtitle")) == nil)
        #expect(DraftSubmissionOwner(PushFixtures.price("BRA")) == nil)
        #expect(DraftSubmissionOwner(Fixtures.pageScreenshots(pageID: PushRequest.createdIDPlaceholder(type: "appCustomProductPages"))) == nil)
        var waiting = Fixtures.appPreviews()
        waiting.dependsOn = "newVersion"
        #expect(DraftSubmissionOwner(waiting) == nil)
    }
}

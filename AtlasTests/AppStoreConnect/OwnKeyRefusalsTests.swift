//
//  OwnKeyRefusalsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Pages are decided by Apple's answer to the person's own key, not by a
/// list: a 403 on what a page reads first, until Apple answers it.
@MainActor
@Suite("Own key refusals")
struct OwnKeyRefusalsTests {
    private let refusals = OwnKeyRefusals()
    private let appID: StoreApp.ID = "0450000001"
    private let keyID = "7QK2M8ZP1D"

    private func answer(_ status: Int, _ path: String, isRead: Bool = true) {
        refusals.note(isRefused: status == 403, isAccepted: (200..<300).contains(status), isRead: isRead, path: path, keyID: keyID)
    }

    @Test func aRefusedReadIsItsPage() {
        answer(403, "/v1/nominations")
        #expect(refusals.cannotRead(.nominations, appID: appID, keyID: keyID))
        #expect(!refusals.cannotRead(.reviews, appID: appID, keyID: keyID))
        #expect(!refusals.cannotRead(.nominations, appID: appID, keyID: "2X9R4HXF34"), "Another key's page isn't refused")
        #expect(!refusals.cannotRead(.nominations, appID: appID, keyID: nil))
    }

    @Test func thePageComesBackWhenAppleAnswers() {
        answer(403, "/v1/apps/\(appID)/customerReviews")
        #expect(refusals.cannotRead(.reviews, appID: appID, keyID: keyID))
        #expect(!refusals.cannotRead(.reviews, appID: "0450000003", keyID: keyID), "Only the app Apple refused")
        // A server error says nothing about the key.
        answer(500, "/v1/apps/\(appID)/customerReviews")
        #expect(refusals.cannotRead(.reviews, appID: appID, keyID: keyID))
        answer(200, "/v1/apps/\(appID)/customerReviews")
        #expect(!refusals.cannotRead(.reviews, appID: appID, keyID: keyID))
    }

    @Test func aSmallerReadDoesntCloseThePage() {
        answer(403, "/v1/apps/\(appID)/perfPowerMetrics")
        for section in AppWorkspaceSection.allCases {
            #expect(!refusals.cannotRead(section, appID: appID, keyID: keyID), "\(section.rawValue)")
        }
    }

    /// App Tags reads on its own: the other pages of App Information stay.
    @Test func aRefusedPageInsideASectionIsItsOwn() {
        let path = AppTagListRequest.path(appID: appID)
        answer(403, path)
        #expect(refusals.cannotRead(path: path, keyID: keyID))
        #expect(!refusals.cannotRead(path: path, keyID: nil))
        #expect(!refusals.cannotRead(.appInformation, appID: appID, keyID: keyID))
        answer(200, path)
        #expect(!refusals.cannotRead(path: path, keyID: keyID))
    }

    @Test func aRefusedChangeIsReadOnlyNotClosed() {
        answer(403, "/v1/subscriptionPrices", isRead: false)
        #expect(refusals.rolesToChange(.subscriptionPricing, keyID: keyID) == [.accountHolder, .admin, .appManager])
        #expect(!refusals.cannotRead(.subscriptionPricing, appID: appID, keyID: keyID))
        #expect(refusals.rolesToChange(.storePage, keyID: keyID) == nil)
        refusals.forget(keyID: keyID)
        #expect(refusals.rolesToChange(.subscriptionPricing, keyID: keyID) == nil)
    }

    /// Replies take another role than prices do, and the bar names it.
    @Test func theBarNamesTheRolesThePageTakes() throws {
        answer(403, "/v1/customerReviewResponses", isRead: false)
        let roles = try #require(refusals.rolesToChange(.reviews, keyID: keyID))
        #expect(roles == [.accountHolder, .admin, .customerSupport])
        let text = NeedsTeamKeyCopy.readOnly(roles)
        #expect(text.contains("Account Holder") && text.contains("Customer Support"))
        #expect(!text.contains("App Manager"))
        answer(201, "/v1/customerReviewResponses", isRead: false)
        #expect(refusals.rolesToChange(.reviews, keyID: keyID) == nil, "Works again once Apple answers")
    }

    /// A team key's 403 keeps the message each page already has.
    @Test func aTeamKeysRefusalsArentKept() async throws {
        let url = try #require(URL(string: "https://api.appstoreconnect.apple.com/v1/nominations?limit=50"))
        var own = TestKeys.credentials(keyID: keyID)
        refusals.note(statusCode: 403, method: "GET", url: url, credentials: own)
        await Task.yield()
        #expect(refusals.reads.isEmpty)
        own.kind = .individual
        refusals.note(statusCode: 403, method: "GET", url: url, credentials: own)
        await MCPTestFixtures.waitUntil { refusals.cannotRead(.nominations, appID: appID, keyID: keyID) }
        #expect(refusals.cannotRead(.nominations, appID: appID, keyID: keyID))
    }

    @Test(arguments: [
        ("/v1/subscriptionPrices/abc", AppWorkspaceSection.subscriptionPricing), ("/v1/inAppPurchasePriceSchedules", .subscriptionPricing),
        ("/v1/appStoreVersionLocalizations/1", .storePage), ("/v1/appInfoLocalizations/1", .storePage), ("/v1/appInfos/1", .appInformation),
        ("/v1/appTags/1", .appInformation),
        ("/v1/appCustomProductPageLocalizations", .productPages), ("/v1/appEvents/9", .inAppEvents), ("/v1/appScreenshots", .screenshots),
        ("/v1/customerReviewResponses", .reviews), ("/v1/nominations/3", .nominations),
    ])
    func aWriteBelongsToItsPage(path: String, section: AppWorkspaceSection) {
        #expect(AppWorkspaceSection.changed(byPath: path) == section)
    }

    @Test func aSubmissionBelongsToNoPage() {
        #expect(AppWorkspaceSection.changed(byPath: "/v1/reviewSubmissions") == nil)
    }
}

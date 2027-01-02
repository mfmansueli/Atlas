//
//  PendingChangeChangedSectionsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The sections a change writes: its own, and another that edits the same
/// thing.
@Suite("Changed sections")
struct PendingChangeChangedSectionsTests {
    private func change(_ id: String, _ section: AppWorkspaceSection, _ request: PushRequest) -> PendingChange {
        PendingChange(id: id, appID: "1", section: section, group: "", title: "", oldValue: "", newValue: "", requests: [request])
    }

    @Test func mostChangesWriteTheirSectionOnly() {
        #expect(PushFixtures.price("BRA").changedSections == [.subscriptionPricing])
        #expect(PushFixtures.listing("Subtitle").changedSections == [.storePage])
        #expect(PushFixtures.screenshot("German · Slot 3").changedSections == [.screenshots])
    }

    @Test func aPushsSectionsAreToldByApp() {
        let changes = [
            PushFixtures.price("BRA"), PushFixtures.listing("Subtitle"),
            PushFixtures.listing("Name", app: "habitat"), PushFixtures.price("USA", app: "tempo"),
        ]
        #expect(PendingChange.changedSections(by: changes, in: ["lumen", "habitat"]) == [
            "lumen": [.subscriptionPricing, .storePage], "habitat": [.storePage],
        ])
    }

    /// Queued from Pricing or from App Compliance.
    @Test(arguments: [AppWorkspaceSection.subscriptionPricing, .appInformation])
    func whereTheAppIsSoldIsInTwoSections(section: AppWorkspaceSection) {
        let territory = change("appAvailability.1.CHN", section, AppPriceAvailabilityRequests.territory("t-CHN", available: false))
        #expect(territory.changedSections == [.subscriptionPricing, .appInformation])
    }

    @Test func aProductsTextShowsInPricing() {
        let request = PushRequest(method: .patch, path: "/v1/subscriptionLocalizations/l1")
        #expect(change("storePage.1.inApp.s1.de-DE.name", .storePage, request).changedSections == [.storePage, .subscriptionPricing])
    }

    /// Retention has a message for each of the app's languages.
    @Test func aNewLanguageShowsInPricing() {
        let new = change("storePage.1.appInfo.i1.pl.new", .storePage, PushRequest(method: .post, path: "/v1/appInfoLocalizations"))
        #expect(new.changedSections == [.storePage, .subscriptionPricing])
        let edited = change("storePage.1.appInfo.i1.pl.name", .storePage, PushRequest(method: .patch, path: "/v1/appInfoLocalizations/l1"))
        #expect(edited.changedSections == [.storePage])
    }
}

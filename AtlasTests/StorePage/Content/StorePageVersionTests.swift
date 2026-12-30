//
//  StorePageVersionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The versions the pages list, and the one they're about when nobody
/// picked one.
@Suite("StorePageVersion")
struct StorePageVersionTests {
    private func version(_ id: String, _ state: ListingVersionState, daysAgo: Double) -> StorePageVersion {
        StorePageVersion(
            id: id,
            listingVersion: ListingVersion(id, state: state),
            platform: "IOS",
            createdDate: Date(timeIntervalSinceReferenceDate: 800_000_000 - daysAgo * 86400)
        )
    }

    @Test func thePickerListsNewestFirstWithOneLiveVersion() {
        let versions = [
            version("1.2", .readyForDistribution, daysAgo: 200),
            version("1.4", .prepareForSubmission, daysAgo: 1),
            version("1.3", .readyForDistribution, daysAgo: 60),
        ]
        #expect(StorePageVersion.pickerVersions(from: versions).map(\.id) == ["1.4", "1.3"])
    }

    @Test func theNewestEditableVersionIsPreferred() {
        let versions = [
            version("1.5", .waitingForReview, daysAgo: 1),
            version("1.4", .metadataRejected, daysAgo: 10),
            version("1.3", .readyForDistribution, daysAgo: 60),
        ]
        #expect(StorePageVersion.preferred(in: versions)?.id == "1.4")
    }

    @Test func theOneAppleHasComesBeforeTheLiveOne() {
        let versions = [version("1.5", .inReview, daysAgo: 1), version("1.3", .readyForDistribution, daysAgo: 60)]
        #expect(StorePageVersion.preferred(in: versions)?.id == "1.5")
        #expect(StorePageVersion.preferred(in: [versions[1]])?.id == "1.3")
        #expect(StorePageVersion.preferred(in: []) == nil)
    }

    /// One in a state Atlas doesn't know is the next one only when it's
    /// newer than what's out.
    @Test func anOldVersionInAnUnknownStateIsntPreferred() {
        let versions = [version("1.2", .unknown, daysAgo: 1), version("1.3", .readyForDistribution, daysAgo: 60)]
        #expect(StorePageVersion.preferred(in: versions)?.id == "1.3")
        #expect(StorePages.pair(on: "IOS", in: versions).next == nil)
        let newer = [version("1.4", .unknown, daysAgo: 1), version("1.3", .readyForDistribution, daysAgo: 60)]
        #expect(StorePageVersion.preferred(in: newer)?.id == "1.4")
    }

    @Test func appStoreConnectOpensOnTheAppsDistributionPage() {
        #expect(AppStoreConnectWebPage.distribution(appID: "0450000001").absoluteString
            == "https://appstoreconnect.apple.com/apps/0450000001/distribution")
    }
}

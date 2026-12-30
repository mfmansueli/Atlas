//
//  SampleRatingsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The Sample App's stars: Reviews and the App Store preview say the same,
/// and no country is still to answer.
@Suite("Sample App · ratings", .sampleStage)
struct SampleRatingsTests {
    @Test func everyCountryAnswersInTheSample() {
        let asked = Set(["US", "SE", "PT", "IL"])
        #expect(SampleReviewsData.ratings(in: asked).status(inCountry: "PT") == .unknown, "A scene leaves the others to ask")
        SampleStage.open()
        defer { SampleStage.close() }
        let ratings = SampleReviewsData.ratings(in: asked)
        #expect(asked.allSatisfy { ratings.status(inCountry: $0) != .unknown })
        #expect(ratings.status(inCountry: "PT") == .unrated)
    }

    @Test func theStorePreviewShowsWhatReviewsShows() async {
        SampleStage.open()
        defer { SampleStage.close() }
        let reviews = SampleReviewsData.ratings(in: ["US"])
        let preview = await StoreRatingLookup(cache: nil).ratings(appID: SampleApps.AppID.lumen, countries: ["US"])
        #expect(preview.status(inCountry: "US") == reviews.status(inCountry: "US"))
        #expect(preview.count(inCountry: "US") == reviews.count(inCountry: "US"))
    }
}

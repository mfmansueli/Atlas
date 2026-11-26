//
//  StoreArtworkRulesTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// Board 78's In search mark.
@Suite("Store artwork rules")
struct StoreArtworkRulesTests {
    @Test func screenshotsOneToThreeOnIPhoneAreInSearch() {
        #expect((0..<5).map { StoreArtworkRules.marksInSearch(keptIndex: $0, display: .iPhone) } == [true, true, true, false, false])
        #expect(!StoreArtworkRules.marksInSearch(keptIndex: nil, display: .iPhone), "A deleted one isn't")
        #expect(!StoreArtworkRules.marksInSearch(keptIndex: 0, display: .iPad))
        #expect(!StoreArtworkRules.marksInSearch(keptIndex: 0, display: .mac))
    }
}
#endif

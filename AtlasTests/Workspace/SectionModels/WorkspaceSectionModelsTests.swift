//
//  WorkspaceSectionModelsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@MainActor
@Suite("WorkspaceSectionModels")
struct WorkspaceSectionModelsTests {
    @Test func theSameAppGetsTheSameModels() {
        let store = WorkspaceSectionModels()
        let first = store.models(for: "1")
        first.didLoad(.storePage, refreshCount: 0)
        #expect(store.models(for: "1") === first)
        #expect(!store.models(for: "1").needsLoad(.storePage, refreshCount: 0))
    }

    @Test func eachAppHasItsOwnModels() {
        let store = WorkspaceSectionModels()
        store.models(for: "1").didLoad(.storePage, refreshCount: 0)
        #expect(store.models(for: "2") !== store.models(for: "1"))
        #expect(store.models(for: "2").needsLoad(.storePage, refreshCount: 0))
    }

    @Test func theAppOpenedLongestAgoIsDroppedPastTheLimit() {
        let store = WorkspaceSectionModels(appLimit: 2)
        let first = store.models(for: "1")
        _ = store.models(for: "2")
        _ = store.models(for: "3")
        #expect(store.keptAppIDs == ["2", "3"])
        #expect(store.models(for: "1") !== first)
    }

    @Test func openingAnAppAgainKeepsItOverOlderOnes() {
        let store = WorkspaceSectionModels(appLimit: 2)
        let first = store.models(for: "1")
        _ = store.models(for: "2")
        _ = store.models(for: "1")
        _ = store.models(for: "3")
        #expect(store.keptAppIDs == ["1", "3"])
        #expect(store.models(for: "1") === first)
    }

    /// The menu bar looks at every app each time it's drawn: with more apps
    /// than are kept, the open one's version card went away.
    @Test func lookingAtEveryAppKeepsTheOpenOne() {
        let store = WorkspaceSectionModels(appLimit: 2)
        let open = store.models(for: "1")
        for appID in ["2", "3", "4", "5", "6", "7"] {
            #expect(store.keptAppInformation(for: appID) == nil)
        }
        #expect(store.keptAppIDs == ["1"])
        #expect(store.keptModels(for: "1") === open)
    }

    @Test func aLimitBelowOneStillKeepsTheOpenApp() {
        let store = WorkspaceSectionModels(appLimit: 0)
        let first = store.models(for: "1")
        #expect(store.models(for: "1") === first)
    }

    @Test func theClockAndAgeReachEachAppsModels() {
        var now = Date(timeIntervalSince1970: 1_000_000)
        let store = WorkspaceSectionModels(maximumAge: 60) { now }
        store.models(for: "1").didLoad(.screenshots, refreshCount: 0)
        now += 61
        #expect(store.models(for: "1").needsLoad(.screenshots, refreshCount: 0))
    }

    /// Every app's other sections keep what they have, not only the open
    /// one's.
    @Test func aPushLeavesWhatItDidntChange() {
        let store = WorkspaceSectionModels()
        for appID in ["lumen", "habitat"] {
            store.models(for: appID).didLoad(.storePage, refreshCount: 0)
            store.models(for: appID).didLoad(.reviews, refreshCount: 0)
        }
        store.prepareRefresh(.pushed(["lumen": [.storePage]]), after: 0)
        #expect(store.models(for: "lumen").needsLoad(.storePage, refreshCount: 1))
        #expect(!store.models(for: "lumen").needsLoad(.reviews, refreshCount: 1))
        #expect(!store.models(for: "habitat").needsLoad(.storePage, refreshCount: 1))
        store.prepareRefresh(.everything, after: 1)
        #expect(store.models(for: "habitat").needsLoad(.storePage, refreshCount: 2))
        #expect(store.models(for: "lumen").needsLoad(.reviews, refreshCount: 2))
    }
}

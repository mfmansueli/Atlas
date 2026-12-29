//
//  OverviewPutOffStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Not Now hides a row for two weeks, in this app only, and Undo brings it
/// back.
@MainActor
@Suite("Overview · Not Now")
struct OverviewPutOffStoreTests {
    @Test func aRowComesBackAfterTwoWeeksOrWithUndo() {
        let store = OverviewPutOffStore(defaults: nil)
        store.now = { OverviewTestSupport.now }
        store.putOff("price", appID: "alba")
        #expect(store.isPutOff("price", appID: "alba"))
        #expect(!store.isPutOff("price", appID: "lumen"))
        #expect(!store.isPutOff("subtitle", appID: "alba"))
        store.now = { OverviewTestSupport.now.addingTimeInterval(13 * 86400) }
        #expect(store.isPutOff("price", appID: "alba"))
        store.now = { OverviewTestSupport.now.addingTimeInterval(14 * 86400) }
        #expect(!store.isPutOff("price", appID: "alba"))
        store.putOff("price", appID: "alba")
        store.bringBack("price", appID: "alba")
        #expect(!store.isPutOff("price", appID: "alba"))
    }

    @Test func itOutlivesTheApp() throws {
        let name = "OverviewPutOff.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        OverviewPutOffStore(defaults: defaults).putOff("price", appID: "alba")
        #expect(OverviewPutOffStore(defaults: defaults).isPutOff("price", appID: "alba"))
    }
}

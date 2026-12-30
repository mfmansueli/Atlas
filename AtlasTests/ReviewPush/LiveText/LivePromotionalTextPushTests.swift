//
//  LivePromotionalTextPushTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The App Store version's Promotional Text: its own row, pushed alone
/// without waiting for a version, on the App Store as soon as it's pushed.
@MainActor
@Suite("Push the App Store version's Promotional Text")
struct LivePromotionalTextPushTests {
    private let queue = ChangeQueue()
    private let appID = StorePageContentFixtures.app.id

    /// "New today." in the live 1.9's English page.
    private func change() throws -> PendingChange {
        let live = StorePageContentFixtures.liveOnly
        var listing = live.listing()
        listing.edit(.promotionalText, in: .englishUS, to: "New today.")
        var builder = ListingChangeBuilder(appID: appID, ids: live.ids, versionString: "1.9")
        builder.isLive = true
        return try #require(builder.changes(for: listing).first)
    }

    /// What App Store Connect has now, as the conflict check reads it.
    private func remote(_ change: PendingChange, value: String?) throws -> [String: Data] {
        let check = try #require(change.conflictCheck)
        let body = try JSONSerialization.data(withJSONObject: ["data": ["attributes": ["promotionalText": value ?? ""]]])
        return [check.path: body]
    }

    private func viewModel(_ transport: FakePushTransport) -> ReviewPushViewModel {
        let push = PushController(queue: queue, history: PushHistory(), transport: transport)
        return ReviewPushViewModel(queue: queue, push: push, selectedAppID: appID, appName: { _ in "Lumen Journal" })
    }

    @Test func itsRowSaysItsOnTheAppStore() throws {
        let change = try change()
        #expect(change.group == "Store Page · English (U.S.) · On the App Store")
        #expect(change.title == "Promotional Text", "The heading says which language")
        #expect(change.dependsOn == nil)
        #expect(ListingChangeBuilder.isLiveText(change))
        #expect(!change.restoreRequests.isEmpty, "Activity can put the old one back")
    }

    @Test func itGoesAloneWhileTheNextVersionWaits() async throws {
        let change = try change()
        let store = StoreVersionStore(queue: queue)
        store.note(StoreVersionFixtures.livePages, for: appID)
        store.startNextVersion(for: appID)
        let version = try #require(store.context(for: appID)?.next.local)
        let subtitle = StoreVersionFixtures.text("Reflect every week", for: version)
        queue.upsert(contentsOf: [change, subtitle])

        let transport = try FakePushTransport(remote: remote(change, value: change.conflictCheck?.expected))
        let viewModel = viewModel(transport)
        viewModel.startPush([change])
        await viewModel.push.waitUntilFinished()

        #expect(transport.sent.map(\.path) == ["/v1/appStoreVersionLocalizations/vl19-en"], "No version is created for it")
        #expect(!queue.changes.contains { $0.id == change.id })
        #expect(queue.changes.contains { $0.id == subtitle.id })
        #expect(viewModel.versionDoneNote == "On the App Store now.")
        #expect(!viewModel.offersSubmit)
    }

    @Test func aTextChangedInAppStoreConnectIsAConflict() async throws {
        let change = try change()
        queue.upsert(change)
        let transport = try FakePushTransport(remote: remote(change, value: "Someone else’s"))
        let viewModel = viewModel(transport)
        viewModel.startPush([change])
        await viewModel.push.waitUntilFinished()
        #expect(viewModel.push.items.first?.status == .conflict)
        #expect(transport.sent.isEmpty)
        #expect(viewModel.versionDoneNote == nil)
    }

    /// The next version's Promotional Text comes out with it.
    @Test func theNextVersionsGoesLiveWithIt() throws {
        let next = StorePageContentFixtures.editable
        var listing = next.listing()
        listing.edit(.promotionalText, in: .englishUS, to: "New soon.")
        let change = try #require(ListingChangeBuilder(appID: appID, ids: next.ids, versionString: "2.0").changes(for: listing).first)
        #expect(!ListingChangeBuilder.isLiveText(change))
        #expect(change.group == "Store Page · Version 2.0")
        #expect(ReviewPushVersion(appID: appID, versionID: "v2", versionString: "2.0", canSubmit: true).holds(change))
    }
}

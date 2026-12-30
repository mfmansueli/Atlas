//
//  AppTagsPushTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The last check before a tag shows or hides: every page of Apple's list,
/// right before the write. The last one shown and one Apple took off are
/// never sent.
@MainActor
@Suite("App Tags push")
struct AppTagsPushTests {
    private typealias Support = AppTagsTestSupport
    private let two = [Support.meditation, Support.journaling]
    private let queue = ChangeQueue()

    private func push(_ changes: [PendingChange], apple: String, extra: [String: Data] = [:]) async -> (PushController, FakePushTransport) {
        let transport = FakePushTransport(remote: extra.merging([Support.listPath: Data(apple.utf8)]) { $1 })
        queue.upsert(contentsOf: changes)
        let push = PushController(queue: queue, history: PushHistory(), transport: transport)
        push.push(queue.changes(for: Support.appID))
        await push.waitUntilFinished()
        return (push, transport)
    }

    private func reason(_ push: PushController) -> String? {
        if case let .notSent(reason) = push.items.first?.status { return reason }
        return nil
    }

    @Test func aHideReadsTheListThenGoes() async {
        let (push, transport) = await push([Support.change(Support.meditation, toShown: false, among: two)], apple: Support.page(two))
        #expect(transport.fetched == [Support.listPath])
        #expect(transport.sent.map(\.path) == ["/v1/appTags/t1"])
        #expect(transport.sent.first?.method == .patch)
        #expect(push.items.first?.status == .done)
        #expect(queue.changes(for: Support.appID).isEmpty)
    }

    /// Someone hid the other one in App Store Connect meanwhile.
    @Test func theLastOneShownIsntSent() async {
        let apple = Support.page([Support.meditation, Support.tag("t2", "Journaling", shown: false)])
        let (push, transport) = await push([Support.change(Support.meditation, toShown: false, among: two)], apple: apple)
        #expect(transport.sent.isEmpty)
        #expect(reason(push)?.contains("Meditation is the last tag shown") == true, "\(String(describing: push.items.first?.status))")
        #expect(queue.changes(for: Support.appID).count == 1, "It stays in Review & Push")
    }

    @Test func aTagAppleTookOffIsntSent() async {
        let (push, transport) = await push([Support.change(Support.meditation, toShown: false, among: two)], apple: Support.page([Support.journaling]))
        #expect(transport.sent.isEmpty)
        #expect(reason(push)?.contains("doesn’t have Meditation") == true, "\(String(describing: push.items.first?.status))")
    }

    @Test func everyPageOfTheListCounts() async {
        let next = "https://api.appstoreconnect.apple.com/v1/apps/\(Support.appID)/appTags?cursor=2"
        let (push, transport) = await push(
            [Support.change(Support.meditation, toShown: false, among: two)],
            apple: Support.page([Support.meditation], next: next), extra: [next: Data(Support.page([Support.journaling]).utf8)]
        )
        #expect(transport.fetched == [Support.listPath, next])
        #expect(push.items.first?.status == .done)
    }

    /// Apple's list may not show the first change yet: what this push did
    /// counts, so two hides never add up to none.
    @Test func whatThisPushDidCounts() async {
        let three = two + [Support.mood]
        let changes = [
            Support.change(Support.meditation, toShown: false, among: three, at: 1), Support.change(Support.journaling, toShown: false, among: three, at: 2),
        ]
        let apple = Support.page([Support.meditation, Support.journaling, Support.tag("t3", "Mood Tracking", shown: false)])
        let (_, transport) = await push(changes, apple: apple)
        #expect(transport.sent.map(\.path) == ["/v1/appTags/t1"])
        #expect(queue.changes(for: Support.appID).map(\.appTag?.name) == ["Journaling"])
    }

    /// One already that way changes nothing, so it's sent, not a conflict.
    @Test func aTagAppleAlreadyHasThatWayGoes() async {
        let apple = Support.page([Support.tag("t1", "Meditation", shown: false), Support.journaling])
        let (push, transport) = await push([Support.change(Support.meditation, toShown: false, among: two)], apple: apple)
        #expect(transport.sent.count == 1)
        #expect(push.items.first?.status == .done)
    }

    @Test func tagsShowBeforeOthersHide() async {
        let tags = [Support.meditation, Support.tag("t2", "Journaling", shown: false)]
        let hide = Support.change(Support.meditation, toShown: false, among: tags, at: 1)
        let show = Support.change(tags[1], toShown: true, among: tags, at: 2)
        #expect(AppTagPushOrder.sorted([hide, show]).map(\.id) == [show.id, hide.id])
        let (_, transport) = await push([hide, show], apple: Support.page(tags))
        #expect(transport.sent.map(\.path) == ["/v1/appTags/t2", "/v1/appTags/t1"])
    }

    @Test func tagsOfOneAppGoOneAfterAnother() {
        let changes = [Support.change(Support.meditation, toShown: false, among: two), Support.change(Support.journaling, toShown: false, among: two)]
        #expect(PushSchedule.waits(for: changes)[1] == [0])
    }
}

//
//  AppTagReviewNoteTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "Apple may change the tags." under App Tags in Review & Push, only when
/// the same push changes the English (U.S.) texts Apple makes them from.
@MainActor
@Suite("App Tags in Review & Push")
struct AppTagReviewNoteTests {
    private typealias Support = AppTagsTestSupport
    private let hide = Support.change(Support.meditation, toShown: false, among: [Support.meditation, Support.journaling])

    private func text(_ id: String, appID: StoreApp.ID = Support.appID) -> PendingChange {
        PendingChange(
            id: "storePage.\(appID).\(id)", appID: appID, section: .storePage, group: "Store Page · Version 1.4", title: "Text",
            oldValue: "Before", newValue: "After", requests: []
        )
    }

    private func groups(_ changes: [PendingChange]) -> [ReviewChangeGroup] {
        let queue = ChangeQueue(changes: changes)
        let push = PushController(queue: queue, history: PushHistory(), transport: FakePushTransport())
        return ReviewPushViewModel(queue: queue, push: push, selectedAppID: Support.appID) { _ in "Lumen Journal" }.appGroups.flatMap(\.groups)
    }

    @Test func theTagsHaveTheirOwnHeading() throws {
        let group = try #require(groups([hide]).first)
        #expect(group.title == "App Information · App Tags")
        #expect(group.changes.map(\.title) == ["Hide Meditation in the United States"])
        #expect(group.shownNote == nil)
        #expect(group.countText == "1 change")
    }

    @Test(arguments: ["version.v14.en-US.description", "version.v14.en-US.keywords", "appInfo.info-1.en-US.name", "version.v14.en-US.new"])
    func englishTextsInTheSamePushSaySo(id: String) {
        let shown = groups([text(id), hide])
        #expect(shown.last?.shownNote == "Apple may change the tags.")
        #expect(shown.last?.noteSymbol == "info.circle", "It isn’t about a date")
        #expect(shown.first?.noteSymbol == "calendar")
        #expect(shown.first?.shownNote == nil, "Only under the tags")
    }

    @Test(arguments: ["version.v14.de-DE.description", "version.v14.en-US.supportUrl", "appInfo.info-1.en-US.privacyPolicyUrl", "inApp.annual.en-US.name"])
    func whatAppleDoesntReadDoesnt(id: String) {
        #expect(groups([text(id), hide]).last?.shownNote == nil)
    }

    @Test func anotherAppsTextsDont() {
        let other = text("version.v14.en-US.description", appID: "another")
        #expect(AppTagReviewNote.text(for: [hide], pushing: [other, hide]) == nil)
        #expect(AppTagReviewNote.text(for: [other], pushing: [other, hide]) == nil)
    }
}

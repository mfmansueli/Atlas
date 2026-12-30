//
//  AppTagsTableTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Tags with what's queued on top: which shows, which is the last one, and
/// the change that hides or shows one.
@Suite("App Tags table")
struct AppTagsTableTests {
    private typealias Support = AppTagsTestSupport
    private let all = [Support.meditation, Support.journaling, Support.mood]

    @Test func aQueuedChangeShowsOnItsTag() {
        let table = Support.table(all, changes: [Support.change(Support.meditation, toShown: false, among: all)])
        #expect(table.rows.map(\.isShown) == [false, true, true])
        #expect(table.shown.map(\.name) == ["Journaling", "Mood Tracking"])
        #expect(table.isPending("t1"))
        #expect(!table.isPending("t2"))
    }

    @Test func theChangeSaysWhatItDoesAndCanBePutBack() throws {
        let written = try #require(Support.table(all).change("t1", toShown: false, source: .you))
        let change = try #require(written.change)
        #expect(change.id == written.id)
        #expect(change.title == "Hide Meditation in the United States")
        #expect(change.group == "App Information · App Tags")
        #expect(change.oldValue == "Shown")
        #expect(change.newValue == "Hidden")
        let request = try #require(change.requests.first)
        #expect(request.method == .patch)
        #expect(request.path == "/v1/appTags/t1")
        #expect(AppInformationTestSupport.attributes(request)["visibleInAppStore"] as? Bool == false)
        #expect(change.conflictCheck?.path == Support.listPath)

        let restored = try #require(change.restoring())
        #expect(AppTagWrite(restored) == AppTagWrite(tagID: "t1", isShown: true))
        #expect(restored.appTag?.name == "Meditation", "Putting it back is checked like any tag change")
        #expect(restored.conflictCheck == change.conflictCheck)
    }

    @Test func applesOwnStateIsNoChange() throws {
        let hidden = Support.change(Support.meditation, toShown: false, among: all)
        let written = try #require(Support.table(all, changes: [hidden]).change("t1", toShown: true, source: .you))
        #expect(written.change == nil)
        #expect(written.id == hidden.id)
    }

    @Test func theLastOneShownStays() {
        let tags = [Support.journaling, Support.tag("t3", "Mood Tracking", shown: false)]
        let table = Support.table(tags)
        #expect(table.isLast("t2"))
        #expect(!table.isLast("t3"))
        #expect(table.change("t2", toShown: false, source: .you) == nil)
        #expect(table.change("t3", toShown: true, source: .you)?.change != nil)
    }

    @Test func whatIsQueuedCountsForTheLastOne() {
        let two = [Support.meditation, Support.journaling]
        let table = Support.table(two, changes: [Support.change(Support.meditation, toShown: false, among: two)])
        #expect(table.isLast("t2"))
        #expect(table.change("t2", toShown: false, source: .you) == nil)
    }

    @Test func oneOfTheSuggestedOnesIsKeptWhenTheyAreAllOfThem() {
        let table = Support.table(all)
        #expect(table.kept(ofHiding: ["Meditation", "Journaling"]) == nil)
        #expect(table.kept(ofHiding: ["Meditation", "Journaling", "Mood Tracking"]) == "Mood Tracking")
        #expect(table.kept(ofHiding: []) == nil)
    }

    @Test func aTagIsFoundWhateverItsCase() {
        #expect(Support.table(all).row(named: " mood tracking ")?.id == "t3")
        #expect(Support.table(all).row(named: "Sleep") == nil)
    }
}

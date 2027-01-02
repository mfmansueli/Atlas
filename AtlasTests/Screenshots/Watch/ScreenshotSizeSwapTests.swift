//
//  ScreenshotSizeSwapTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// An Apple Watch size change in Review & Push: one group for every
/// language, counted once (README-DS §33).
@MainActor
@Suite("Apple Watch size change · review")
struct ScreenshotSizeSwapTests {
    private typealias Fixtures = WatchSizeLanguagesFixtures

    private let plan = Fixtures.plan(Fixtures.changed(), live: Fixtures.oldLive)

    private var restoring: ScreenshotPushPlan {
        Fixtures.plan(Fixtures.pushed, live: Fixtures.newLive, state: ScreenshotPushState(restores: Fixtures.draft().requests))
    }

    @Test func itAddsOneSizeAndTakesOffTheOther() throws {
        let swap = try #require(plan.sizeSwap)
        let adding = try #require(swap.adding)
        #expect(adding.size == Fixtures.newSize)
        #expect(adding.count == 6)
        #expect(adding.shares.map(\.locale.code) == Fixtures.locales)
        #expect(swap.leaving.map(\.size) == [Fixtures.oldSize])
        #expect(swap.leaving.map(\.count) == [6])
        #expect(swap.addsFirst)
        #expect(!swap.isRestore)
    }

    @Test func theOldSetIsntCountedAgain() {
        #expect(plan.items.count == 12)
        #expect(plan.countedItems.count == 6)
    }

    @Test func itsWords() throws {
        let swap = try #require(plan.sizeSwap)
        let text = ScreenshotSizeSwapText(swap: swap)
        let (adding, leaving) = try (#require(swap.adding), #require(swap.leaving.first))
        #expect(text.adds(adding) == "Adds 6 at 422 × 514 px")
        #expect(text.addsPill() == "New")
        #expect(text.takesOff(leaving) == "Takes off 6 at 396 × 484 px")
        #expect(text.takesOffDetail(leaving) == "The set you have now, in the same 3 languages")
        #expect(text.orderTitle == "The new set goes up first")
        #expect(text.orderDetail == "The old one comes off only when every new screenshot has arrived. If one fails, the old set stays.")
        #expect(text.addsSpoken(adding) == "New: adds 6 screenshots at 422 by 514 pixels")
        #expect(ScreenshotSizeSwapText.comesOffSpoken(leaving.count, at: leaving.size) == "Comes off: 6 screenshots at 396 by 484 pixels")
    }

    @Test func goingBackSaysSo() throws {
        let swap = try #require(restoring.sizeSwap)
        #expect(swap.isRestore)
        #expect(swap.addsFirst)
        let text = ScreenshotSizeSwapText(swap: swap)
        let (adding, leaving) = try (#require(swap.adding), #require(swap.leaving.first))
        #expect(text.adds(adding) == "Brings back 6 at 396 × 484 px")
        #expect(text.takesOff(leaving) == "Takes off 6 at 422 × 514 px")
        #expect(text.takesOffDetail(leaving) == "Added by the push of \(WatchSizeText.day(Fixtures.pushDate))")
        #expect(text.orderTitle == "The previous set goes up first")
        #expect(restoring.countedItems.count == 6)
    }

    /// Everything went up before, and only the old size is left.
    @Test func onlyTheOldSetIsLeft() throws {
        let live = LiveScreenshots(screenshotSets: Fixtures.newLive.screenshotSets + Fixtures.oldLive.screenshotSets)
        let plan = Fixtures.plan(Fixtures.changed(), live: live)
        let swap = try #require(plan.sizeSwap)
        #expect(swap.adding == nil)
        #expect(swap.leaving.map(\.count) == [6])
        #expect(plan.countedItems.count == 6)
    }

    @Test func aChangeAtTheSameSizeIsntASwap() {
        var document = Fixtures.pushed
        var set = document.handSetOrStart(locale: "ja", displayType: .watch, live: Fixtures.newLive)
        set.replace(position: 0, with: ScreenshotHandTestFiles.file("another", size: Fixtures.newSize))
        document.setHandSet(set, locale: "ja", displayType: .watch)
        let plan = Fixtures.plan(document, live: Fixtures.newLive)
        #expect(!plan.items.isEmpty)
        #expect(plan.sizeSwap == nil)
        #expect(plan.countedItems == plan.items)
    }
}
#endif

//
//  DevicePreviewTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The two pages Preview can show, and what a push changes between them.
@Suite("Preview · now and after the push")
struct DevicePreviewTests {
    private typealias Fixtures = DevicePreviewTestFixtures

    @Test func withNothingWaitingThereIsOnePage() {
        let preview = Fixtures.preview(Fixtures.shots("a", "b"))
        #expect(!preview.hasChanges)
        #expect(preview.now == preview.after)
        #expect(preview.page(.now) == preview.page(.after))
        #expect(preview.after.shots.map(\.position) == [1, 2])
        #expect(preview.images.count == 2, "Each image once")
    }

    @Test func newScreenshotsAreMarkedAfterThePushOnly() {
        var shots = Fixtures.shots("a", "b", "c")
        shots.cells[0] = Fixtures.cell(0, state: .handReplaced, image: .hand(Fixtures.file("new")), live: shots.live[0])
        shots.cells.append(Fixtures.cell(3, state: .handNew, image: .hand(Fixtures.file("added"))))
        let preview = Fixtures.preview(shots, waiting: [.subtitle: "Focus, with a soft tap"])
        #expect(preview.changes.newShots == 2)
        #expect(preview.changes.texts == [.subtitle])
        #expect(preview.changes.count == 3)
        #expect(preview.after.shots.map(\.isNew) == [true, false, false, true])
        #expect(preview.after.texts.subtitle == "Focus, with a soft tap")
        #expect(preview.now.shots.map(\.image) == shots.live.map(CellImageSource.live))
        #expect(preview.now.shots.allSatisfy { !$0.isNew })
        #expect(preview.now.texts == Fixtures.texts)
    }

    @Test func aDeletedScreenshotLeavesThePage() {
        var shots = Fixtures.shots("a", "b")
        shots.cells[1] = Fixtures.cell(100, state: .willBeDeleted, live: shots.live[1])
        let preview = Fixtures.preview(shots)
        #expect(preview.after.shots.count == 1)
        #expect(preview.now.shots.count == 2)
        #expect(preview.changes.removedShots == 1)
        #expect(preview.changes.count == 1)
    }

    @Test func aNewOrderIsOneChange() {
        var shots = Fixtures.shots("a", "b", "c")
        shots.cells = [2, 0, 1].enumerated().map { Fixtures.cell($0.offset, live: shots.live[$0.element]) }
        let preview = Fixtures.preview(shots)
        #expect(preview.changes.isReordered)
        #expect(preview.changes.count == 1)
        #expect(preview.now.shots.map(\.image) == shots.live.map(CellImageSource.live))
    }

    @Test func oneScreenshotWithOnlyANewCaptionSaysItsPlace() {
        var shots = Fixtures.shots("a", "b", "c")
        shots.cells[1] = Fixtures.cell(1, state: .notPushed, image: .hand(Fixtures.file("caption")), live: shots.live[1])
        #expect(Fixtures.preview(shots).changes.captionShot == nil)
        #expect(Fixtures.preview(shots, hasOnlyNewCaption: { _ in true }).changes.captionShot == 2)
    }

    /// As the App Store does for a language without screenshots.
    @Test func aLanguageWithoutScreenshotsShowsThePrimarys() {
        let preview = Fixtures.preview(DevicePreview.Shots(), primary: Fixtures.shots("a", "b"))
        #expect(preview.now.isBorrowed)
        #expect(preview.after.isBorrowed)
        #expect(preview.after.shots.count == 2)
        #expect(!preview.hasChanges)
    }

    @Test func anAppWithoutScreenshotsHasAnEmptyPage() {
        let preview = Fixtures.preview(DevicePreview.Shots())
        #expect(preview.after.shots.isEmpty)
        #expect(!preview.after.isBorrowed)
        #expect(!preview.hasChanges)
    }

    @Test func aTextThatIsTheSameIsNoChange() {
        #expect(!Fixtures.preview(Fixtures.shots("a"), waiting: [.name: "Quiet Timer"]).hasChanges)
    }

    @Test func voiceOverReadsThePageAndEachScreenshot() {
        var ratings = StoreRatings.unchecked
        ratings.record(.rated(4.7), count: 12, inCountry: "US")
        let page = Fixtures.preview(Fixtures.shots("a")).after
        #expect(
            page.accessibilityText(on: .watch, rating: DevicePageRating(ratings: ratings, locale: .englishUS))
                == "App Store page on Apple Watch. Quiet Timer, A timer for your wrist, \(4.7.formatted()) stars, 12 ratings"
        )
        let image = CellImageSource.live(Fixtures.live("a"))
        #expect(DevicePageShot(position: 1, image: image).accessibilityText(of: 5) == "Screenshot 1 of 5")
        #expect(DevicePageShot(position: 1, image: image, isNew: true).accessibilityText(of: 5) == "Screenshot 1 of 5, not pushed")
    }
}

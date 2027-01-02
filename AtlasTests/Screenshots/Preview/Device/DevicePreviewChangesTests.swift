//
//  DevicePreviewChangesTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The line that counts what a push changes, in README-DS §31's words.
@Suite("Preview · the line that counts the changes")
struct DevicePreviewChangesTests {
    @Test func screenshotsAndATextReadAsOneSentenceEach() {
        let changes = DevicePreviewChanges(newShots: 2, texts: [.subtitle])
        #expect(changes.count == 3)
        #expect(changes.afterNote == "Outlined: 2 new screenshots. The subtitle is new too.")
    }

    @Test func oneScreenshotIsSingular() {
        #expect(DevicePreviewChanges(newShots: 1).afterNote == "Outlined: 1 new screenshot.")
    }

    @Test func aNewCaptionNamesItsScreenshotOnBothSides() {
        let changes = DevicePreviewChanges(newShots: 1, captionShot: 2)
        #expect(changes.afterNote == "Outlined: screenshot 2, with its new caption.")
        #expect(changes.nowNote(isOnAppStore: true) == "What people see today. Screenshot 2 still has its old caption.")
        #expect(changes.nowNote(isOnAppStore: false) == "Screenshot 2 still has its old caption.", "Nobody sees a version that isn't out")
    }

    @Test func textsAloneDontSayToo() {
        #expect(DevicePreviewChanges(texts: [.name]).afterNote == "The name is new.")
        #expect(DevicePreviewChanges(texts: [.description]).afterNote == "The description is new.")
        #expect(DevicePreviewChanges(texts: [.name, .subtitle]).afterNote == "The texts are new.")
    }

    @Test func whatLeavesAndTheOrderAreSaid() {
        let changes = DevicePreviewChanges(removedShots: 1, isReordered: true)
        #expect(changes.afterNote == "1 screenshot leaves the page. The screenshots are in a new order.")
        #expect(changes.count == 2)
    }

    @Test func nothingChangedIsEmpty() {
        #expect(DevicePreviewChanges().isEmpty)
        #expect(DevicePreviewChanges().nowNote(isOnAppStore: false) == nil)
    }
}

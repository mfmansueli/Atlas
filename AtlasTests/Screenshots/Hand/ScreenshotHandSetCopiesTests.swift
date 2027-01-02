//
//  ScreenshotHandSetCopiesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A set changed by hand finds its live screenshots in a new version, where
/// App Store Connect's copies have other IDs.
@Suite("ScreenshotHandSet · a new version's copies")
struct ScreenshotHandSetCopiesTests {
    private func shot(_ id: String, name: String = "", checksum: String? = nil) -> LiveScreenshot {
        LiveScreenshot(id: id, fileName: name, checksum: checksum)
    }

    private func set(_ shots: [LiveScreenshot]) -> ScreenshotHandSet {
        .starting(
            locale: "de-DE", displayType: .iPhone, bases: shots.map { .live(id: $0.id, fileName: $0.fileName, checksum: $0.checksum) }
        )
    }

    private func live(_ shots: [LiveScreenshot]) -> [LiveScreenshotSet] {
        [LiveScreenshotSet(id: "set", locale: "de-DE", displayType: .iPhone, screenshots: shots)]
    }

    private func ids(_ set: ScreenshotHandSet) -> [String?] { set.slots.map(\.base?.liveID) }

    @Test func theSameFilesAreFoundWhateverTheirOrder() {
        let start = set([shot("a", checksum: "1"), shot("b", checksum: "2")])
        let found = start.followingCopies(in: live([shot("y", checksum: "2"), shot("x", checksum: "1")]))
        #expect(ids(found) == ["x", "y"])
        #expect(found.slots.map(\.id) == start.slots.map(\.id), "the same places")
    }

    @Test func twoOfTheSameFileAreTwoPlaces() {
        let start = set([shot("a", checksum: "1"), shot("b", checksum: "1")])
        #expect(ids(start.followingCopies(in: live([shot("x", checksum: "1"), shot("y", checksum: "1")]))) == ["x", "y"])
    }

    /// The same version: one is gone, and the one with its name isn't it.
    @Test func whatsGoneStaysGone() {
        let start = set([shot("a", name: "1.png"), shot("b", name: "2.png")])
        let same = live([shot("b", name: "2.png"), shot("new", name: "1.png")])
        #expect(start.followingCopies(in: same) == start)
        #expect(start.followingCopies(in: []) == start, "nothing read yet")
    }

    @Test func withoutChecksumsANewVersionsNamesTell() {
        let start = set([shot("a", name: "1.png"), shot("b", name: "2.png")])
        #expect(ids(start.followingCopies(in: live([shot("x", name: "1.png"), shot("y", name: "2.png")]))) == ["x", "y"])
    }

    /// A deleted place finds its copy too, so the next push still deletes it,
    /// but never takes the one a kept place shows.
    @Test func keptPlacesChooseFirst() {
        var start = set([shot("a", checksum: "1"), shot("b", checksum: "1"), shot("c", checksum: "3")])
        start.delete(start.slots[0].id)
        let found = start.followingCopies(in: live([shot("x", checksum: "1"), shot("z", checksum: "3")]))
        #expect(ids(found) == ["a", "x", "z"])
        #expect(found.slots.map(\.isDeleted) == [true, false, false])
    }
}

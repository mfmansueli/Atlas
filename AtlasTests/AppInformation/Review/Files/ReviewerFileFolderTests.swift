//
//  ReviewerFileFolderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The copies Atlas keeps until the push: which files it takes, and which
/// copies it deletes.
@Suite("ReviewerFileFolder")
struct ReviewerFileFolderTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "ReviewerFileFolderTests-\(UUID().uuidString)")
    private var folder: ReviewerFileFolder { ReviewerFileFolder(root: root.appending(path: "kept")) }

    private func source(_ name: String, _ bytes: Data = Data("a demo".utf8)) throws -> URL {
        let url = root.appending(path: name)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try bytes.write(to: url)
        return url
    }

    private func cleanUp() { try? FileManager.default.removeItem(at: root) }

    @Test func theCopyOutlivesTheOriginal() throws {
        defer { cleanUp() }
        let original = try source("Demo 1.4.MP4")
        let kept = try folder.keep(original, appID: "lumen")
        try FileManager.default.removeItem(at: original)
        #expect(kept.fileName == "Demo 1.4.MP4")
        #expect(kept.fileSize == 6)
        #expect(kept.checksum == ScreenshotPNG.checksum(Data("a demo".utf8)))
        #expect(kept.path.hasSuffix("/lumen/\(kept.id).mp4"))
        #expect(try Data(contentsOf: URL(fileURLWithPath: kept.path)) == Data("a demo".utf8))
    }

    @Test func whatAppStoreConnectDoesntTakeSaysWhatToDo() throws {
        defer { cleanUp() }
        let key = try source("slides.key")
        #expect(throws: ReviewerFileProblem.otherType(fileName: "slides.key")) { try folder.keep(key, appID: "lumen") }
        let empty = try source("notes.pdf", Data())
        #expect(throws: ReviewerFileProblem.empty(fileName: "notes.pdf")) { try folder.keep(empty, appID: "lumen") }
        let package = root.appending(path: "Plan.pages")
        try FileManager.default.createDirectory(at: package, withIntermediateDirectories: true)
        #expect(throws: ReviewerFileProblem.folder(fileName: "Plan.pages")) { try folder.keep(package, appID: "lumen") }
        #expect(throws: ReviewerFileProblem.unreadable(fileName: "gone.pdf")) {
            try folder.keep(root.appending(path: "gone.pdf"), appID: "lumen")
        }
        #expect(ReviewerFileProblem.otherType(fileName: "slides.key").localizedDescription.contains(".zip"))
    }

    @Test func onlyOldCopiesNothingWaitsForAreDeleted() throws {
        defer { cleanUp() }
        let waiting = try folder.keep(source("a.pdf", Data("a".utf8)), appID: "lumen")
        let left = try folder.keep(source("b.pdf", Data("b".utf8)), appID: "lumen")
        let otherApps = try folder.keep(source("c.pdf", Data("c".utf8)), appID: "tempo")
        func exists(_ file: ChosenReviewerFile) -> Bool { FileManager.default.fileExists(atPath: file.path) }

        folder.prune(appID: "lumen", keeping: [waiting.path], madeBefore: .now.addingTimeInterval(-60))
        #expect(exists(left), "Undo may bring its change back")
        folder.prune(appID: "lumen", keeping: [waiting.path], madeBefore: .now.addingTimeInterval(60))
        #expect(exists(waiting))
        #expect(!exists(left))
        #expect(exists(otherApps))
    }

    @Test(arguments: ["a.pdf", "A.PDF", "b.docx", "c.zip", "d.mp4", "e.png"])
    func takesThePagesOwnKinds(_ name: String) {
        #expect(ReviewerFileType.accepts(name))
    }

    @Test(arguments: ["a.mov", "b", "c.txt", "d.app"])
    func othersNeedAZip(_ name: String) {
        #expect(!ReviewerFileType.accepts(name))
    }
}

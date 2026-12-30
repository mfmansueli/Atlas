//
//  SampleFolderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The Sample App's files on this Mac: their dates move on with today, and
/// Start Over's Undo brings them back.
@Suite("Sample App · folder")
struct SampleFolderTests {
    @Test func onlyWholeDatesMove() {
        let text = #"{"date":"2026-11-30T12:00:00Z","title":"2026-11-30","note":"on 2026-11-30T12:00:00Z it"}"#
        #expect(SampleFolder.moving(text, by: 2) == #"{"date":"2026-12-02T12:00:00Z","title":"2026-11-30","note":"on 2026-11-30T12:00:00Z it"}"#)
        #expect(SampleFolder.moving(text, by: 0) == text)
    }

    @Test func startOverPutsTheFilesAsideAndUndoBringsThemBack() throws {
        let parent = URL.temporaryDirectory.appending(path: "SampleFolderTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: parent) }
        let folder = SampleFolder(root: parent.appending(path: "Sample", directoryHint: .isDirectory))
        let file = try #require(folder.url("sample.json"))
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "old".write(to: file, atomically: true, encoding: .utf8)
        #expect(folder.has("sample.json"))

        folder.setAside()
        #expect(!folder.has("sample.json"))
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "new".write(to: file, atomically: true, encoding: .utf8)

        folder.bringBack()
        #expect(try String(contentsOf: file, encoding: .utf8) == "old")
        folder.setAside()
        folder.forgetPrevious()
        folder.bringBack()
        #expect(!folder.has("sample.json"), "Nothing is left to bring back")
    }

    @Test func inMemoryNothingIsWritten() {
        let folder = SampleFolder(root: nil)
        #expect(folder.url("sample.json") == nil)
        #expect(!folder.has("sample.json"))
        folder.setAside()
        folder.bringBack()
        folder.forgetPrevious()
    }
}

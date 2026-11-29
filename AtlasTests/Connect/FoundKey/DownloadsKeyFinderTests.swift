//
//  DownloadsKeyFinderTests.swift
//  AtlasTests
//

import CryptoKit
import Foundation
import Testing
@testable import Atlas

/// Board 102: only `AuthKey_*.p8` files that read as keys, newest first,
/// and nothing when the folder can't be read.
@Suite("DownloadsKeyFinder")
struct DownloadsKeyFinderTests {
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "DownloadsKeyFinder-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    private func write(_ name: String, _ contents: String = P256.Signing.PrivateKey().pemRepresentation, modified: Date = .now) throws {
        let url = folder.appending(path: name)
        try contents.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.creationDate: modified, .modificationDate: modified], ofItemAtPath: url.path(percentEncoded: false))
    }

    private func find() -> DownloadsKeyLookup? {
        defer { try? FileManager.default.removeItem(at: folder) }
        return DownloadsKeyFinder(directory: folder).find()
    }

    @Test func findsTheKeyAndItsID() throws {
        try write("AuthKey_ABC1234567.p8")
        try write("notes.txt", "hello")
        let file = try #require(find()?.file)
        #expect(file.fileName == "AuthKey_ABC1234567.p8")
        #expect(file.keyID == "ABC1234567")
        #expect(file.downloadedAt != nil)
    }

    @Test func onlyKeyFileNamesAreOpened() {
        #expect(DownloadsKeyFinder.isKeyFileName("AuthKey_ABC1234567.p8"))
        #expect(DownloadsKeyFinder.isKeyFileName("AuthKey_ABC1234567 (1).p8"))
        #expect(!DownloadsKeyFinder.isKeyFileName("ABC1234567.p8"))
        #expect(!DownloadsKeyFinder.isKeyFileName("AuthKey_ABC1234567.txt"))
    }

    @Test func aFileThatIsNotAKeyIsSkipped() throws {
        try write("AuthKey_BROKEN0000.p8", "not a key")
        #expect(find() == .missing)
    }

    @Test func noKeyFileIsMissing() throws {
        try write("Invoice.pdf", "pdf")
        #expect(find() == .missing)
    }

    @Test func aFolderThatCantBeReadIsNoLookup() {
        let finder = DownloadsKeyFinder(directory: folder.appending(path: "nowhere", directoryHint: .isDirectory))
        #expect(finder.find() == nil)
        try? FileManager.default.removeItem(at: folder)
    }

    @Test func theRealDownloadsIsInTheHomeFolder() {
        #expect(DownloadsKeyFinder.userDownloads.lastPathComponent == "Downloads")
        #expect(!DownloadsKeyFinder.userDownloads.path(percentEncoded: false).contains("/Library/Containers/"))
    }
}

//
//  ProductPageScreenshotsPushTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Pushing a custom product page's own screenshots of one language and
/// device (board 52): the localization's set of that device is found or
/// made, each PNG reserved, uploaded and committed with its MD5, Apple's
/// processing waited for, the old ones deleted and the new ones put in
/// order. A set takes 10, so the old ones go first when both wouldn't fit.
@MainActor
@Suite("Product page screenshots push")
struct ProductPageScreenshotsPushTests {
    private static let files: [String: Data] = [
        "/tmp/page/1.png": Data((0..<120).map { UInt8($0) }),
        "/tmp/page/2.png": Data((0..<80).map { UInt8(255 - $0) }),
    ]

    private static func push(count: Int = 2, pageID: String = "page-1", display: ScreenshotDisplayType = .iPhone) -> ProductPageScreenshotsPush {
        let files = (1...count).map { number in
            ProductPageScreenshotsPush.File(path: "/tmp/page/\((number - 1) % 2 + 1).png", fileName: "\(number).png", fileSize: 100, checksum: "")
        }
        return ProductPageScreenshotsPush(.init(
            appID: "lumen", pageID: pageID, pageName: "Private diary", currentDeepLink: "https://lumen.app/lock", locale: "en-US",
            displayType: display, files: files
        ))
    }

    private static func send(_ push: ProductPageScreenshotsPush, via transport: FakePageScreenshotsTransport) async throws -> MediaPushResult {
        try await push.send(into: "loc-en", via: transport, readFile: { path in
            guard let data = files[path] else { throw CocoaError(.fileNoSuchFile) }
            return data
        }, sleep: { _ in })
    }

    @Test func aPageWithoutASetGetsOneAndTheScreenshotsInOrder() async throws {
        let transport = FakePageScreenshotsTransport()
        var processing = 0
        let result = try await Self.push().send(
            into: "loc-en", via: transport, readFile: { Self.files[$0] ?? Data() }, sleep: { _ in }, processing: { processing += 1 }
        )

        #expect(result == MediaPushResult(id: "set-new"))
        #expect(transport.log == [
            "sets loc-en APP_IPHONE_67",
            "create set loc-en APP_IPHONE_67",
            "reserve 1.png set-new", "upload shot-1 0", "commit shot-1",
            "reserve 2.png set-new", "upload shot-2 0", "commit shot-2",
            "status shot-1", "status shot-2",
            "reorder set-new shot-1 shot-2",
        ])
        #expect(processing == 1)
        #expect(transport.uploaded("shot-1") == Self.files["/tmp/page/1.png"])
        #expect(transport.checksum("shot-2") == ScreenshotPNG.checksum(Self.files["/tmp/page/2.png"] ?? Data()))
    }

    @Test func theOldScreenshotsGoOnlyOnceTheNewOnesAreProcessed() async throws {
        let transport = FakePageScreenshotsTransport(.init(existing: ("set-ipad", ["old-1", "old-2", "old-3"]), processingChecks: 1))
        _ = try await Self.send(Self.push(display: .iPad), via: transport)
        #expect(transport.log == [
            "sets loc-en APP_IPAD_PRO_3GEN_129",
            "reserve 1.png set-ipad", "upload shot-1 0", "commit shot-1",
            "reserve 2.png set-ipad", "upload shot-2 0", "commit shot-2",
            "status shot-1", "status shot-1", "status shot-2",
            "delete old-1", "delete old-2", "delete old-3",
            "reorder set-ipad shot-1 shot-2",
        ])
    }

    /// A set takes 10: while it's full, one old screenshot goes right before
    /// each new one, the last first. The set is never emptied.
    @Test func aFullSetGetsRoomOneScreenshotAtATime() async throws {
        let old = (1...7).map { "old-\($0)" }
        let transport = FakePageScreenshotsTransport(.init(existing: ("set-1", old), limit: 10))
        _ = try await Self.send(Self.push(count: 5), via: transport)
        let log = transport.log.filter { $0.hasPrefix("reserve") || $0.hasPrefix("delete") }
        #expect(log == [
            "reserve 1.png set-1", "reserve 2.png set-1", "reserve 3.png set-1",
            "delete old-7", "reserve 4.png set-1", "delete old-6", "reserve 5.png set-1",
            "delete old-1", "delete old-2", "delete old-3", "delete old-4", "delete old-5",
        ])
        #expect(transport.log.last == "reorder set-1 shot-1 shot-2 shot-3 shot-4 shot-5")
    }

    @Test func aFailedProcessingSaysWhyAndKeepsTheOldOnes() async throws {
        let transport = FakePageScreenshotsTransport(.init(existing: ("set-1", ["old-1"]), fails: true))
        await #expect(throws: ProductPageScreenshotsPushError.refused(fileName: "1.png", details: "The image couldn’t be read.")) {
            _ = try await Self.send(Self.push(), via: transport)
        }
        #expect(transport.log.last == "delete shot-1", "The refused one doesn't stay in the set")
        #expect(transport.fileIDs == ["old-1", "shot-2"])
        #expect(!transport.log.contains { $0.hasPrefix("reorder") })
    }

    // MARK: - A lost connection

    @Test func aLostConnectionTakesTheReservationBackAndTheNextPushGoesOn() async throws {
        let transport = FakePageScreenshotsTransport(.init(existing: ("set-1", ["old-1"]), lostUploads: ["shot-2"]))
        await #expect(throws: URLError.self) { _ = try await Self.send(Self.push(), via: transport) }
        #expect(transport.log.last == "delete shot-2")
        #expect(transport.fileIDs == ["old-1", "shot-1"])

        transport.reconnect()
        _ = try await Self.send(Self.push(), via: transport)
        #expect(transport.log == [
            "sets loc-en APP_IPHONE_67",
            "reserve 2.png set-1", "upload shot-3 0", "commit shot-3",
            "status shot-1", "status shot-3",
            "delete old-1",
            "reorder set-1 shot-1 shot-3",
        ])
    }

    @Test func aReservationThatStayedIsDeletedByTheNextPush() async throws {
        let transport = FakePageScreenshotsTransport(.init(lostUploads: ["shot-1"], staysOffline: true))
        await #expect(throws: URLError.self) { _ = try await Self.send(Self.push(), via: transport) }
        #expect(transport.fileIDs == ["shot-1"])

        transport.reconnect()
        _ = try await Self.send(Self.push(), via: transport)
        #expect(Array(transport.log.prefix(3)) == ["sets loc-en APP_IPHONE_67", "delete shot-1", "reserve 1.png set-new"])
        #expect(transport.fileIDs == ["shot-2", "shot-3"])
    }

    @Test func aCommitWithoutAnAnswerIsCheckedNotRepeated() async throws {
        let transport = FakePageScreenshotsTransport(.init(losesCommitAnswers: true))
        _ = try await Self.send(Self.push(count: 1), via: transport)
        #expect(transport.log == [
            "sets loc-en APP_IPHONE_67", "create set loc-en APP_IPHONE_67",
            "reserve 1.png set-new", "upload shot-1 0", "commit shot-1", "status shot-1",
            "status shot-1", "reorder set-new shot-1",
        ])
    }

    /// The same PNG as one the set has: kept, not sent again.
    @Test func aScreenshotAppleHasIsntSentAgain() async throws {
        let checksum = ScreenshotPNG.checksum(Self.files["/tmp/page/2.png"] ?? Data())
        let transport = FakePageScreenshotsTransport(.init(
            existing: ("set-1", ["old-1", "old-2"]),
            facts: [MediaSetFile(id: "old-2", fileName: "2.png", fileSize: 80, checksum: checksum.uppercased(), state: "COMPLETE")]
        ))
        _ = try await Self.send(Self.push(), via: transport)
        #expect(transport.log.filter { $0.hasPrefix("reserve") } == ["reserve 1.png set-1"])
        #expect(transport.log.suffix(2) == ["delete old-1", "reorder set-1 shot-1 old-2"])
    }

    @Test func aMissingFileASlowUploadOrNoUploaderSaySo() async throws {
        var missing = Self.push()
        missing.content.files[1].path = "/tmp/page/gone.png"
        await #expect(throws: ProductPageScreenshotsPushError.fileMissing(fileName: "2.png")) {
            _ = try await Self.send(missing, via: FakePageScreenshotsTransport())
        }
        // Apple has the files: it counts as pushed, and the row says so.
        let slow = try await Self.send(Self.push(), via: FakePageScreenshotsTransport(.init(processingChecks: 10000)))
        #expect(slow == MediaPushResult(id: "set-new", isProcessing: true))
        #expect(slow.note(isVideo: false) == "Apple is processing it.")
        #expect(slow.note(isVideo: true) == "Apple is processing it. A video can take up to 24 hours.")
        #expect(MediaPushResult(id: "set-new").note(isVideo: true) == nil)
        await #expect(throws: ProductPageScreenshotsPushError.cannotUpload) {
            _ = try await Self.push().send(into: "loc-en", via: DebugPushTransport(), readFile: { _ in Data() }, sleep: { _ in })
        }
    }

    @Test func itTravelsAsARequestAndWaitsOnlyForItsOwnPageAndLanguage() throws {
        let push = Self.push(pageID: SampleProductPagesData.PageID.privateDiary)
        let decoded = try #require(ProductPageScreenshotsPush(push.request))
        #expect(decoded == push)
        #expect(push.request.method == .post && push.request.path == "/v1/appScreenshotSets")
        #expect(push.needsPageID)
        #expect(!Self.push().needsPageID)
        #expect(push.resourceKey == "pageScreenshots:lumen:\(ProductPageBrief.key("Private diary")):en-US")
        #expect(ProductPageScreenshotsPush(PushRequest(method: .post, path: "/v1/appScreenshotSets", body: Data("{}".utf8))) == nil)

        let pages = Data("""
        {"data":[{"type":"appCustomProductPages","id":"p-1","attributes":{"name":"Prompts"}},
        {"type":"appCustomProductPages","id":"p-2","attributes":{"name":"  private DIARY "}}]}
        """.utf8)
        #expect(ProductPageScreenshotsPush.pageID(named: "Private diary", in: pages) == "p-2")
        #expect(ProductPageScreenshotsPush.pageID(named: "Mood", in: pages) == nil)
    }
}

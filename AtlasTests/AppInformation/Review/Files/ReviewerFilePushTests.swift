//
//  ReviewerFilePushTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A file for the reviewer on its way to App Store Connect: found with the
/// version's App Review details, reserved, uploaded in parts, committed with
/// its MD5 and waited for. A push that stopped half way starts over without
/// sending it twice.
@MainActor
@Suite("ReviewerFilePush")
struct ReviewerFilePushTests {
    typealias Transport = FakeReviewerFileTransport

    private static let bytes = Data((0..<1000).map { UInt8($0 % 251) })
    private static let checksum = ScreenshotPNG.checksum(bytes)
    private static let push = ReviewerFilePush(versionID: "v14", fileName: "demo.mp4", fileSize: 1000, path: "/tmp/demo.mp4", checksum: checksum)

    private func send(_ transport: Transport) async throws -> String {
        try await Self.push.send(via: transport, readFile: { _ in Self.bytes }, sleep: { _ in })
    }

    @Test func theQueuedRequestIsTheReservationWithTheFileBeside() throws {
        let request = Self.push.request
        #expect(request.method == .post)
        #expect(request.path == "/v1/appStoreReviewAttachments")
        #expect(ReviewerFilePush(request) == Self.push)
        // Nothing Atlas adds for itself reaches Apple.
        let sent = Self.push.reservation(detailID: "review-1", fileSize: 1000)
        let body = try #require(PushPagedRead.body(of: sent))
        #expect(body["atlas"] == nil)
        let data = try #require(body["data"] as? [String: Any])
        #expect(PushPagedRead.relationshipID("appStoreReviewDetail", of: data) == "review-1")
        #expect((data["attributes"] as? [String: Any])?.keys.sorted() == ["fileName", "fileSize"])
    }

    @Test func otherRequestsArentOne() {
        #expect(ReviewerFilePush(ReviewerFilePush.delete(id: "a1")) == nil)
        #expect(ReviewerFilePush(PushRequest(method: .post, path: "/v1/appStoreReviewDetails", body: Data("{}".utf8))) == nil)
        #expect(ReviewerFilePush(Self.push.reservation(detailID: "review-1", fileSize: 1000)) == nil)
    }

    @Test func itsReservedUploadedCommittedAndWaitedFor() async throws {
        let transport = Transport()
        #expect(try await send(transport) == "up1")
        #expect(transport.log == [
            "contact v14", "list review-1", "reserve demo.mp4 1000 review-1", "upload up1 0", "upload up1 1", "commit up1 \(Self.checksum) true",
            "status up1", "status up1",
        ])
        #expect(transport.uploaded == Self.bytes)
    }

    @Test func theSameFileAlreadyUpIsntSentAgain() async throws {
        let transport = Transport(.init(files: [.init(id: "same", checksum: Self.checksum)], processingChecks: 0))
        #expect(try await send(transport) == "same")
        #expect(transport.log == ["contact v14", "list review-1", "status same"])
    }

    /// Another file of the same name is the person's: it stays.
    @Test func onlyAReservationLeftOpenIsDeleted() async throws {
        let transport = Transport(.init(files: [
            .init(id: "open", state: "AWAITING_UPLOAD"), .init(id: "other", checksum: "0123", state: "COMPLETE"),
            .init(id: "bigger", size: 2000, state: "AWAITING_UPLOAD"),
        ], processingChecks: 0))
        _ = try await send(transport)
        #expect(transport.log.filter { $0.hasPrefix("delete") } == ["delete open"])
        #expect(transport.log.contains("reserve demo.mp4 1000 review-1"))
    }

    @Test func aVersionWithoutAContactSaysSoAndSendsNothing() async {
        let transport = Transport(.init(hasContact: false))
        await #expect(throws: ReviewerFilePushError.noContact) { try await send(transport) }
        #expect(transport.log == ["contact v14"])
    }

    @Test func applesRefusalSaysWhy() async {
        await #expect(throws: ReviewerFilePushError.refused(fileName: "demo.mp4", details: "The file couldn't be read.")) {
            try await send(Transport(.init(fails: true)))
        }
    }

    @Test func aFileThatLeftThisMacStopsBeforeAnythingIsSent() async {
        let transport = Transport()
        await #expect(throws: ReviewerFilePushError.fileMissing(fileName: "demo.mp4")) {
            try await Self.push.send(via: transport, readFile: { _ in throw CocoaError(.fileNoSuchFile) }, sleep: { _ in })
        }
        #expect(transport.log.isEmpty)
    }

    @Test func applesProcessingIsntWaitedForForever() async {
        await #expect(throws: ReviewerFilePushError.timedOut(fileName: "demo.mp4")) {
            try await send(Transport(.init(processingChecks: .max)))
        }
    }

    /// It goes after the contact it's kept with, even one queued later, and
    /// after files removed; nothing waits for it.
    @Test func itWaitsForTheContactWhereverItIs() {
        func change(_ id: String, _ request: PushRequest, app: StoreApp.ID = "lumen") -> PendingChange {
            PendingChange(id: id, appID: app, section: .appInformation, group: "G", title: id, oldValue: "", newValue: "new", requests: [request])
        }
        let waits = PushSchedule.waits(for: [
            change("file", Self.push.request),
            change("contact", PushRequest(method: .post, path: "/v1/appStoreReviewDetails", body: Data("{}".utf8))),
            change("text", PushRequest(method: .patch, path: "/v1/appStoreVersionLocalizations/en", body: nil)),
            change("removed", ReviewerFilePush.delete(id: "a1")),
            change("second", Self.push.request),
            change("other app's", PushRequest(method: .patch, path: "/v1/appStoreReviewDetails/x", body: nil), app: "tempo"),
        ])
        #expect(waits[0] == [1, 3])
        #expect(waits[4] == [0, 1, 3])
        #expect(!waits[1].contains(0))
        #expect(!waits[2].contains(0))
        #expect(!waits[3].contains(0))
    }
}

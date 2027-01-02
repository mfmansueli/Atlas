//
//  EncryptionDocumentPushTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// An encryption declaration's document on its way to App Store Connect:
/// reserved, uploaded in parts, committed with its MD5 and waited for. A
/// declaration keeps one and Apple deletes none, so another one there is
/// never touched.
@MainActor
@Suite("EncryptionDocumentPush")
struct EncryptionDocumentPushTests {
    typealias Transport = FakeEncryptionDocumentTransport

    private static let bytes = Data((0..<1000).map { UInt8($0 % 251) })
    private static let checksum = ScreenshotPNG.checksum(bytes)
    private static let file = ChosenReviewerFile(id: "f1", fileName: "ccats.pdf", fileSize: 1000, checksum: checksum, path: "/tmp/f1.pdf")
    private static let push = EncryptionDocumentPush(declarationID: "decl-1", file: file)

    private func send(_ transport: Transport) async throws -> String {
        try await Self.push.send(via: transport, readFile: { _ in Self.bytes }, sleep: { _ in })
    }

    @Test func theQueuedRequestIsTheReservationWithTheFileBeside() throws {
        let request = Self.push.request
        #expect(request.method == .post)
        #expect(request.path == "/v1/appEncryptionDeclarationDocuments")
        #expect(EncryptionDocumentPush(request) == Self.push)
        // Nothing Atlas adds for itself reaches Apple.
        let body = try #require(PushPagedRead.body(of: Self.push.reservation(fileSize: 1000)))
        #expect(body["atlas"] == nil)
        let data = try #require(body["data"] as? [String: Any])
        #expect(PushPagedRead.relationshipID("appEncryptionDeclaration", of: data) == "decl-1")
        #expect((data["attributes"] as? [String: Any])?.keys.sorted() == ["fileName", "fileSize"])
        #expect(EncryptionDocumentPush(Self.push.reservation(fileSize: 1000)) == nil)
    }

    @Test func itsReservedUploadedCommittedAndWaitedFor() async throws {
        let transport = Transport()
        #expect(try await send(transport) == "up1")
        #expect(transport.log == [
            "current decl-1", "reserve ccats.pdf 1000 decl-1", "upload up1 0", "upload up1 1", "commit up1 \(Self.checksum) true", "status up1",
            "status up1",
        ])
        #expect(transport.uploaded == Self.bytes)
    }

    @Test func theSameFileAlreadyThereIsntSentAgain() async throws {
        let transport = Transport(.init(current: .init(checksum: Self.checksum), states: ["COMPLETE"]))
        #expect(try await send(transport) == "old")
        #expect(transport.log == ["current decl-1", "status old"])
    }

    @Test func anUploadThatStoppedIsFinished() async throws {
        let transport = Transport(.init(current: .init(state: "AWAITING_UPLOAD"), states: ["COMPLETE"]))
        #expect(try await send(transport) == "old")
        #expect(transport.log == ["current decl-1", "upload old 0", "upload old 1", "commit old \(Self.checksum) true", "status old"])
    }

    @Test(arguments: [
        Transport.Document(name: "other.pdf", checksum: "0123"), Transport.Document(checksum: nil, state: "FAILED"),
        Transport.Document(size: 2000, state: "AWAITING_UPLOAD"),
    ])
    func anotherOneIsLeftAlone(document: Transport.Document) async {
        let transport = Transport(.init(current: document))
        await #expect(throws: EncryptionDocumentPushError.hasAnother(fileName: document.name)) { try await send(transport) }
        #expect(transport.log == ["current decl-1"])
    }

    @Test func applesAnswersReadPlainly() async {
        await #expect(throws: EncryptionDocumentPushError.refused(fileName: "ccats.pdf")) { try await send(Transport(.init(states: ["FAILED"]))) }
        await #expect(throws: EncryptionDocumentPushError.timedOut(fileName: "ccats.pdf")) {
            try await send(Transport(.init(states: ["AWAITING_UPLOAD"])))
        }
        await #expect(throws: EncryptionDocumentPushError.fileMissing(fileName: "ccats.pdf")) {
            try await Self.push.send(via: Transport(), readFile: { _ in throw CocoaError(.fileNoSuchFile) }, sleep: { _ in })
        }
    }

    /// It arrived whole: the rest is Apple's, and the page says so.
    @Test func oneStillBeingProcessedCounts() async throws {
        #expect(try await send(Transport(.init(states: ["UPLOAD_COMPLETE"]))) == "up1")
    }

    /// The declaration made first in the same push is the document's.
    @Test func itGoesInTheDeclarationsPush() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "EncryptionDocumentPushTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let kept = try ReviewerFileFolder(root: root, takesAnyKind: true).keep(Self.bytes, fileName: "ccats.pdf", appID: "0450000001")
        let answers = ExportComplianceAnswers(answers: [
            .usesEncryption: true, .isExempt: false, .proprietary: true, .thirdParty: false, .availableInFrance: false,
        ])
        let change = try #require(AppInformationTestSupport.builder.declarationChange(
            .create(appDescription: "Our own cipher.", answers: answers), export: ExportComplianceValues(buildID: "b42", buildNumber: "42"), document: kept
        ))
        let queue = ChangeQueue()
        queue.upsert(change)
        let transport = Transport(.init(states: ["COMPLETE"]))
        let push = PushController(queue: queue, history: PushHistory(), transport: transport)
        push.push([change])
        await push.waitUntilFinished()
        #expect(transport.log == [
            "create appEncryptionDeclarations", "PATCH b42", "current decl-new", "reserve ccats.pdf 1000 decl-new", "upload up1 0", "upload up1 1",
            "commit up1 \(Self.checksum) true", "status up1",
        ])
        #expect(queue.changes.isEmpty)
    }
}

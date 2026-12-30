//
//  ReviewerFilesLoaderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The files App Store Connect has for the reviewer, read with the version's
/// App Review details.
@MainActor
@Suite("ReviewerFilesLoader")
struct ReviewerFilesLoaderTests {
    @Test func readsEachFileAndHowFarAppleGot() async throws {
        let transport = FakeHTTPTransport([CannedHTTPResponse(body: #"""
        {"data":[\#
        {"type":"appStoreReviewAttachments","id":"a1","attributes":{"fileName":"demo.mp4","fileSize":1000,"assetDeliveryState":{"state":"COMPLETE"}}},\#
        {"type":"appStoreReviewAttachments","id":"a2","attributes":{"fileName":"b.pdf","fileSize":2,"assetDeliveryState":{"state":"UPLOAD_COMPLETE"}}},\#
        {"type":"appStoreReviewAttachments","id":"a3","attributes":{"fileName":"c.pdf","fileSize":3,"assetDeliveryState":{"state":"FAILED"}}},\#
        {"type":"appStoreReviewAttachments","id":"a4","attributes":{"fileName":"d.pdf"}}]}
        """#)])
        let client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        let files = try await ReviewerFilesLoader(client: client).files(detailID: "review-1")
        #expect(files == [
            ReviewerFile(id: "a1", fileName: "demo.mp4", fileSize: 1000),
            ReviewerFile(id: "a2", fileName: "b.pdf", fileSize: 2, state: .processing),
            ReviewerFile(id: "a3", fileName: "c.pdf", fileSize: 3, state: .failed),
            ReviewerFile(id: "a4", fileName: "d.pdf"),
        ])
        #expect(transport.requests.map(\.url?.path) == ["/v1/appStoreReviewDetails/review-1/appStoreReviewAttachments"])
    }
}

//
//  PromotedPictureUploadEndpointTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `POST /promoted-picture/<token>/<app>`: a picture Apple would refuse is
/// refused on arrival.
@MainActor
@Suite("Promoted picture upload link")
struct PromotedPictureUploadEndpointTests {
    private let uploads = PromotedPictureUploads(token: "secret")
    private let folder = PromotedTestData.folder()

    private func send(_ data: Data, path: String = "/promoted-picture/secret/6450000001?name=annual.png", method: String = "POST") async -> HTTPResponse {
        let controller = MCPTestFixtures.controller()
        controller.workspace = MCPTestFixtures.workspace()
        let request = HTTPRequest(method: method, target: path, headers: ["Host": "127.0.0.1:47321"], body: data)
        return await controller.receivePromotedPictureUpload(request, uploads: uploads, folder: folder)
    }

    @Test func aGoodPictureGetsAFileID() async throws {
        let response = await send(PromotedTestData.png())
        #expect(response.status == 200)
        let id = try #require(MCPTestFixtures.json(response)["fileId"]?.stringValue)
        #expect(uploads.file(id: id, appID: "6450000001")?.fileName == "annual.png")
        #expect(uploads.file(id: id, appID: "6450000003") == nil)
    }

    @Test func theRestIsRefused() async {
        #expect(await send(PromotedTestData.png(side: 512)).status == 422)
        #expect(await send(PromotedTestData.png(), path: "/promoted-picture/other/6450000001").status == 404)
        #expect(await send(Data()).status == 400)
        #expect(await send(Data(), method: "GET").status == 405)
    }

    @Test func theLinkIsThisLaunchs() {
        #expect(MCPEndpoint.promotedPictureUploadURL(port: 4000, token: "t", appID: "42") == "http://127.0.0.1:4000/promoted-picture/t/42")
    }
}
#endif

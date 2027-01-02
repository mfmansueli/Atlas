//
//  BuildUploadsReadingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// `GET /v1/apps/{id}/buildUploads`: what's asked and when, how Apple's
/// answer is read, and a key that can't.
@MainActor
@Suite("Build uploads · App Store Connect")
struct BuildUploadsReadingTests {
    private static let app = StoreApp(id: "42", name: "Lumen Journal", bundleID: "com.northpier.lumen", sku: "LUMEN-01", primaryLocale: "en-US")

    private static let uploads = CannedHTTPResponse(body: #"""
    {"data":[
      {"type":"buildUploads","id":"u214",
       "attributes":{
         "cfBundleShortVersionString":"1.4","cfBundleVersion":"214","platform":"IOS",
         "createdDate":"2026-11-16T11:50:00Z","uploadedDate":"2026-11-16T11:55:00Z",
         "state":{"state":"FAILED",
           "errors":[{"code":"90683","description":"Missing purpose string in Info.plist."}],
           "warnings":[{"code":"90725","description":"Older SDK."}],"infos":[]}},
       "relationships":{"build":{"links":{"self":"https://api.appstoreconnect.apple.com/v1/buildUploads/u214/relationships/build"}}}},
      {"type":"buildUploads","id":"u212",
       "attributes":{
         "cfBundleShortVersionString":"1.4","cfBundleVersion":"212","platform":"IOS",
         "createdDate":"2026-11-15T11:50:00Z","uploadedDate":"2026-11-15T11:55:00Z","state":{"state":"COMPLETE"}},
       "relationships":{"build":{"data":{"type":"builds","id":"b212"}}}},
      {"type":"buildUploads","id":"u211","attributes":{"cfBundleVersion":"211","state":{"state":"SOMETHING_NEW"}}}
    ],"links":{"self":"https://api.appstoreconnect.apple.com/v1/apps/42/buildUploads"}}
    """#)

    private static let builds = CannedHTTPResponse(body: #"""
    {"data":[{"type":"builds","id":"b212","attributes":{"version":"212","uploadedDate":"2026-11-15T11:55:00Z","processingState":"VALID","expired":false}}]}
    """#)

    private func transport(state: String = "PREPARE_FOR_SUBMISSION", uploads: CannedHTTPResponse = BuildUploadsReadingTests.uploads) -> FakeHTTPTransport {
        let none = CannedHTTPResponse(body: #"{"data":null}"#)
        let versions = CannedHTTPResponse(body: #"""
        {"data":[{"type":"appStoreVersions","id":"v14","attributes":{"versionString":"1.4","platform":"IOS","appVersionState":"\#(state)"}}]}
        """#)
        return FakeHTTPTransport([], routes: [
            ("/buildUploads", uploads), ("/v1/builds?", Self.builds), ("/v1/apps/42/appStoreVersions", versions),
            ("/appStoreVersionPhasedRelease", none), ("/appStoreReviewDetail", none), ("/v1/appStoreVersions/v14/build", none),
            ("/reviewSubmissions", CannedHTTPResponse(body: #"{"data":[]}"#)),
        ])
    }

    private func services(_ transport: FakeHTTPTransport) -> LiveReleaseServices {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.readRetry = .never
        return LiveReleaseServices(client: client)
    }

    private func requests(_ transport: FakeHTTPTransport) -> [URLRequest] {
        transport.requests.filter { $0.url?.path().hasSuffix("/buildUploads") == true }
    }

    @Test func theVersionsUploadsAreAskedForNewestFirst() async throws {
        let transport = transport()
        _ = try await services(transport).client.buildUploads(appID: "42", versionString: "1.4", platform: "IOS")
        let request = try #require(requests(transport).first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.path() == "/v1/apps/42/buildUploads")
        let items = request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
        let query = Dictionary(items.map { ($0.name, $0.value ?? "") }) { first, _ in first }
        #expect(query["filter[cfBundleShortVersionString]"] == "1.4")
        #expect(query["filter[platform]"] == "IOS")
        #expect(query["sort"] == "-uploadedDate")
        #expect(query["include"] == "build")
        #expect(query["limit"] == "10")
    }

    @Test func aVersionBeingPreparedHasWhyAnUploadFailed() async throws {
        let transport = transport()
        let status = try #require(try await services(transport).status(for: Self.app, platform: "IOS"))
        #expect(requests(transport).count == 1)
        #expect(status.builds.map(\.number) == ["212"])
        let uploads = try #require(status.uploads)
        #expect(uploads.map(\.id) == ["u214", "u212"], "a state Atlas doesn't know is left out")
        #expect(uploads[0].state == .failed)
        #expect(uploads[0].errors == [BuildUploadReason(code: "90683", description: "Missing purpose string in Info.plist.")])
        #expect(uploads[0].warnings.count == 1)
        #expect(uploads[0].uploaded == AppStoreConnectDate.date("2026-11-16T11:55:00Z"))
        #expect(uploads[0].buildID == nil)
        #expect(uploads[1].buildID == "b212")
        #expect(status.tries.latestUnfinished?.number == "214")
    }

    /// Submitted or out, a build that fails changes nothing: no request.
    @Test(arguments: ["WAITING_FOR_REVIEW", "READY_FOR_DISTRIBUTION"])
    func aVersionPastPreparingAsksForNothingMore(_ state: String) async throws {
        let transport = transport(state: state)
        let status = try #require(try await services(transport).status(for: Self.app, platform: "IOS"))
        #expect(requests(transport).isEmpty)
        #expect(status.uploads == nil)
    }

    /// The key's role can't read them: the builds still show, and nothing
    /// is said as an error.
    @Test(arguments: [403, 404, 500])
    func aKeyThatCantReadThemStillHasTheBuilds(_ statusCode: Int) async throws {
        let refused = CannedHTTPResponse(statusCode: statusCode, body: #"{"errors":[{"status":"403","code":"FORBIDDEN_ERROR","detail":"No access."}]}"#)
        let status = try #require(try await services(transport(uploads: refused)).status(for: Self.app, platform: "IOS"))
        #expect(status.uploads == nil)
        #expect(status.builds.map(\.number) == ["212"])
        #expect(status.tries.latestUnfinished == nil)
    }
}

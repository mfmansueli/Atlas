//
//  AppStoreConnectClientBuildsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Whether the build attached to a version has an Apple Watch app: App
/// Store Connect lists the icons it extracted from the binary, and a watch
/// app brings a `WATCH_APP_STORE` one.
@MainActor
@Suite("App Store Connect · the build's watch app")
struct AppStoreConnectClientBuildsTests {
    private static let build = CannedHTTPResponse(body: #"{"data":{"type":"builds","id":"b42","attributes":{"version":"42"}}}"#)
    private static let noBuild = CannedHTTPResponse(body: #"{"data":null}"#)

    private static func icons(_ types: [String]) -> CannedHTTPResponse {
        let data = types.enumerated().map { index, type in
            #"{"type":"buildIcons","id":"icon\#(index)","attributes":{"iconType":"\#(type)"}}"#
        }
        return CannedHTTPResponse(body: #"{"data":[\#(data.joined(separator: ","))]}"#)
    }

    private static func bundles(_ types: [String?]) -> CannedHTTPResponse {
        let included = types.enumerated().map { index, type in
            let attributes = type.map { #"{"bundleType":"\#($0)"}"# } ?? "{}"
            return #"{"type":"buildBundles","id":"bundle\#(index)","attributes":\#(attributes)}"#
        }
        return CannedHTTPResponse(body: #"{"data":{"type":"builds","id":"b42"},"included":[\#(included.joined(separator: ","))]}"#)
    }

    private func client(_ transport: FakeHTTPTransport) -> AppStoreConnectClient {
        AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
    }

    @Test func theBuildsIconsAreRead() async throws {
        let transport = FakeHTTPTransport([Self.icons(["APP_STORE", "WATCH_APP_STORE"])])
        let types = try await client(transport).buildIconTypes(buildID: "b42")
        #expect(types == ["APP_STORE", "WATCH_APP_STORE"])

        let request = try #require(transport.requests.first)
        #expect(request.url?.path() == "/v1/builds/b42/icons")
        let query = request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
        #expect(Set(query.map { "\($0.name)=\($0.value ?? "")" }) == ["fields[buildIcons]=iconType", "limit=50"])
    }

    @Test func aBuildWithAWatchIconHasAWatchApp() async throws {
        let transport = FakeHTTPTransport([Self.build, Self.icons(["APP_STORE", "WATCH_APP_STORE"])])
        #expect(try await client(transport).versionHasWatchApp(versionID: "v14"))
        #expect(transport.requests.map { $0.url?.path() } == ["/v1/appStoreVersions/v14/build", "/v1/builds/b42/icons"])
    }

    @Test func aBuildWithoutOneDoesnt() async throws {
        let transport = FakeHTTPTransport([Self.build, Self.icons(["APP_STORE", "MESSAGES_APP_STORE"])])
        #expect(try await !client(transport).versionHasWatchApp(versionID: "v14"))
    }

    @Test func withNoBuildAttachedNothingMoreIsAsked() async throws {
        let transport = FakeHTTPTransport([Self.noBuild])
        #expect(try await !client(transport).versionHasWatchApp(versionID: "v14"))
        #expect(transport.requests.count == 1)
    }

    // MARK: - Only for Apple Watch

    @Test func aBuildWithNothingButAWatchAppIsWatchOnly() async throws {
        let transport = FakeHTTPTransport([Self.build, Self.bundles(["WATCH_APP"])])
        #expect(try await client(transport).versionIsWatchOnly(versionID: "v14"))
        #expect(transport.requests.map { $0.url?.path() } == ["/v1/appStoreVersions/v14/build", "/v1/builds/b42"])
        let query = transport.requests.last?.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
        #expect(query.contains(URLQueryItem(name: "include", value: "buildBundles")))
        #expect(query.contains(URLQueryItem(name: "limit[buildBundles]", value: "50")))
    }

    /// An app beside the watch's, a bundle without a type, an empty list and
    /// one that may be cut all leave it an iPhone app.
    @Test(arguments: [["APP", "WATCH_APP"], ["WATCH_APP", nil], ["WATCH_APP", "SOMETHING_NEW"], [], Array(repeating: "WATCH_APP", count: 50)])
    func anythingLessIsnt(types: [String?]) async throws {
        let transport = FakeHTTPTransport([Self.build, Self.bundles(types)])
        #expect(try await !client(transport).versionIsWatchOnly(versionID: "v14"))
    }

    @Test func aVersionWithoutABuildIsntWatchOnly() async throws {
        let transport = FakeHTTPTransport([Self.noBuild])
        #expect(try await !client(transport).versionIsWatchOnly(versionID: "v14"))
        #expect(transport.requests.count == 1)
    }

    @Test func theLiveServicesAskAboutTheVersionsBuild() async throws {
        let transport = FakeHTTPTransport([Self.build, Self.icons(["WATCH_APP_STORE"])])
        let services = LiveStorePageServices(client: client(transport), machineTranslations: InMemoryMachineTranslationStore())
        let app = StoreApp(id: "1", name: "Lumen", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")
        #expect(try await services.hasWatchApp(for: app, versionID: "v14"))
    }
}

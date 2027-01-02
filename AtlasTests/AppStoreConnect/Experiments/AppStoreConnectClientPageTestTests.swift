//
//  AppStoreConnectClientPageTestTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The calls a page test of the icon, screenshots and App Previews adds to
/// Product Page Optimization's (board 122), against a fake transport:
/// method, path and body, and what's read back.
@Suite("AppStoreConnectClient page tests")
struct AppStoreConnectClientPageTestTests {
    private func client(_ transport: FakeHTTPTransport) -> AppStoreConnectClient {
        AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
    }

    private func data(_ request: URLRequest?) throws -> [String: Any] {
        let body = try #require(request?.httpBody)
        let object = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        return try #require(object["data"] as? [String: Any])
    }

    private func relationship(_ name: String, in data: [String: Any]) -> [String: String]? {
        ((data["relationships"] as? [String: Any])?[name] as? [String: Any])?["data"] as? [String: String]
    }

    // MARK: - Versions

    @Test func aVersionCanShowAnIconOfTheBuild() async throws {
        let response = """
        {"data":{"type":"appStoreVersionExperimentTreatments","id":"tr-1","attributes":{"name":"Version B","appIconName":"AppIcon-Warm",
          "appIcon":{"templateUrl":"https://icons.example/warm/{w}x{h}bb.{f}","width":1024,"height":1024}}}}
        """
        let transport = FakeHTTPTransport([.init(statusCode: 201, body: response)])
        let treatment = try await client(transport).createProductPageTreatment(experimentID: "exp-9", name: "Version B", iconName: "AppIcon-Warm")

        let data = try data(transport.requests.first)
        #expect((data["attributes"] as? [String: String]) == ["name": "Version B", "appIconName": "AppIcon-Warm"])
        #expect(relationship("appStoreVersionExperimentV2", in: data) == ["type": "appStoreVersionExperiments", "id": "exp-9"])
        #expect(treatment.iconName == "AppIcon-Warm")
        #expect(treatment.iconURLTemplate == "https://icons.example/warm/{w}x{h}bb.{f}")
    }

    @Test func aVersionWithTheAppsIconSendsNone() async throws {
        let response = #"{"data":{"type":"appStoreVersionExperimentTreatments","id":"tr-1","attributes":{"name":"Version A","appIcon":null}}}"#
        let transport = FakeHTTPTransport([.init(statusCode: 201, body: response)])
        let treatment = try await client(transport).createProductPageTreatment(experimentID: "exp-9", name: "Version A", iconName: nil)
        #expect(try (data(transport.requests.first)["attributes"] as? [String: String]) == ["name": "Version A"])
        #expect(treatment == ProductPageTreatment(id: "tr-1", name: "Version A"))
    }

    /// Apple lists an icon once per size: the ones the app can switch to,
    /// each name once.
    @Test func aBuildsIconsATestCanShow() async throws {
        let body = """
        {"data":[
          {"type":"buildIcons","id":"1","attributes":{"name":"AppIcon","iconType":"APP_STORE"}},
          {"type":"buildIcons","id":"2","attributes":{"name":"AppIcon-Warm","iconType":"ALTERNATE_EXPERIMENT",
            "iconAsset":{"templateUrl":"https://icons.example/warm/{w}x{h}bb.{f}","width":1024,"height":1024}}},
          {"type":"buildIcons","id":"3","attributes":{"name":"AppIcon-Warm","iconType":"ALTERNATE_EXPERIMENT"}},
          {"type":"buildIcons","id":"4","attributes":{"name":"AppIcon-Night","iconType":"ALTERNATE_EXPERIMENT"}},
          {"type":"buildIcons","id":"5","attributes":{"iconType":"ALTERNATE_EXPERIMENT"}}
        ]}
        """
        let transport = FakeHTTPTransport([.init(body: body)])
        let icons = try await client(transport).buildTestIcons(buildID: "b-204")
        #expect(transport.requests.first?.url?.path() == "/v1/builds/b-204/icons")
        #expect(icons == [
            BuildIcon(name: "AppIcon-Warm", urlTemplate: "https://icons.example/warm/{w}x{h}bb.{f}"), BuildIcon(name: "AppIcon-Night", urlTemplate: nil),
        ])
    }

    // MARK: - Its page's sets

    @Test func aVersionsSetsAreMadeOnItsPage() throws {
        let media = ProductPageMedia.screenshots
        let create = media.createSet(localizationID: "trl-de", displayType: .iPhone, owner: .testVersion)
        let body = try #require(create.body)
        let object = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        let data = try #require(object["data"] as? [String: Any])
        #expect(create.path == "/v1/appScreenshotSets")
        #expect(relationship("appStoreVersionExperimentTreatmentLocalization", in: data) == [
            "type": "appStoreVersionExperimentTreatmentLocalizations", "id": "trl-de",
        ])
        #expect(relationship("appCustomProductPageLocalization", in: data) == nil)
        #expect(ProductPageMedia.appPreviews.setsPath(localizationID: "trl-de", displayType: .iPhone, owner: .testVersion)
            .hasPrefix("/v1/appStoreVersionExperimentTreatmentLocalizations/trl-de/appPreviewSets?"))
        #expect(media.setsPath(localizationID: "l-1", displayType: .iPhone, owner: .customProductPage)
            .hasPrefix("/v1/appCustomProductPageLocalizations/l-1/appScreenshotSets?"), "A custom product page's stay as they were")
    }

    // MARK: - Stopping and using

    @Test func stoppingSetsStartedToFalse() async throws {
        let response = #"{"data":{"type":"appStoreVersionExperiments","id":"exp-9","attributes":{"state":"STOPPED"}}}"#
        let transport = FakeHTTPTransport([.init(body: response)])
        try await client(transport).stopProductPageExperiment(id: "exp-9")

        let request = try #require(transport.requests.first)
        #expect(request.httpMethod == "PATCH")
        #expect(request.url?.path() == "/v2/appStoreVersionExperiments/exp-9")
        #expect(try (data(request)["attributes"] as? [String: Bool]) == ["started": false])
    }

    @Test func usingAVersionNamesOneAppStoreVersion() async throws {
        let transport = FakeHTTPTransport([.init(statusCode: 201, body: #"{"data":{"type":"appStoreVersionPromotions","id":"pr-1"}}"#)])
        try await client(transport).promoteProductPageTreatment(id: "tr-2", storeVersionID: "v-13")

        let request = try #require(transport.requests.first)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/v1/appStoreVersionPromotions")
        let data = try data(request)
        #expect(data["type"] as? String == "appStoreVersionPromotions")
        #expect(relationship("appStoreVersion", in: data) == ["type": "appStoreVersions", "id": "v-13"])
        #expect(relationship("appStoreVersionExperimentTreatment", in: data) == ["type": "appStoreVersionExperimentTreatments", "id": "tr-2"])
    }
}

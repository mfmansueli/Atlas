//
//  LiveReleaseServicesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Submitting and releasing against App Store Connect: which version is
/// followed, and the requests each action sends, in order.
@MainActor
@Suite("Release · App Store Connect")
struct LiveReleaseServicesTests {
    private static let done = CannedHTTPResponse(statusCode: 200, body: #"{"data":{"type":"x","id":"x"}}"#)
    private static let none = CannedHTTPResponse(statusCode: 200, body: #"{"data":null}"#)

    private func services(_ transport: FakeHTTPTransport) -> LiveReleaseServices {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.readRetry = .never
        return LiveReleaseServices(client: client)
    }

    private func body(_ request: URLRequest) -> [String: Any] {
        let object = request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
        return object?["data"] as? [String: Any] ?? [:]
    }

    /// The writes, in order; the reads are routed.
    private func calls(_ transport: FakeHTTPTransport) -> [String] {
        transport.requests.filter { $0.httpMethod != "GET" }.map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
    }

    private func writes(_ transport: FakeHTTPTransport) -> [URLRequest] {
        transport.requests.filter { $0.httpMethod != "GET" }
    }

    private typealias Version = AppStoreConnectResource<AppStoreVersionReleaseAttributes>

    private func version(_ id: String, _ state: String, platform: String = "IOS", created: String) -> Version {
        AppStoreConnectResource(type: "appStoreVersions", id: id, attributes: AppStoreVersionReleaseAttributes(
            versionString: id, platform: platform, appStoreState: nil, appVersionState: state, createdDate: created, copyright: nil,
            releaseType: nil, earliestReleaseDate: nil
        ))
    }

    // MARK: - Which version

    @Test func theVersionInReviewIsFollowedBeforeTheOneBeingPrepared() {
        let versions = [
            version("1.5", "PREPARE_FOR_SUBMISSION", created: "2026-11-10"),
            version("1.4", "IN_REVIEW", created: "2026-11-01"),
            version("1.3", "READY_FOR_DISTRIBUTION", created: "2026-10-01"),
        ]
        #expect(LiveReleaseServices.followed(versions, platform: "IOS")?.id == "1.4")
    }

    @Test func otherwiseTheOneBeingPreparedThenTheLiveOne() {
        let live = version("1.3", "READY_FOR_DISTRIBUTION", created: "2026-10-01")
        let old = version("1.2", "REPLACED_WITH_NEW_VERSION", created: "2026-09-01")
        let next = version("1.4", "PREPARE_FOR_SUBMISSION", created: "2026-11-01")
        #expect(LiveReleaseServices.followed([old, live, next], platform: "IOS")?.id == "1.4")
        #expect(LiveReleaseServices.followed([old, live], platform: "IOS")?.id == "1.3")
        #expect(LiveReleaseServices.followed([], platform: "IOS") == nil)
    }

    @Test func thePlatformPicksAmongVersions() {
        let iOS = version("1.4", "PREPARE_FOR_SUBMISSION", created: "2026-11-01")
        let mac = version("2.0", "WAITING_FOR_REVIEW", platform: "MAC_OS", created: "2026-11-02")
        #expect(LiveReleaseServices.followed([iOS, mac], platform: "IOS")?.id == "1.4")
        #expect(LiveReleaseServices.followed([iOS, mac], platform: "MAC_OS")?.id == "2.0")
        // Without a platform, the one on its way.
        #expect(LiveReleaseServices.followed([iOS, mac], platform: nil)?.id == "2.0")
        // A platform the app doesn't have falls back to what there is.
        #expect(LiveReleaseServices.followed([iOS], platform: "TV_OS")?.id == "1.4")
    }

    // MARK: - After submitting

    @Test func cancelingAndSubmittingAgainUpdateTheSubmission() async throws {
        // The second answers the look at whether Apple took it out.
        let transport = FakeHTTPTransport([Self.done, Self.none, Self.done, Self.done])
        try await services(transport).cancelSubmission("sub1")
        try await services(transport).resubmit("sub1", fixed: ["i1"])
        #expect(calls(transport) == [
            "PATCH /v1/reviewSubmissions/sub1", "PATCH /v1/reviewSubmissionItems/i1", "PATCH /v1/reviewSubmissions/sub1",
        ])
        #expect((body(writes(transport)[0])["attributes"] as? [String: Any])?["canceled"] as? Bool == true)
        #expect((body(writes(transport)[1])["attributes"] as? [String: Any])?["resolved"] as? Bool == true)
        #expect((body(writes(transport)[2])["attributes"] as? [String: Any])?["submitted"] as? Bool == true)
    }

    /// Apple keeps an item that's taken out of a sent review, marked.
    @Test func takingARejectedItemOutMarksItRemoved() async throws {
        let transport = FakeHTTPTransport([Self.done])
        try await services(transport).takeOut("i1")
        #expect(calls(transport) == ["PATCH /v1/reviewSubmissionItems/i1"])
        #expect((body(writes(transport)[0])["attributes"] as? [String: Any])?["removed"] as? Bool == true)
    }

    /// App Store Connect takes a submission out after it answers: the
    /// version is read again only once it's out.
    @Test func cancelingWaitsUntilAppleTookItOut() async throws {
        func submission(_ state: String) -> CannedHTTPResponse {
            CannedHTTPResponse(statusCode: 200, body: #"{"data":{"type":"reviewSubmissions","id":"sub1","attributes":{"state":"\#(state)"}}}"#)
        }
        let transport = FakeHTTPTransport([Self.done, submission("CANCELING"), submission("CANCELING"), submission("COMPLETE")])
        var services = services(transport)
        services.cancelCheckInterval = .zero
        try await services.cancelSubmission("sub1")
        #expect(transport.requests.map(\.httpMethod) == ["PATCH", "GET", "GET", "GET"])
        #expect(transport.requests.last?.url?.path() == "/v1/reviewSubmissions/sub1")
    }

    /// What was canceled stays canceled when the look after it fails.
    @Test func aFailedLookAfterCancelingIsntAnError() async throws {
        let transport = FakeHTTPTransport([Self.done, CannedHTTPResponse(statusCode: 500, body: "{}")])
        try await services(transport).cancelSubmission("sub1")
        #expect(calls(transport) == ["PATCH /v1/reviewSubmissions/sub1"])
    }

    @Test func releasingAsksForAReleaseOfTheVersion() async throws {
        let transport = FakeHTTPTransport([Self.done])
        try await services(transport).release(versionID: "v14")
        #expect(calls(transport) == ["POST /v1/appStoreVersionReleaseRequests"])
        let relationships = body(transport.requests[0])["relationships"] as? [String: Any]
        #expect(((relationships?["appStoreVersion"] as? [String: Any])?["data"] as? [String: Any])?["id"] as? String == "v14")
    }

    @Test func pausingResumingAndReleasingToEveryoneSetThePhasedReleasesState() async throws {
        let transport = FakeHTTPTransport([Self.done, Self.done, Self.done])
        try await services(transport).setPhasedRelease("ph1", to: .paused)
        try await services(transport).setPhasedRelease("ph1", to: .active)
        try await services(transport).setPhasedRelease("ph1", to: .complete)
        #expect(Set(calls(transport)) == ["PATCH /v1/appStoreVersionPhasedReleases/ph1"])
        let states = transport.requests.map { (body($0)["attributes"] as? [String: Any])?["phasedReleaseState"] as? String }
        #expect(states == ["PAUSED", "ACTIVE", "COMPLETE"])
    }

    @Test func buildsAndPhasedReleasesAreReadFromTheirResources() {
        let build = LiveReleaseServices.build(AppStoreConnectResource(type: "builds", id: "b1", attributes: BuildAttributes(
            version: "212", uploadedDate: "2026-11-15T10:00:00Z", processingState: "VALID", expired: false, usesNonExemptEncryption: false
        )))
        #expect(build.number == "212")
        #expect(build.isSelectable)
        #expect(build.usesNonExemptEncryption == false)
        let unknown = LiveReleaseServices.build(AppStoreConnectResource(type: "builds", id: "b2", attributes: BuildAttributes(
            version: "213", uploadedDate: nil, processingState: nil, expired: nil, usesNonExemptEncryption: nil
        )))
        #expect(unknown.processing == .processing)
        #expect(!unknown.isSelectable)
    }
}

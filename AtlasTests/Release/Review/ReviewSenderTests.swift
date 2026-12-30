//
//  ReviewSenderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Submit for Review against App Store Connect: which draft is used, what
/// goes in it and in which order, and what's left when it's refused.
@Suite("Submit · Sending a review")
struct ReviewSenderTests {
    private static let done = CannedHTTPResponse(statusCode: 200, body: #"{"data":{"type":"x","id":"x"}}"#)
    private static let noContent = CannedHTTPResponse(statusCode: 204, body: "")
    private static let empty = CannedHTTPResponse(statusCode: 200, body: #"{"data":[]}"#)
    private static let none = CannedHTTPResponse(statusCode: 200, body: #"{"data":null}"#)
    private static let phased = CannedHTTPResponse(
        statusCode: 200, body: #"{"data":{"type":"appStoreVersionPhasedReleases","id":"ph1","attributes":{"phasedReleaseState":"INACTIVE"}}}"#
    )
    private static let created = made("reviewSubmissions", "sub1")
    private static let refused = CannedHTTPResponse(statusCode: 409, body: #"""
    {"errors":[{"status":"409","code":"STATE_ERROR","title":"Not allowed","detail":"You must provide a value for the attribute 'deepLink'."}]}
    """#)

    private static let family = ReviewItemPart(kind: .subscription, resourceID: "family-v1")
    private static let group = ReviewItemPart(kind: .subscriptionGroup, resourceID: "group-v1")
    private static let diary = ReviewItemPart(kind: .productPage, resourceID: "page-v1")
    private static let mood = ReviewItemPart(kind: .event, resourceID: "event-mood")
    private static let version = ReviewItemPart(kind: .version, resourceID: "v14")

    private static func made(_ type: String, _ id: String) -> CannedHTTPResponse {
        CannedHTTPResponse(statusCode: 201, body: #"{"data":{"type":"\#(type)","id":"\#(id)"}}"#)
    }

    private static func item(_ id: String) -> CannedHTTPResponse { made("reviewSubmissionItems", id) }

    /// A submission in the list, with the version it carries.
    private static func submission(_ id: String, _ state: String, version: String? = nil) -> String {
        let relationship = version.map { #","relationships":{"appStoreVersionForReview":{"data":{"type":"appStoreVersions","id":"\#($0)"}}}"# } ?? ""
        return #"{"type":"reviewSubmissions","id":"\#(id)","attributes":{"state":"\#(state)"}\#(relationship)}"#
    }

    private static func inside(_ parts: [ReviewItemPart], state: String = "READY_FOR_REVIEW") -> CannedHTTPResponse {
        let items = parts.enumerated().compactMap { index, part in
            part.kind.reference.map { reference in
                #"{"type":"reviewSubmissionItems","id":"i\#(index)","attributes":{"state":"\#(state)"},"relationships":{"\#(reference.relationship)":{"data":{"type":"\#(reference.type)","id":"\#(part.resourceID)"}}}}"#
            }
        }
        return CannedHTTPResponse(statusCode: 200, body: #"{"data":[\#(items.joined(separator: ","))]}"#)
    }

    /// What App Store Connect has: the reads are routed, so `responses` are
    /// the answers to the writes, in order.
    private static func transport(
        _ responses: [CannedHTTPResponse], submissions: [String] = [], inside: [String: CannedHTTPResponse] = [:], phased: CannedHTTPResponse = none
    ) -> FakeHTTPTransport {
        let routes = inside.map { (text: "/reviewSubmissions/\($0.key)/items", response: $0.value) } + [
            // Only the read: making and deleting one take the next response.
            (text: "/appStoreVersions/v14/appStoreVersionPhasedRelease", response: phased),
            (text: "/apps/42/reviewSubmissions", response: CannedHTTPResponse(statusCode: 200, body: #"{"data":[\#(submissions.joined(separator: ","))]}"#)),
        ]
        return FakeHTTPTransport(responses, routes: routes)
    }

    private func sender(_ transport: FakeHTTPTransport) -> ReviewSender {
        ReviewSender(client: AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport))
    }

    private static func plan(
        _ parts: [ReviewItemPart] = [], with version: SubmissionPlan.Version? = nil, known: Set<ReviewItemPart> = []
    ) -> SubmissionPlan {
        SubmissionPlan(appID: "42", platform: "IOS", version: version, parts: parts, knownParts: known.union(parts))
    }

    private static func version14(
        build: String = "b212", attached: String? = "b212", uses: Bool? = nil, timing: ReleaseTiming = .manual, isPhased: Bool? = false
    ) -> SubmissionPlan.Version {
        SubmissionPlan.Version(
            id: "v14", buildID: build, attachedBuildID: attached, usesNonExemptEncryption: uses, timing: timing, isPhased: isPhased
        )
    }

    /// The writes, in order.
    private func calls(_ transport: FakeHTTPTransport) -> [String] {
        writes(transport).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
    }

    private func writes(_ transport: FakeHTTPTransport) -> [URLRequest] {
        transport.requests.filter { $0.httpMethod != "GET" }
    }

    private func body(_ request: URLRequest) -> [String: Any] {
        let object = request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
        return object?["data"] as? [String: Any] ?? [:]
    }

    /// What each item added names: "subscriptionVersion family-v1".
    private func added(_ transport: FakeHTTPTransport) -> [String] {
        writes(transport).filter { $0.url?.path() == "/v1/reviewSubmissionItems" }.compactMap { request in
            let relationships = body(request)["relationships"] as? [String: Any] ?? [:]
            return relationships.first { $0.key != "reviewSubmission" }.map { name, value in
                let id = ((value as? [String: Any])?["data"] as? [String: Any])?["id"] as? String
                return "\(name) \(id ?? "")"
            }
        }
    }

    // MARK: - The version and what goes with it

    @Test func theVersionGoesFirstAndEverythingInOneReview() async throws {
        let transport = Self.transport([
            Self.done, Self.created, Self.item("i1"), Self.item("i2"), Self.item("i3"), Self.item("i4"), Self.item("i5"), Self.done,
        ])
        try await sender(transport).send(Self.plan([Self.mood, Self.diary, Self.group, Self.family], with: Self.version14()))
        #expect(calls(transport).first == "PATCH /v1/appStoreVersions/v14")
        #expect(calls(transport).last == "PATCH /v1/reviewSubmissions/sub1")
        #expect(calls(transport).count(where: { $0 == "POST /v1/reviewSubmissions" }) == 1)
        // A new group before its subscription.
        #expect(added(transport) == [
            "appStoreVersion v14", "subscriptionGroupVersion group-v1", "subscriptionVersion family-v1", "appCustomProductPageVersion page-v1",
            "appEvent event-mood",
        ])
    }

    /// Purchases are items of the review: the two requests Apple deprecated
    /// aren't used.
    @Test func purchasesArentSubmittedApart() async throws {
        let transport = Self.transport([Self.created, Self.item("i1"), Self.done])
        try await sender(transport).send(Self.plan([Self.family]))
        #expect(calls(transport) == ["POST /v1/reviewSubmissions", "POST /v1/reviewSubmissionItems", "PATCH /v1/reviewSubmissions/sub1"])
    }

    @Test func anotherBuildAndTheEncryptionAnswerGoFirst() async throws {
        let transport = Self.transport([Self.done, Self.done, Self.done, Self.done, Self.created, Self.item("i1"), Self.done])
        let date = Date(timeIntervalSince1970: 1_794_830_400)
        try await sender(transport).send(Self.plan(with: Self.version14(build: "b213", uses: false, timing: .scheduled(date), isPhased: true)))
        #expect(calls(transport) == [
            "PATCH /v1/appStoreVersions/v14/relationships/build",
            "PATCH /v1/builds/b213",
            "PATCH /v1/appStoreVersions/v14",
            "POST /v1/appStoreVersionPhasedReleases",
            "POST /v1/reviewSubmissions",
            "POST /v1/reviewSubmissionItems",
            "PATCH /v1/reviewSubmissions/sub1",
        ])
        let sent = writes(transport)
        #expect((body(sent[1])["attributes"] as? [String: Any])?["usesNonExemptEncryption"] as? Bool == false)
        let release = body(sent[2])["attributes"] as? [String: Any]
        #expect(release?["releaseType"] as? String == "SCHEDULED")
        #expect(release?["earliestReleaseDate"] as? String == "2026-11-16T12:00:00Z")
        #expect((body(sent[6])["attributes"] as? [String: Any])?["submitted"] as? Bool == true)
    }

    /// An app's first version can't be released a few people at a time.
    @Test func aFirstVersionAsksNothingOfThePhasedRelease() async throws {
        let transport = Self.transport([Self.done, Self.created, Self.item("i1"), Self.done], phased: Self.phased)
        try await sender(transport).send(Self.plan(with: Self.version14(isPhased: nil)))
        #expect(!transport.requests.contains { $0.url?.path().contains("hasedRelease") == true })
    }

    /// SimProps: an earlier try had made the phased release and an empty
    /// draft. Neither is made again.
    @Test func whatAnEarlierTryMadeIsUsed() async throws {
        let transport = Self.transport(
            [Self.done, Self.item("i1"), Self.done], submissions: [Self.submission("sub7", "READY_FOR_REVIEW")], inside: ["sub7": Self.empty],
            phased: Self.phased
        )
        try await sender(transport).send(Self.plan(with: Self.version14(isPhased: true)))
        #expect(calls(transport) == [
            "PATCH /v1/appStoreVersions/v14", "POST /v1/reviewSubmissionItems", "PATCH /v1/reviewSubmissions/sub7",
        ])
    }

    @Test func aPhasedReleaseNotWantedIsRemoved() async throws {
        let transport = Self.transport([Self.done, Self.noContent, Self.created, Self.item("i1"), Self.done], phased: Self.phased)
        try await sender(transport).send(Self.plan(with: Self.version14(isPhased: false)))
        #expect(calls(transport).contains("DELETE /v1/appStoreVersionPhasedReleases/ph1"))
    }

    // MARK: - Drafts

    @Test func anOpenDraftIsUsedAndWhatsInItIsntAddedTwice() async throws {
        let transport = Self.transport(
            [Self.item("i9"), Self.done], submissions: [Self.submission("sub7", "READY_FOR_REVIEW")], inside: ["sub7": Self.inside([Self.mood])]
        )
        try await sender(transport).send(Self.plan([Self.mood, Self.diary]))
        #expect(added(transport) == ["appCustomProductPageVersion page-v1"])
        #expect(calls(transport).last == "PATCH /v1/reviewSubmissions/sub7")
    }

    @Test func whatThePersonLeftOutLeavesTheDraft() async throws {
        let transport = Self.transport(
            [Self.noContent, Self.item("i9"), Self.done], submissions: [Self.submission("sub7", "READY_FOR_REVIEW")],
            inside: ["sub7": Self.inside([Self.mood])]
        )
        try await sender(transport).send(Self.plan([Self.diary], known: [Self.mood]))
        #expect(calls(transport) == ["DELETE /v1/reviewSubmissionItems/i0", "POST /v1/reviewSubmissionItems", "PATCH /v1/reviewSubmissions/sub7"])
    }

    /// Something nobody saw in the sheet: it stops, and nothing is written.
    @Test func whatSomebodyElseAddedStopsIt() async {
        let transport = Self.transport([], submissions: [Self.submission("sub7", "READY_FOR_REVIEW")], inside: ["sub7": Self.inside([Self.mood])])
        let error = await #expect(throws: SubmissionFailure.self) { try await sender(transport).send(Self.plan([Self.diary])) }
        guard case .someoneAdded? = error?.step else {
            Issue.record("Stopped for another reason: \(String(describing: error?.step))")
            return
        }
        #expect(calls(transport).isEmpty)
    }

    /// The version's review goes even while the one without a version is
    /// with Apple, and the other way round.
    @Test func eachPlatformHasTwoPlaces() async throws {
        let alone = Self.transport(
            [Self.created, Self.item("i1"), Self.done], submissions: [Self.submission("sub7", "IN_REVIEW", version: "v14")],
            inside: ["sub7": Self.inside([Self.version])]
        )
        try await sender(alone).send(Self.plan([Self.diary]))
        #expect(calls(alone).last == "PATCH /v1/reviewSubmissions/sub1")

        let taken = Self.transport([], submissions: [Self.submission("sub8", "WAITING_FOR_REVIEW")], inside: ["sub8": Self.inside([Self.mood])])
        let error = await #expect(throws: SubmissionFailure.self) { try await sender(taken).send(Self.plan([Self.diary])) }
        #expect(error?.step == .placeTaken(withVersion: false))
        #expect(calls(taken).isEmpty)
    }

    /// A thing goes in one draft at a time: it leaves the other, and that
    /// one is canceled when nothing's left in it.
    @Test func whatAnotherDraftHoldsMovesHere() async throws {
        let transport = Self.transport(
            [Self.done, Self.item("i9"), Self.noContent, Self.item("i10"), Self.done, Self.done],
            submissions: [Self.submission("sub7", "READY_FOR_REVIEW", version: "v14"), Self.submission("sub8", "READY_FOR_REVIEW")],
            inside: ["sub7": Self.inside([]), "sub8": Self.inside([Self.mood])]
        )
        try await sender(transport).send(Self.plan([Self.mood], with: Self.version14(isPhased: nil)))
        #expect(calls(transport) == [
            "PATCH /v1/appStoreVersions/v14",
            "POST /v1/reviewSubmissionItems",
            "DELETE /v1/reviewSubmissionItems/i0",
            "POST /v1/reviewSubmissionItems",
            "PATCH /v1/reviewSubmissions/sub7",
            "PATCH /v1/reviewSubmissions/sub8",
        ])
        #expect((body(writes(transport)[5])["attributes"] as? [String: Any])?["canceled"] as? Bool == true)
    }

    // MARK: - Refused

    /// Alba 1.2.0: an event without a deep link was refused after the
    /// version went in. What was added comes out, and the draft goes.
    @Test func aRefusedItemLeavesNoDraftBehind() async {
        let transport = Self.transport([
            Self.done, Self.created, Self.item("i1"), Self.refused, Self.noContent, Self.done,
        ])
        let error = await #expect(throws: SubmissionFailure.self) {
            try await sender(transport).send(Self.plan([Self.mood], with: Self.version14(isPhased: nil)))
        }
        #expect(error?.step == .add(Self.mood))
        #expect(error?.leavesDraft == false)
        #expect(error?.refusedParts(among: [Self.mood, Self.diary]) == [Self.mood])
        #expect(Array(calls(transport).suffix(2)) == ["DELETE /v1/reviewSubmissionItems/i1", "PATCH /v1/reviewSubmissions/sub1"])
        #expect((writes(transport).last.map(body)?["attributes"] as? [String: Any])?["canceled"] as? Bool == true)
    }

    /// The draft was there before: only what this try added comes out.
    @Test func aRefusalKeepsADraftThatWasThere() async {
        let transport = Self.transport(
            [Self.item("i8"), Self.refused, Self.noContent], submissions: [Self.submission("sub7", "READY_FOR_REVIEW")],
            inside: ["sub7": Self.inside([Self.family])]
        )
        let error = await #expect(throws: SubmissionFailure.self) {
            try await sender(transport).send(Self.plan([Self.family, Self.diary, Self.mood]))
        }
        #expect(error?.step == .add(Self.mood))
        #expect(calls(transport).last == "DELETE /v1/reviewSubmissionItems/i8")
    }

    /// Apple's own failure isn't a no: the draft stays, so the next try goes
    /// on from it.
    @Test func aLostConnectionKeepsTheDraft() async {
        let transport = Self.transport([Self.created, Self.item("i1")])
        let error = await #expect(throws: SubmissionFailure.self) {
            try await sender(transport).send(Self.plan([Self.diary, Self.mood]))
        }
        #expect(error?.step == .add(Self.mood))
        #expect(error?.leavesDraft == true)
        #expect(error?.isRefusal == false)
        #expect(!calls(transport).contains { $0.hasPrefix("DELETE") })
    }

    @Test func aRefusedReleaseStopsBeforeAnyDraft() async {
        let transport = Self.transport([Self.refused])
        let error = await #expect(throws: SubmissionFailure.self) { try await sender(transport).send(Self.plan(with: Self.version14())) }
        #expect(error?.step == .release)
        #expect(calls(transport).count == 1)
    }

    @Test func appleTakesTwoHundredAtMost() async {
        let transport = Self.transport([])
        let many = (0...SubmissionPlan.limit).map { ReviewItemPart(kind: .event, resourceID: "e\($0)") }
        let error = await #expect(throws: SubmissionFailure.self) { try await sender(transport).send(Self.plan(many)) }
        #expect(error?.step == .tooMany)
        #expect(transport.requests.isEmpty)
    }

    @Test func anEmptyPlanSendsNothing() async throws {
        let transport = Self.transport([])
        try await sender(transport).send(Self.plan())
        #expect(transport.requests.isEmpty)
    }

    // MARK: - Again

    /// SimProps 1.0.0 after its rejection: its own review goes back, not a
    /// new one App Store Connect refuses.
    @Test func aRejectedVersionGoesBackInItsOwnReview() async throws {
        let transport = Self.transport(
            [Self.done, Self.done, Self.done], submissions: [Self.submission("sub7", "UNRESOLVED_ISSUES", version: "v14")],
            inside: ["sub7": Self.inside([Self.version], state: "REJECTED")]
        )
        try await sender(transport).send(Self.plan(with: Self.version14(isPhased: nil)))
        #expect(calls(transport) == [
            "PATCH /v1/appStoreVersions/v14", "PATCH /v1/reviewSubmissionItems/i0", "PATCH /v1/reviewSubmissions/sub7",
        ])
        #expect((body(writes(transport)[1])["attributes"] as? [String: Any])?["resolved"] as? Bool == true)
    }

    /// App Store Connect once took a version again without `resolved`: a
    /// refusal there doesn't stop the review.
    @Test func aRefusedResolvedDoesntStopIt() async throws {
        let transport = Self.transport([Self.refused, Self.done])
        try await sender(transport).resubmit("sub7", fixed: ["i0"])
        #expect(calls(transport).last == "PATCH /v1/reviewSubmissions/sub7")
    }
}

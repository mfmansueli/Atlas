//
//  EventSubmitPreflightTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Submit sheet's check of each ticked In-App Event before it goes
/// with the version (Alba 1.2.0: three events without a deep link made
/// App Store Connect refuse the whole submission).
@MainActor
@Suite("Release · In-App Events")
struct EventSubmitPreflightTests {
    typealias Events = SampleInAppEventsData

    private static func build(_ number: String) -> ReleaseBuild {
        ReleaseBuild(id: "b\(number)", number: number, uploaded: nil, processing: .valid)
    }

    private static let claimed = ProjectLinkClaimsState.read(folder: "/Lumen", claims: ProjectLinkClaims(schemes: ["lumen"], targets: ["Lumen"]))

    private static func report(opens: Bool = true, build: String = "1.4 (212)", needsPremium: Bool = false) -> InAppEventDeepLinkReport {
        InAppEventDeepLinkReport(
            eventID: Events.moodID, deepLink: Events.moodDeepLink, opens: opens, shows: "The Mood Calendar", beforeStart: "Starts Nov 24",
            needsPremium: needsPremium, location: "Lumen/LumenApp.swift:48", build: build, testedInSimulator: true,
            problems: opens ? [] : ["LumenApp has no onOpenURL."], client: "Claude Code", date: .now
        )
    }

    private func preflight(
        _ event: InAppEvent = Events.mood, changes: [PendingChange] = [], state: ProjectLinkClaimsState = claimed,
        report: InAppEventDeepLinkReport? = nil, build: String = "212"
    ) -> EventSubmitPreflight {
        let builder = InAppEventChangeBuilder(appID: "lumen")
        let claim = InAppEventLinkClaim.of(builder.value(.deepLink, of: event, in: changes), in: state)
        let items = InAppEventReviewItem.items(
            for: event, changes: changes, builder: builder, claim: claim, appName: "Lumen Journal", now: SampleReleaseData.today
        )
        return EventSubmitPreflight.check(
            event, items: items, link: (claim, report), build: Self.build(build), appName: "Lumen Journal"
        )
    }

    // MARK: - Before submitting

    @Test func anEventWithoutADeepLinkCantGo() throws {
        var event = Events.mood
        event.deepLink = nil
        let result = preflight(event)
        #expect(result.blocks)
        #expect(result.missing.map(\.id) == ["deepLink"])
        #expect(result.missing[0].text == "No deep link: Open on the card has nowhere to go.")

        // One waiting in Review & Push goes first, so it counts.
        let change = try #require(InAppEventChangeBuilder(appID: "lumen").detailChange(.deepLink, to: "lumen://mood", of: event, source: .you))
        #expect(!preflight(event, changes: [change]).blocks)
        // An assistant's waits for Accept.
        var suggested = change
        suggested.awaitingAcceptance = "Accept it."
        #expect(preflight(event, changes: [suggested]).blocks)
    }

    @Test func aLinkTheProjectDoesntClaimCantGo() {
        let state = ProjectLinkClaimsState.read(folder: "/Lumen", claims: ProjectLinkClaims(targets: ["Lumen"]))
        let result = preflight(state: state)
        #expect(result.blocks)
        #expect(result.missing.map(\.text) == ["Lumen Journal doesn’t open lumen:// links yet"])
    }

    @Test func aLinkNobodyCheckedStillGoes() {
        for result in [preflight(), preflight(state: .noFolder)] {
            #expect(!result.blocks)
            #expect(result.warnings.isEmpty)
        }
    }

    @Test func aCheckThatFailedWarnsButDoesntBlock() {
        let result = preflight(report: Self.report(opens: false))
        #expect(!result.blocks)
        #expect(result.warnings == ["Claude Code found that Lumen Journal doesn’t open its deep link yet. LumenApp has no onOpenURL."])
    }

    @Test func anOlderBuildThanTheCheckedOneWarns() {
        let result = preflight(report: Self.report(), build: "211")
        #expect(!result.blocks)
        #expect(result.warnings == ["Build 211 is older than the build where Lumen Journal opens these links (212)."])
        // The checked build or a newer one: nothing to say.
        #expect(preflight(report: Self.report(), build: "212").warnings.isEmpty)
        #expect(preflight(report: Self.report(), build: "213").warnings.isEmpty)
    }

    @Test func aFreeEventLandingOnPremiumIsWarned() {
        let result = preflight(report: Self.report(needsPremium: true))
        #expect(result.warnings == ["Its deep link lands on Premium, but the event is free. App Review rejects that."])
    }
}
#endif

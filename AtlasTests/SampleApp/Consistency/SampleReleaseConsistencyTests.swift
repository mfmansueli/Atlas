//
//  SampleReleaseConsistencyTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Every page of the Sample App says the same about 1.4: its build, how it
/// goes out and what App Review did with it, from the missing Italian text to
/// the release.
@MainActor
@Suite("Sample App · one release", .sampleStage)
struct SampleReleaseConsistencyTests {
    private func pages(_ sample: SampleWorkspace) async throws -> (information: AppInformationContent, status: ReleaseStatus) {
        let information = try await sample.services.appInformation.content(for: sample.app, versionID: nil)
        let status = try await sample.services.release.status(for: sample.app, platform: nil)
        return try (information, #require(status))
    }

    private func plan(_ timing: ReleaseTiming = .manual, isPhased: Bool = true, parts: [ReviewItemPart] = []) -> SubmissionPlan {
        let build = SampleFacts.buildID(SampleFacts.buildNumber)
        return SubmissionPlan(
            appID: SampleApps.AppID.lumen, platform: "IOS",
            version: SubmissionPlan.Version(
                id: SampleReleaseData.versionID, buildID: build, attachedBuildID: build, usesNonExemptEncryption: false, timing: timing, isPhased: isPhased
            ),
            parts: parts
        )
    }

    @Test func everyPageHasTheSameBuild() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let (information, status) = try await pages(sample)
        #expect(information.version?.id == status.version.id)
        #expect(information.version?.versionString == status.version.versionString)
        #expect(information.export.buildNumber == SampleFacts.buildNumber)
        #expect(status.attachedBuild?.number == SampleFacts.buildNumber)
        #expect(information.export.buildID == status.attachedBuildID)
        #expect(information.export.usesNonExemptEncryption == status.attachedBuild?.usesNonExemptEncryption)
    }

    @Test func appInformationAndTheReleaseCardReleaseItTheSameWay() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let (information, status) = try await pages(sample)
        #expect(information.general.release == .manual, "An approved 1.4 waits for Release Now, a step of the sample")
        #expect(status.version.timing == .manual)
    }

    @Test func aPushedChoiceIsTheReleaseCardsToo() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let before = try await pages(sample).information
        let builder = AppInformationChangeBuilder(appID: sample.app.id, ids: before.ids)
        let change = try #require(builder.releaseChange(from: (before.general.release, nil), to: (.afterApproval, nil)))
        try await sample.push.keepsHere?(change)
        let (information, status) = try await pages(sample)
        #expect(information.general.release == .afterApproval)
        #expect(status.version.timing == .afterApproval)
        #expect(sample.releaseState.approvedPhase == .phased, "Approved, it's out without Release Now")
    }

    @Test func whatSubmitChoseIsAppInformationsToo() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        try await sample.services.release.submit(plan(.afterApproval))
        let (information, status) = try await pages(sample)
        #expect(information.general.release == .afterApproval)
        #expect(status.version.timing == .afterApproval)
    }

    @Test(arguments: [
        (ReleaseTiming.manual, true, SampleReleasePhase.pending), (.scheduled(.distantFuture), false, .pending),
        (.afterApproval, true, .phased), (.afterApproval, false, .live),
    ])
    func anApprovalDoesWhatTheCardSays(timing: ReleaseTiming, isPhased: Bool, phase: SampleReleasePhase) async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        try await sample.services.release.submit(plan(timing, isPhased: isPhased))
        let review = try #require(sample.releaseState.versionReview)
        sample.releaseState.answer(.approval, to: review.id)
        #expect(sample.releaseState.phase == phase)
    }

    /// The reviewer's way through the sample.
    @Test func theDemosPathWorksToTheEnd() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        #expect(sample.push.isSample, "Nothing goes to Apple")

        let missing = SampleReleaseData.missingLocale
        let page = try await sample.services.storePage.content(for: sample.app, versionID: nil)
        #expect(page.locales.filter { (page.texts[$0]?[.whatsNew] ?? "").isEmpty } == [missing])
        let suggestion = sample.suggestions.open(for: sample.app.id).first { $0.target == .storePage(missing, .whatsNew) }
        #expect(suggestion?.value == SampleReleaseData.suggestedWhatsNew)

        let release = sample.services.release
        try await release.submit(plan())
        #expect(sample.releaseState.phase == .waiting)
        let review = try #require(sample.releaseState.versionReview)
        sample.releaseState.answer(.rejection, to: review.id)
        #expect(sample.releaseState.phase == .rejected)
        try await release.resubmit(review.id, fixed: [])
        #expect(sample.releaseState.phase == .waiting)
        sample.releaseState.answer(.approval, to: review.id)
        #expect(sample.releaseState.phase == .pending)
        #expect(try await pages(sample).status.version.timing == .manual)
        try await release.release(versionID: SampleReleaseData.versionID)
        #expect(sample.releaseState.phase == .phased)
    }

    /// Lumen has no page in App Store Connect: the sheet shows the made-up
    /// message itself.
    @Test func aRejectionShowsItsMessageInTheSheet() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let model = ReleaseViewModel(
            app: sample.app, services: sample.services, store: sample.release, queue: sample.changes, suggestions: sample.suggestions, push: sample.push,
            versions: sample.versions, events: sample.events
        )
        try await sample.services.release.submit(plan(parts: [ReviewItemPart(kind: .event, resourceID: SampleInAppEventsData.moodID)]))
        try sample.releaseState.answer(.rejection, to: #require(sample.releaseState.versionReview).id)
        await model.load()
        await model.readReview(force: true)

        let submission = try #require(model.submitFacts.withVersion)
        let content = SubmitContent.inside(submission, facts: model.submitFacts)
        let message = content.note?.text ?? content.rows.first?.lines.first?.text
        #expect(message == SampleRejection.message)
        #expect(content.note?.button == nil)
        #expect(!content.rows.contains { $0.button?.action == .readMessage })
    }

    /// Private diary is one page: Submit offers it under the IDs Product
    /// Pages has, and no longer once App Review approved it.
    @Test func submitAndProductPagesShareThePage() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let services = sample.services
        let offered = try await services.release.review(for: sample.app, platform: nil).pages
        let page = try #require(offered.first)
        let listed = try await services.productPages.pages(for: sample.app).pages.first { $0.id == page.id }
        #expect(listed?.name == page.name)
        #expect(listed?.editing?.id == page.versionID)

        try await services.release.submit(plan(parts: [ReviewItemPart(kind: .productPage, resourceID: page.versionID)]))
        let review = try #require(sample.releaseState.versionReview)
        sample.releaseState.answer(.approval, to: review.id)
        #expect(try await services.release.review(for: sample.app, platform: nil).pages.isEmpty)
        let approved = try await services.productPages.pages(for: sample.app).pages.first { $0.id == page.id }
        #expect(approved?.state == .approved)
    }
}

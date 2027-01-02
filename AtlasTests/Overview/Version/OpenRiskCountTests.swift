//
//  OpenRiskCountTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Submit sheet counts what Apple may reject the way the Overview's
/// "Apple may reject 1.4 for this" lists it.
@MainActor
@Suite("Submit · How many things Apple may reject")
struct OpenRiskCountTests {
    private typealias Support = OverviewTestSupport

    private let fixtures = ReleaseModelFixtures()
    private let center = ReviewRiskCenter()
    private let fixed = OverviewFixedStore()
    private let putOffs = OverviewPutOffStore()

    private func report(_ risks: [ReviewRisk]) {
        let report = ReviewRiskReport(
            appID: fixtures.app.id, appName: fixtures.app.name, checkedAt: .now, versionString: "1.4", risks: risks, notChecked: []
        )
        center.load(report, for: fixtures.app.id)
    }

    private func count(_ phase: SampleReleasePhase = .prepare) async -> Int {
        let (release, _) = await fixtures.model(phase, isWhatsNewComplete: true, encryption: .exempt)
        return release.openRiskCount(center: center, fixed: fixed, putOffs: putOffs)
    }

    @Test func nothingIsCountedBeforeTheFirstCheck() async {
        #expect(await count() == 0)
    }

    @Test func onlyWhatIsInTheWayCounts() async {
        report([Support.whatsNewRisk(), Support.privacyLinkRisk(), Support.risk(.whatsNew, "look", level: .check)])
        #expect(await count() == 2)
    }

    @Test func whatWasPutOffOrFixedDoesntCount() async {
        let links = Support.privacyLinkRisk()
        report([Support.whatsNewRisk(), links])
        putOffs.putOff("risk.\(links.id)", appID: fixtures.app.id)
        #expect(await count() == 1)
    }

    /// Saved from the Overview, answers go to Apple at once: the last
    /// check still says they're missing until it runs again.
    @Test func aQuestionAnsweredSinceTheCheckDoesntCount() async throws {
        let (release, services) = await fixtures.model(isWhatsNewComplete: true, encryption: .exempt)
        let information = AppInformationViewModel(app: fixtures.app, services: services.appInformation, queue: fixtures.queue)
        await information.load()
        release.appInformationModel = { information }
        let builder = OverviewQuestionBuilder(appName: fixtures.app.name)
        let open = try #require(information.unansweredAgeRatingQuestions)
        try await information.save(Dictionary(uniqueKeysWithValues: open.map { (builder.question($0), AgeRatingAnswer.negative.rawValue) }))
        #expect(information.unansweredAgeRatingQuestions == [])
        report([Support.risk(.ageRating, "unanswered", level: .blocksReview), Support.whatsNewRisk()])
        #expect(release.openRiskCount(center: center, fixed: fixed, putOffs: putOffs) == 1)
    }

    /// Apple has it already: the line would come too late.
    @Test func aVersionWithAppleHasNoLine() async {
        report([Support.whatsNewRisk()])
        #expect(await count(.waiting) == 0)
    }
}
#endif

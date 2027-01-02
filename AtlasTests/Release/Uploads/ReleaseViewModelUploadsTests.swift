//
//  ReleaseViewModelUploadsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Lumen Journal 1.4 without a ready build: the Submit sheet, the
/// Overview and the sidebar say the same thing about the newest upload.
@MainActor
@Suite("ReleaseViewModel · uploads")
struct ReleaseViewModelUploadsTests {
    private let fixtures = ReleaseModelFixtures()

    private func model(builds: [ReleaseBuild] = [], uploads: [BuildUpload]?) async -> ReleaseViewModel {
        let (model, _) = await fixtures.model(isWhatsNewComplete: true, encryption: .exempt)
        fixtures.release.status?.builds = builds
        fixtures.release.status?.uploads = uploads
        await model.refreshStatus()
        return model
    }

    private func facts(_ model: ReleaseViewModel) -> OverviewVersionFacts? {
        OverviewVersionFacts(release: model, content: nil, report: nil, fixed: [], isPutOff: { _ in false }, client: "Claude Code")
    }

    @Test func aRefusedUploadIsWhyTheVersionCantGo() async {
        let model = await model(uploads: [SampleReleaseData.refusedUpload])
        #expect(model.versionProblem?.text == "Apple couldn’t process build 214. Upload a new one.")
        #expect(facts(model)?.unfinishedBuild == SampleReleaseData.refusedUpload)
        #expect(!VersionStatusSummary.Needs(release: model).isProcessingBuild)
    }

    @Test func aBuildAppleIsProcessingIsWaitedFor() async {
        let processing = SampleReleaseData.builds.filter { $0.processing == .processing }
        let model = await model(builds: processing, uploads: SampleReleaseData.uploads.filter { $0.state == .processing })
        #expect(model.versionProblem?.text == "Apple is still processing build 213.")
        #expect(facts(model)?.unfinishedBuild?.state == .processing)
        #expect(VersionStatusSummary.Needs(release: model).isProcessingBuild)
    }

    @Test func withoutUploadsItNeedsABuildAsBefore() async {
        let model = await model(uploads: nil)
        #expect(model.versionProblem?.text == "It needs a build from Xcode.")
        #expect(facts(model)?.unfinishedBuild == nil)
    }

    /// 212 is ready: a newer one Apple refused stops nothing, and its row in
    /// the sheet says why it isn't there.
    @Test func aRefusedUploadBesideAReadyBuildStopsNothing() async {
        let model = await model(builds: SampleReleaseData.builds, uploads: [SampleReleaseData.refusedUpload] + SampleReleaseData.uploads)
        #expect(model.versionProblem == nil)
        #expect(model.status?.tries.withoutBuild.map(\.number) == ["214"])
    }
}
#endif

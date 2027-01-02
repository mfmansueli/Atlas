//
//  SamplePageTestAppStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The Sample App's page test: it runs over the sample data, can be
/// stopped, used and made again, and is kept in the sample's folder.
/// Nothing leaves the Mac.
@MainActor
@Suite("Page test · the Sample App")
struct SamplePageTestAppStoreTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "AtlasSamplePageTest-\(UUID().uuidString)", directoryHint: .isDirectory)

    @Test func itOpensOnARunningTest() async throws {
        let services = SamplePageTestServices(store: SamplePageTestAppStore(delay: .zero))
        let snapshot = try await services.snapshot(for: PageTestFixtures.app)
        let test = try #require(snapshot.test)
        #expect(test.isRunning)
        #expect(test.versions.map(test.title(of:)) == ["Version A", "Version B"])
        #expect(test.versions[1].treatment.iconName.map(snapshot.hasIcon(named:)) == true)
        #expect(snapshot.liveVersion != nil)
        #expect(snapshot.preparedVersion != nil)
    }

    @Test func aUsedVersionEndsTheTestAndIsKept() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SamplePageTestAppStore(folder: folder, delay: .zero)
        try await store.promoteProductPageTreatment(id: "sample-version-b", storeVersionID: "live")
        #expect(store.test?.usedVersion?.id == "sample-version-b")
        #expect(SamplePageTestAppStore(folder: folder, delay: .zero).test?.usedVersion?.id == "sample-version-b", "After a relaunch")
    }

    @Test func theVersionBeingPreparedCanBeRefusedOnce() async {
        let store = SamplePageTestAppStore(delay: .zero, refusesNext: true)
        let promotion = PageTestPromotion(requests: store)
        await promotion.use("sample-version-b", titled: "Version B", on: PageTestFixtures.live, andOn: PageTestFixtures.next)
        guard case .missed? = promotion.outcome else {
            Issue.record("\(String(describing: promotion.outcome)) didn't miss the version")
            return
        }
        await promotion.tryAgain("sample-version-b", titled: "Version B")
        #expect(promotion.outcome == .used)
    }

    @Test func oneTestAtATimeAndTheNextOneStartsWithItsScreenshots() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SamplePageTestAppStore(folder: folder, delay: .zero)
        let draft = PageTestDraft(name: "Calm", versions: [PageTestVersionDraft(sets: [PageTestFixtures.screenshots()])])
        let run = PageTestRun(
            requests: store, transport: store, calls: PageTestCalls(sleep: { _ in }), pollInterval: .zero, readFile: { Data($0.utf8) }
        )
        let blocked = await run.make(draft, for: PageTestFixtures.app, languages: ["en-US"])
        #expect(blocked == .inProgress(name: "Warm colors", state: "running"))

        try await store.stopProductPageExperiment(id: SamplePageTestData.testID)
        let made = await run.make(draft, for: PageTestFixtures.app, languages: ["en-US"])
        guard case .started = made else {
            Issue.record("\(made) didn't start")
            return
        }
        #expect(store.test?.name == "Calm")
        #expect(store.test?.isRunning == true)
        #expect(store.test?.versions.first?.screenshotCount == 1)
    }
}

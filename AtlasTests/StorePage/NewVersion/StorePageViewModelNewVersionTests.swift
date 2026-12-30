//
//  StorePageViewModelNewVersionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// New Version…: a version asked for by name, offered only when no version
/// is in progress, starting at the live number plus one, and queued in
/// Review & Push right away as one change that stays until it's pushed or
/// discarded.
@MainActor
@Suite("Store Page new version")
struct StorePageViewModelNewVersionTests {
    private let queue = ChangeQueue()

    private func makeModel(_ contents: [StorePageContent] = [StorePageContentFixtures.liveOnly]) async -> StorePageViewModel {
        let model = StorePageViewModel(app: StorePageContentFixtures.app, services: FakeStorePageServices(contents: contents), queue: queue)
        await model.load()
        return model
    }

    @Test func onlyTheLiveVersionStartsAtItsNumberPlusOne() async {
        let model = await makeModel()
        #expect(model.canCreateVersion)
        #expect(model.newVersionPlatforms == ["IOS"])
        #expect(model.newVersionStart == NewAppVersion(versionString: "1.10", platform: "IOS"))
        #expect(model.latestVersion(on: "IOS")?.versionString == "1.9")
    }

    @Test func aVersionInProgressMeansNoNewOne() async {
        let model = await makeModel([StorePageContentFixtures.editable, StorePageContentFixtures.live])
        #expect(!model.canCreateVersion)
        let problem = model.newVersionProblem(NewAppVersion(versionString: "2.1", platform: "IOS"))
        #expect(problem == .inProgress(versionString: "2.0", state: .prepareForSubmission))
    }

    @Test func addingQueuesItAndClosesTheSheet() async throws {
        let model = await makeModel()
        model.openNewVersion()
        #expect(model.sheet == .newVersion)

        #expect(model.queueNewVersion(NewAppVersion(versionString: " 2.0 ", platform: "IOS")))
        #expect(model.sheet == nil)
        #expect(model.toast?.text == "Version 2.0 waits in Review & Push. Its texts here go in with it.")
        let change = try #require(queue.change(id: "appStoreVersion.app1.IOS"))
        #expect(change.source == .you)
        #expect(change.title == "Version 2.0")
        #expect(model.queuedNewVersions == [NewAppVersion(versionString: "2.0", platform: "IOS")])
        #expect(!model.canCreateVersion)
    }

    @Test func aNumberAppStoreConnectWouldRefuseIsntQueued() async {
        let model = await makeModel()
        model.openNewVersion()
        #expect(model.newVersionProblem(NewAppVersion(versionString: "1.9", platform: "IOS")) == .notHigher(latest: "1.9"))
        #expect(!model.queueNewVersion(NewAppVersion(versionString: "1.9", platform: "IOS")))
        #expect(!model.queueNewVersion(NewAppVersion(versionString: "2.0 beta", platform: "IOS")))
        #expect(model.sheet == .newVersion)
        #expect(queue.changes.isEmpty)
    }

    @Test func aQueuedVersionOpensWithItsTextsWaitingWithIt() async throws {
        let model = await makeModel()
        #expect(model.tab == .live)
        model.queueNewVersion(NewAppVersion(versionString: "2.0", platform: "IOS"))

        let content = try #require(model.content)
        #expect(model.tab == .next)
        #expect(model.context?.nextNumber == "2.0")
        #expect(content.version.isQueued)
        #expect(content.versions.map(\.versionString) == ["2.0", "1.9"])
        #expect(model.isVersionEditable)
        // The version before's texts, to start from.
        #expect(model.value(.description, in: .englishUS) == StorePageContentFixtures.live.texts[.englishUS]?[.description])

        model.edit(.whatsNew, in: .englishUS, to: "A calmer timeline.")
        let text = try #require(queue.changes.first { $0.id != "appStoreVersion.app1.IOS" })
        #expect(text.dependsOn == "appStoreVersion.app1.IOS")
        #expect(text.newValue == "A calmer timeline.")
        #expect(text.requests.allSatisfy { QueuedVersionPlaceholder.all(in: $0).allSatisfy { $0.versionString == "2.0" } })

        // Discarding the version takes its texts with it, and the page goes back.
        queue.discard(id: "appStoreVersion.app1.IOS")
        model.queueDidChange()
        #expect(queue.changes.isEmpty)
        #expect(model.context?.stage == .notStarted)
        #expect(model.tab == .live)
        #expect(model.content?.versions.map(\.versionString) == ["1.9"])
    }

    /// It was asked for by name, so it stays when its last text goes.
    @Test func itStaysWithNothingWrittenForIt() async {
        let model = await makeModel()
        model.queueNewVersion(NewAppVersion(versionString: "2.0", platform: "IOS"))
        model.edit(.whatsNew, in: .englishUS, to: "A calmer timeline.")
        #expect(queue.changes.count == 2)
        model.undoChange(.whatsNew, in: .englishUS)
        #expect(queue.changes.map(\.id) == ["appStoreVersion.app1.IOS"])
    }

    @Test func anotherNumberReplacesTheQueuedOneAndKeepsItsTexts() async {
        let model = await makeModel()
        model.queueNewVersion(NewAppVersion(versionString: "2.0", platform: "IOS"))
        model.edit(.whatsNew, in: .englishUS, to: "A calmer timeline.")
        model.queueNewVersion(NewAppVersion(versionString: "1.10", platform: "IOS"))
        #expect(model.queuedNewVersions.map(\.versionString) == ["1.10"])
        #expect(queue.changes.count == 2)
        #expect(model.value(.whatsNew, in: .englishUS) == "A calmer timeline.")
    }
}

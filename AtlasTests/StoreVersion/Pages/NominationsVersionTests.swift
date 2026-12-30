//
//  NominationsVersionTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// What a nomination says of the version is the next one every page shows.
@MainActor
@Suite("Nominations and the version")
struct NominationsVersionTests {
    private let queue = ChangeQueue()
    private let versions: StoreVersionStore
    private let app = DebugFixtures.lumen

    init() {
        versions = StoreVersionStore(queue: queue)
    }

    private func model(_ phase: DebugReleasePhase) async throws -> NominationsViewModel {
        var services = DebugNominationsServices()
        services.context.storePage = try await DebugStorePageServices(releaseState: DebugReleaseState(phase)).content(for: app, versionID: nil)
        let model = NominationsViewModel(app: app, services: services, store: NominationsStore(), queue: queue, versions: versions)
        await model.load()
        return model
    }

    @Test(arguments: [DebugReleasePhase.prepare, .review, .pending, .rejected])
    func itsTheOneOnItsWay(phase: DebugReleasePhase) async throws {
        let model = try await model(phase)
        #expect(model.context.version?.versionString == "1.4")
        #expect(model.context.version?.isFirstVersion == false)
    }

    @Test func withoutANextVersionThereIsNoneToName() async throws {
        let model = try await model(.phased)
        #expect(model.context.version == nil)

        versions.startNextVersion(for: app.id)
        model.followVersions()
        #expect(model.context.version?.versionString == "1.5")
    }

    @Test func theFirstVersionIsSaidToBe() async throws {
        let model = try await model(.first)
        #expect(model.context.version?.versionString == "1.0")
        #expect(model.context.version?.isFirstVersion == true)
    }
}
#endif

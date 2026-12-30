//
//  OneVersionOnEveryPageTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 106: the Store Page, App Information, Screenshots, the release
/// card and the Overview say the same version in the same state, wherever
/// Lumen 1.4 is.
@MainActor
@Suite("One version on every page")
struct OneVersionOnEveryPageTests {
    private let queue = ChangeQueue()
    private let versions: StoreVersionStore
    private let app = DebugFixtures.lumen

    init() {
        versions = StoreVersionStore(queue: queue)
    }

    private func services(_ phase: SampleReleasePhase) -> WorkspaceServices {
        let state = SampleReleaseState(phase)
        var services = WorkspaceServices.debug
        services.storePage = SampleStorePageServices(releaseState: state)
        services.release = SampleReleaseServices(state: state)
        return services.followingOneVersion()
    }

    private func release(_ services: WorkspaceServices, _ phase: SampleReleasePhase) async -> ReleaseViewModel {
        let push = PushController(queue: queue, history: PushHistory(), transport: FakePushTransport())
        let model = ReleaseViewModel(
            app: app, services: services, store: SampleReleaseData.store(phase), queue: queue, suggestions: FieldSuggestionStore(), push: push,
            versions: versions
        )
        model.now = { SampleReleaseData.today }
        await model.load()
        return model
    }

    private func screenshots(_ content: StorePageContent) async -> ScreenshotsViewModel {
        let model = ScreenshotsViewModel(
            app: app, services: FakeScreenshotsServices(document: ScreenshotsSampleDocuments.standard, live: ScreenshotsSampleDocuments.live),
            context: ScreenshotsContext(content: content), versions: versions
        )
        await model.load()
        model.renderQueue.cancel()
        return model
    }

    @Test(arguments: [
        (SampleReleasePhase.notStarted, StoreVersionStage.notStarted, "1.3", "1.4"),
        (.prepare, .writing, "1.3", "1.4"),
        (.waiting, .waitingForApple, "1.3", "1.4"),
        (.review, .inReview, "1.3", "1.4"),
        (.accepted, .approvedWaitingForApple, "1.3", "1.4"),
        (.pending, .approvedWaitingForPerson, "1.3", "1.4"),
        (.processing, .approvedWaitingForApple, "1.3", "1.4"),
        (.rejected, .rejected, "1.3", "1.4"),
        (.phased, .notStarted, "1.4", "1.5"),
        (.live, .notStarted, "1.4", "1.5"),
    ])
    func everyPageSaysTheSame(phase: SampleReleasePhase, stage: StoreVersionStage, live: String, next: String) async throws {
        let services = services(phase)
        let storePage = StorePageViewModel(app: app, services: services.storePage, queue: queue, versions: versions)
        await storePage.load()
        let information = AppInformationViewModel(app: app, services: services.appInformation, queue: queue, versions: versions)
        await information.load()
        let release = await release(services, phase)
        let content = try await services.storePage.content(for: app, versionID: nil)
        let screenshots = await screenshots(content)

        let contexts = [storePage.context, information.versionContext, screenshots.versionContext, release.versionContext]
        for context in contexts {
            #expect(context?.stage == stage)
            #expect(context?.liveNumber == live)
            #expect(context?.nextNumber == next)
        }
        #expect(Set(contexts).count == 1)
        // App Information writes the next one, never the one people see.
        #expect(information.content?.version?.versionString == next)
        #expect(screenshots.canEditShots == !stage.isWithApple)
        #expect(screenshots.showsSentShots == stage.isWithApple)
        #expect((information.sentContext(on: .general) != nil) == stage.isWithApple)
        // The Overview's card is about the version on its way, else the one
        // on the App Store.
        let facts = try facts(release)
        #expect(facts.version == (stage == .notStarted ? live : next))
        #expect(facts.liveVersion == live)
        #expect(facts.nextVersion == next)
    }

    /// Lumen 1.4 is out and 1.5 is only in Atlas, with a text written:
    /// every page writes 1.5, the Overview's card, its Submit and
    /// `get_overview` too, and 1.4 stays what people have.
    @Test func aVersionOnlyInAtlasIsTheSameEverywhere() async throws {
        let services = services(.live)
        let release = await release(services, .live)
        let content = try await services.storePage.content(for: app, versionID: nil)
        versions.note(content, for: app.id)
        let screenshots = await screenshots(content)
        // Started, and still nothing written: the card stays on 1.4.
        versions.startNextVersion(for: app.id)
        #expect(try facts(release).version == "1.4")

        let next = try #require(versions.context(for: app.id)?.next.local)
        queue.upsert(contentsOf: [StoreVersionFixtures.text("Private diary", for: next)], waitingFor: next)
        for context in [release.versionContext, screenshots.versionContext] {
            #expect(context?.stage == .writing)
            #expect(context?.liveNumber == "1.4")
            #expect(context?.nextNumber == "1.5")
        }

        let facts = try facts(release)
        #expect(facts.version == "1.5")
        #expect(facts.liveVersion == "1.4")
        #expect(facts.phase == .prepare)
        #expect(facts.isOnlyHere)
        #expect(OverviewVersionBuilder(facts: facts).content().title == "You’re writing 1.5")
        #expect(release.submitFacts.draft == "1.5")
        #expect(release.submitFacts.version == nil, "Nothing to submit before it's pushed")

        let overview = try await overview(services)
        #expect(overview["storePage"]?["version"] == "1.5")
        #expect(overview["storePage"]?["state"] == "NOT_IN_APP_STORE_CONNECT")
        #expect(overview["storePage"]?["onTheAppStore"] == "1.4")

        // Its last text gone, it's 1.4 again.
        queue.discardDraft(for: app.id, platform: "IOS")
        #expect(try self.facts(release).version == "1.4")
    }

    private func facts(_ release: ReleaseViewModel) throws -> OverviewVersionFacts {
        try #require(OverviewVersionFacts(
            release: release, content: nil, report: nil, fixed: [], isPutOff: { _ in false }, drafts: OverviewQuestionDraftStore(),
            rejections: RejectionStore(), appChanges: ChangeAppStore(), client: "Claude Code"
        ))
    }

    private func overview(_ services: WorkspaceServices) async throws -> JSONValue {
        var workspace = MCPTestFixtures.workspace(changes: queue)
        workspace.services = services
        let tool = GetOverviewTool(reviews: ReviewsStore(), analytics: AnalyticsStore(), now: { SampleReleaseData.today })
        let context = MCPToolContext(workspace: workspace, clientName: "Claude Code")
        return try await tool.call(MCPToolArguments(["appId": .string(app.id)]), in: context).result
    }

    /// Started on the Store Page, it's started everywhere, and taken back on
    /// the release card it can change everywhere.
    @Test func whatOnePageDoesTheOthersShow() async throws {
        let services = services(.notStarted)
        let information = AppInformationViewModel(app: app, services: services.appInformation, queue: queue, versions: versions)
        await information.load()
        let content = try await services.storePage.content(for: app, versionID: nil)
        versions.note(content, for: app.id)
        let screenshots = await screenshots(content)
        #expect(information.versionContext?.isNextStarted == false)

        versions.startNextVersion(for: app.id)
        #expect(information.versionContext?.stage == .writing)
        #expect(screenshots.versionContext?.stage == .writing)
        #expect(screenshots.versionSentence == "You’re editing 1.4. People see 1.3 until it’s out.")
        #expect(queue.changes.isEmpty)
    }

    @Test func aSubmissionTakenBackOpensEveryPage() async throws {
        let services = services(.review)
        let release = await release(services, .review)
        let information = AppInformationViewModel(app: app, services: services.appInformation, queue: queue, versions: versions)
        await information.load()
        #expect(information.sentContext(on: .general) != nil)

        try await services.release.cancelSubmission("sub-1")
        await release.load()
        #expect(versions.context(for: app.id)?.stage == .writing)
        #expect(information.sentContext(on: .general) == nil)
        #expect(!versions.suggestionsWait(for: app.id))
    }
}
#endif

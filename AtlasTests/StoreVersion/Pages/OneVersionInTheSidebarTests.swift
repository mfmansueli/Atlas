//
//  OneVersionInTheSidebarTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// The sidebar's version card, the Overview's, the Store Page's tabs and
/// the Submit sheet name the same version in the same state, wherever
/// Lumen's next one is.
@MainActor
@Suite("One version: sidebar, Overview, tabs and sheet")
struct OneVersionInTheSidebarTests {
    /// Where a version is, and what each place says of it.
    struct Place: CustomTestStringConvertible, Sendable {
        var testDescription: String
        var state: @MainActor @Sendable () -> SampleReleaseState
        var version = "1.4"
        /// The sidebar's second line; nil when it counts what's left.
        var sidebar: String?
        /// The Overview's title.
        var title: String?
        /// The Next Version tab's, after its number.
        var tab: String
        var next = "1.4"
    }

    private nonisolated static let places: [Place] = [
        Place(testDescription: "Preparing", state: { SampleReleaseState(.prepare) }, tab: "nothing changed yet"),
        Place(
            testDescription: "Waiting",
            state: { SampleReleaseState(.waiting, review: SampleReviewSnapshots.snapshot(submissions: [SampleReviewSnapshots.version()])) },
            sidebar: "Waiting for Review", title: "1.4 is waiting for Apple", tab: "waiting for Apple"
        ),
        Place(
            testDescription: "In review", state: { SubmitDebugStage.state(for: "su-review") }, sidebar: "In Review", title: "Apple is reviewing 1.4",
            tab: "Apple is reviewing it"
        ),
        Place(
            testDescription: "Rejected", state: { SubmitDebugStage.state(for: "su-reject-version") }, sidebar: "Rejected by App Review",
            title: "Apple rejected 1.4", tab: "Apple rejected it"
        ),
        Place(
            testDescription: "Accepted, with something rejected", state: { SubmitDebugStage.state(for: "su-reject-ov") }, sidebar: "1 thing rejected",
            title: "Apple rejected Mood Calendar", tab: "accepted, not out yet"
        ),
        Place(
            testDescription: "Approved", state: { SampleReleaseState(.pending, review: SampleReviewSnapshots.snapshot()) },
            sidebar: "Approved · ready to release",
            title: "Apple approved 1.4", tab: "approved, not out yet"
        ),
        Place(
            testDescription: "On the App Store", state: { SubmitDebugStage.state(for: "su-none") }, sidebar: "On the App Store",
            title: "1.4 is on the App Store", tab: "nothing changed yet", next: "1.5"
        ),
    ]

    private let queue = ChangeQueue()
    private let versions: StoreVersionStore
    private let app = DebugFixtures.lumen

    init() {
        versions = StoreVersionStore(queue: queue)
    }

    private func release(_ state: SampleReleaseState) async throws -> ReleaseViewModel {
        var services = WorkspaceServices.debug
        services.storePage = SampleStorePageServices(releaseState: state)
        services.release = SampleReleaseServices(state: state)
        services = services.followingOneVersion()
        let model = ReleaseViewModel(
            app: app, services: services, store: SampleReleaseData.store(state.phase), queue: queue, suggestions: FieldSuggestionStore(),
            push: PushController(queue: queue, history: PushHistory(), transport: FakePushTransport()), versions: versions
        )
        model.now = { SampleReleaseData.today }
        await model.load()
        await model.readReview(force: true)
        let storePage = StorePageViewModel(app: app, services: services.storePage, queue: queue, versions: versions)
        await storePage.load()
        return model
    }

    private func sidebar(_ release: ReleaseViewModel) throws -> VersionStatusSummary {
        try #require(release.store.summary(for: app.id, model: release, storePage: nil, versions: versions))
    }

    private func card(_ release: ReleaseViewModel) throws -> OverviewVersionContent {
        let facts = try #require(OverviewVersionFacts(
            release: release, content: nil, report: nil, fixed: [], isPutOff: { _ in false }, drafts: OverviewQuestionDraftStore(),
            rejections: RejectionStore(), appChanges: ChangeAppStore(), client: "Claude Code"
        ))
        return OverviewVersionBuilder(facts: facts).content()
    }

    private func nextTab(_ release: ReleaseViewModel, changes: Int = 0) throws -> VersionTabItem {
        let context = try #require(release.versionContext)
        return try #require(VersionTabItem.items(for: context, changes: changes, suggestions: 0).last)
    }

    @Test(arguments: places)
    func theySayTheSame(_ place: Place) async throws {
        let release = try await release(place.state())
        let sidebar = try sidebar(release)
        #expect(sidebar.versionString == place.version)
        if let text = place.sidebar { #expect(sidebar.text == text) }

        let card = try card(release)
        #expect(card.version == place.version)
        if let title = place.title { #expect(card.title.hasPrefix(title)) } else { #expect(card.title.contains(place.version)) }

        let tab = try nextTab(release)
        #expect(tab.number == place.next)
        #expect(tab.state == place.tab)
        // The sheet offers the version only while it's being prepared.
        #expect(release.submitFacts.version?.string == (place.sidebar == nil ? place.version : nil))
    }

    /// 1.4 is out and 1.5 is written, but only in Atlas: nobody goes on
    /// saying 1.4, and nobody offers to submit 1.5.
    @Test func aVersionOnlyInAtlas() async throws {
        let release = try await release(SubmitDebugStage.state(for: "su-draft"))
        versions.startNextVersion(for: app.id)
        let next = try #require(versions.context(for: app.id)?.next.local)
        queue.upsert(contentsOf: [StoreVersionFixtures.text("Private diary", for: next)], waitingFor: next)

        let sidebar = try sidebar(release)
        #expect(sidebar.accessibilityText == "Version 1.5, Not submitted yet")
        #expect(sidebar.action == nil)
        let card = try card(release)
        #expect(card.version == "1.5", "VoiceOver reads the steps as this version's")
        #expect(card.title == "You’re writing 1.5")
        #expect(try nextTab(release, changes: 1).line == "1.5 · 1 change")
        let sheet = SubmitListBuilder(facts: release.submitFacts).content
        let rows = sheet.groups.flatMap(\.rows)
        #expect(rows.contains { $0.id == "draft" && $0.title.hasSuffix("1.5") })
        #expect(!rows.contains { $0.id.hasPrefix("version.") })
    }
}
#endif

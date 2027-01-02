//
//  ReviewRiskFollowingFixtures.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Lumen Journal 2.0 without a German What's New, in services that count
/// what they're asked, and a center whose queue settles when the test says
/// so.
@MainActor
final class ReviewRiskFollowingFixtures {
    let app = StorePageContentFixtures.app
    /// "What's New is empty · German".
    static let emptyGerman = "whatsNew:whatsNew.de-DE.empty"
    static let germanText = "Wochenrückblicke zeigen deine Stimmung, und der Kalender lädt schneller."

    let changes = ChangeQueue()
    let center = ReviewRiskCenter()
    let storePage = FakeStorePageServices()
    private let transport = FakePushTransport()
    private let probe = CannedURLProbe()
    private(set) var services = WorkspaceServices.debug

    /// The checks' clock.
    var time = Date(timeIntervalSince1970: 1_795_962_720)
    /// While true, a changed queue doesn't settle.
    var holdsQueue = false
    private(set) var settles = 0
    /// While true, a read waits after the store page was read.
    var holdsReads = false
    private(set) var startedReads = 0
    private var readsNow = 0
    private(set) var mostReadsAtOnce = 0
    /// Runs on the main actor once the checks are under way, after the
    /// facts were gathered.
    var whileChecking: (@MainActor () -> Void)?

    init() {
        services.storePage = storePage
        services.push = transport
        // Weak: a run may outlive a test that failed.
        center.now = { [weak self] in self?.time ?? .now }
        center.settle = { [weak self] in await self?.settle() }
        storePage.beforeInAppTexts = { [weak self] in await self?.read() }
    }

    private func settle() async {
        settles += 1
        while holdsQueue {
            await Self.moment()
        }
    }

    private func read() async {
        startedReads += 1
        readsNow += 1
        mostReadsAtOnce = max(mostReadsAtOnce, readsNow)
        while holdsReads {
            await Self.moment()
        }
        readsNow -= 1
    }

    /// The loader's clock: asked as a read starts, and for the facts, just
    /// before the checks run on them.
    private func tick() -> Date {
        if let body = whileChecking, startedReads > 0 {
            whileChecking = nil
            Task { body() }
        }
        return time
    }

    var loader: ReviewRiskFactsLoader {
        ReviewRiskFactsLoader(
            services: services, changes: changes, apps: { [app] in [app] }, urlProbe: probe, now: { [weak self] in self?.tick() ?? .now }
        )
    }

    /// What a read asks for: the store page, the In-App Purchase texts
    /// (once in every read), what the push transport fetches, the links.
    var requests: Int { storePage.contentRequests.count + startedReads + transport.fetched.count + probe.openedURLs.count }

    var report: ReviewRiskReport? { center.lastReport(for: app.id) }

    var saysGermanIsEmpty: Bool { report?.risks.contains { $0.id == Self.emptyGerman } == true }

    @discardableResult
    func check(refresh: Bool = true) async -> ReviewRiskReport {
        await center.check(app, loader: loader, refresh: refresh)
    }

    func follow(mayRead: Bool = true) {
        center.follow(app, loader: loader, mayRead: mayRead)
    }

    /// Waits for the app's run to end.
    func finish(_ appID: StoreApp.ID? = nil, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        try await Self.until(sourceLocation: sourceLocation) { !self.center.checking.contains(appID ?? self.app.id) }
    }

    /// German's What's New, as the Store Page queues it.
    func whatsNew(_ text: String = ReviewRiskFollowingFixtures.germanText) throws -> PendingChange {
        try change(.whatsNew, in: .german, to: text)
    }

    func change(_ field: ListingField, in locale: StoreLocale, to text: String, appID: StoreApp.ID? = nil) throws -> PendingChange {
        var listing = StorePageContentFixtures.editable.listing()
        listing.edit(field, in: locale, to: text)
        let builder = ListingChangeBuilder(appID: appID ?? app.id, ids: StorePageContentFixtures.ids, versionString: "2.0")
        return try #require(builder.changes(for: listing).first)
    }

    /// App Store Connect has German's What's New.
    func pushGerman() {
        storePage.contents["v2"]?.texts[.german]?[.whatsNew] = Self.germanText
    }

    static func until(sourceLocation: SourceLocation = #_sourceLocation, _ isDone: @MainActor () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(30)
        while !isDone() {
            try #require(ContinuousClock.now < deadline, sourceLocation: sourceLocation)
            await moment()
        }
    }

    /// A pause a cancelled task takes too.
    private static func moment() async {
        await Task { try? await Task.sleep(for: .milliseconds(1)) }.value
    }
}
#endif

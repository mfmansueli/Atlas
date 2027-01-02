//
//  SampleWorkspace.swift
//  Atlas
//

import Foundation

/// The Sample App's own window state: Lumen Journal's services and every
/// store the sections write to, apart from the real account's and saved in
/// the sample's folder. Nothing in it can reach App Store Connect: the
/// services are the made-up ones and pushes end in `ledger`.
@MainActor
final class SampleWorkspace: Identifiable {
    typealias AppIDs = SampleApps.AppID

    let id = UUID()
    let ledger: SampleLedger
    let services: WorkspaceServices
    let releaseState: SampleReleaseState
    let changes: ChangeQueue
    let versions: StoreVersionStore
    let history: PushHistory
    let push: PushController
    let pricingModes: PricingModeStore
    let suggestions: FieldSuggestionStore
    let analytics: AnalyticsStore
    let reviews: ReviewsStore
    let events: InAppEventsStore
    let productPages: ProductPagesStore
    let artwork: EventArtworkStudio
    let pageShots: PageShotsStudio
    let release: ReleaseStore
    /// The page and its models, kept while a real account shows.
    let window = MainWindowState()
    /// No Apple Ads account: the words' popularity isn't asked.
    let ads = AppleAdsStore(secrets: InMemorySecretStore(), service: NoAppleAdsService())
    /// Everything of Pro is open in the sample.
    let pro = ProGate(entitlements: Entitlements(store: SampleProStore(), override: true))

    /// Said once its window shows: Start Over's toast, with Undo.
    var greeting: WorkspaceToast?

    /// The page the sample opens on.
    let section: AppWorkspaceSection

    /// How long one change takes to "push": long enough to read the steps.
    static let pushDelay = Duration.milliseconds(350)

    init(folder: SampleFolder, day: Date = .now, section: AppWorkspaceSection = .overview, pushDelay: Duration = SampleWorkspace.pushDelay) {
        SampleStage.open(on: day)
        folder.age(from: SampleLedger(folder: folder, day: day).record.day, to: day)
        let ledger = SampleLedger(folder: folder, day: day)
        ledger.moveOn(to: day)
        self.ledger = ledger
        self.section = section
        // After the stage opens: its dates count from today.
        analytics = SampleAnalyticsData.lumenStore()
        let state = SampleReleaseState(.prepare, review: SampleReviewSnapshots.sampleApp)
        ledger.follow(state)
        releaseState = state
        let prices = PriceChangeHistoryStore(directory: folder.url("Prices"))
        services = .sample(ledger: ledger, state: state, folder: folder, sales: LivePricingSales(analytics: analytics, history: prices))
        changes = ChangeQueue(
            persistence: folder.url("PendingChanges.json").map(FileChangeQueuePersistence.init),
            drafts: folder.url("StoreVersionDrafts.json").map(FileStoreVersionDraftPersistence.init)
        )
        versions = StoreVersionStore(queue: changes)
        history = PushHistory(fileURL: folder.url("PushHistory.json"))
        if history.records.isEmpty {
            for record in SamplePushHistory.records.reversed() {
                history.add(record)
                prices.record(push: record)
            }
        } else {
            SampleFirstActivity.refresh(history, prices: prices, queued: changes.changes)
        }
        push = PushController(queue: changes, history: history, secrets: InMemorySecretStore())
        push.priceHistory = prices
        pricingModes = PricingModeStore(defaults: nil, modes: [AppIDs.lumen: .showSuggestions])
        suggestions = FieldSuggestionStore(persistence: folder.url("FieldSuggestions.json").map(FileFieldSuggestionPersistence.init))
        if !folder.has("FieldSuggestions.json") { SampleSeeds.fill(suggestions) }
        reviews = ReviewsStore(directory: folder.url("Reviews"))
        if reviews.archive(for: AppIDs.lumen).fetchedAt == nil { reviews.load(SampleReviewsData.archiveWithSummaries, for: AppIDs.lumen) }
        events = InAppEventsStore(directory: folder.url("InAppEvents"))
        if !folder.has("InAppEvents/\(AppIDs.lumen).json") {
            events.load(InAppEventsArchive(suggestions: SampleInAppEventsData.suggestions), for: AppIDs.lumen)
        }
        productPages = ProductPagesStore(directory: folder.url("ProductPages"))
        if !folder.has("ProductPages/\(AppIDs.lumen).json") { productPages.load(SampleProductPagesData.archive(), for: AppIDs.lumen) }
        artwork = EventArtworkStudio(directory: folder.url("EventArtwork"))
        pageShots = PageShotsStudio(directory: folder.url("PageShots"))
        release = ReleaseStore(directory: folder.url("Release"))
        suggestions.follow(versions)
        analytics.follow(versions)
        push.keepsHere = { change in
            try await Task.sleep(for: pushDelay)
            ledger.keepNomination(of: change)
            ledger.keep(change)
            // App Information's release option is the card's too.
            if let timing = SampleLedger.timing(in: change) { state.setRelease(timing) }
        }
    }

    var app: StoreApp { SampleApps.lumen }
}

//
//  DebugMainScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The main window with the sample account and canned services, starting on
/// one app and section. Every section's DEBUG scenes build on it, swapping
/// single services to reach a state. With `unnamedKey` the account is a
/// key the person hasn't named, so the switcher shows the name the app list
/// services give the team.
struct DebugMainScene: View {
    /// Kept from the first time the scene is made: it's made again on every
    /// render, and its pages have to go on following the same version.
    @State private var services: WorkspaceServices
    private let selectedAppID: StoreApp.ID?
    private let section: AppWorkspaceSection
    @State private var changes: ChangeQueue
    @State private var versions: StoreVersionStore
    @State private var history: PushHistory
    @State private var push: PushController
    @State private var pricingModes: PricingModeStore
    @State private var suggestions: FieldSuggestionStore
    @State private var analytics: AnalyticsStore
    @State private var reviews: ReviewsStore
    @State private var events: InAppEventsStore
    @State private var productPages: ProductPagesStore
    @State private var artwork: EventArtworkStudio
    @State private var pageShots: PageShotsStudio
    @State private var release: ReleaseStore
    /// A gate that's on Free, for the scenes that show what Free has.
    @State private var freeGate: ProGate?
    private let autoPush: Bool
    private let presentedSheet: WorkspaceSheet?
    private let notice: PushNotice?
    private let isFirstSync: Bool
    /// Reads the open app's other sections ahead, as the live window does.
    private let prefetchesSections: Bool
    /// The unnamed key's own session; nil shows the sample accounts.
    @State private var keySession: AppSession?
    @Environment(AppSession.self) private var session
    /// The launch's gate (`-AtlasPro`), when the scene has no Free one.
    @Environment(ProGate.self) private var launchGate: ProGate?

    init(
        services: WorkspaceServices = .debug,
        selectedAppID: StoreApp.ID? = DebugFixtures.AppID.lumen,
        section: AppWorkspaceSection = .overview,
        pendingChanges: [PendingChange] = DebugWorkspace.pendingChanges,
        pushRecords: [PushRecord] = DebugWorkspace.pushRecords,
        pricingModes: [StoreApp.ID: PricingMode] = DebugWorkspace.pricingModes,
        suggestions: FieldSuggestionStore = FieldSuggestionStore(),
        analytics: AnalyticsStore = AnalyticsStore(),
        reviews: ReviewsStore = SampleReviewsData.store(),
        events: InAppEventsStore = SampleInAppEventsData.store(),
        productPages: ProductPagesStore = SampleProductPagesData.store(),
        artwork: EventArtworkStudio = EventArtworkStudio(),
        pageShots: PageShotsStudio = .shared,
        release: ReleaseStore = SampleReleaseData.store(.prepare),
        isFree: Bool = false,
        presentedSheet: WorkspaceSheet? = nil,
        autoPush: Bool = false,
        notice: PushNotice? = nil,
        isFirstSync: Bool = false,
        unnamedKey: Bool = false,
        keyInUse: AppStoreConnectCredentials? = nil,
        prefetchesSections: Bool = false
    ) {
        _services = State(initialValue: services.followingOneVersion())
        self.selectedAppID = selectedAppID
        self.section = section
        self.autoPush = autoPush
        self.presentedSheet = presentedSheet
        self.notice = notice
        self.isFirstSync = isFirstSync
        self.prefetchesSections = prefetchesSections
        let changes = ChangeQueue(changes: pendingChanges)
        let history = PushHistory(records: pushRecords)
        _changes = State(initialValue: changes)
        _versions = State(initialValue: StoreVersionStore(queue: changes))
        _history = State(initialValue: history)
        // The scene's in-memory secrets, e.g. App Review's demo password, so
        // pushing in a scene never reads the Keychain.
        _push = State(initialValue: PushController(queue: changes, history: history, transport: services.push, secrets: services.appInformation.secrets))
        _pricingModes = State(initialValue: PricingModeStore(defaults: nil, modes: pricingModes))
        _suggestions = State(initialValue: suggestions)
        _analytics = State(initialValue: analytics)
        _reviews = State(initialValue: reviews)
        _events = State(initialValue: events)
        _productPages = State(initialValue: productPages)
        _artwork = State(initialValue: artwork)
        _pageShots = State(initialValue: pageShots)
        _release = State(initialValue: release)
        _freeGate = State(initialValue: isFree ? ProGate(entitlements: Entitlements(store: DebugProStore())) : nil)
        let key = AppStoreConnectCredentials(issuerID: DebugFixtures.issuerID, keyID: DebugFixtures.keyID, privateKeyPEM: DebugFixtures.privateKey.pem)
        let keys = keyInUse.map { [$0] } ?? (unnamedKey ? [key] : nil)
        _keySession = State(initialValue: keys.map { AppSession(store: DebugCredentialsStore(keys: $0)) })
    }

    var body: some View {
        MainView(
            services: services,
            accounts: keySession?.accounts ?? DebugFixtures.accounts,
            currentAccountID: keySession?.currentKeyID ?? DebugFixtures.northpier.id,
            selectedAppID: selectedAppID,
            section: section,
            presentedSheet: presentedSheet,
            isFirstSync: isFirstSync,
            onAddKey: {
                let accounts = keySession?.accounts ?? DebugFixtures.accounts
                (freeGate ?? launchGate).requireNewAccount(accountCount: accounts.count) { session.isAddingKey = true }
            },
            onTeamNameFound: { keySession?.recordTeamName($0, for: DebugFixtures.keyID) },
            prefetchesSections: prefetchesSections
        )
        .environment(changes)
        .environment(versions)
        .environment(history)
        .environment(push)
        .environment(pricingModes)
        .environment(suggestions)
        .environment(analytics)
        .environment(reviews)
        .environment(events)
        .environment(productPages)
        .environment(artwork)
        .environment(pageShots)
        .environment(release)
        .environment(keySession ?? session)
        .modifier(DebugAddKeySheet(session: keySession))
        .modifier(DebugFreeGate(gate: freeGate))
        // Here, not in init: a scene is made again on every render, and the
        // stores have to go on following the versions on screen.
        .onAppear {
            suggestions.follow(versions)
            analytics.follow(versions)
            // The app the scene opens with is Free's, as when it's picked.
            if let selectedAppID { _ = (freeGate ?? launchGate)?.mayOpen(appID: selectedAppID) }
        }
        .task {
            // Push scenes start with every pending change already sending.
            if autoPush, push.phase == .idle { push.push(changes.changes) }
            if let notice { push.report(notice) }
        }
    }
}
#endif

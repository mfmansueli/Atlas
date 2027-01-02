//
//  ScreenshotPushController.swift
//  Atlas
//

import CoreGraphics
import Foundation
import Observation

/// Review & Push for screenshots: each app's push plan (derived from its
/// screenshot document, its renders and the live sets), discards, restores
/// queued from Activity, and the running push. It lives in the
/// `PushController`, above the sheet, so a push keeps going while the
/// person works elsewhere.
///
/// Review and push live in `ScreenshotPushController+Review` and `+Push`,
/// restores in `+Restore`, thumbnails in `+Thumbnails`.
@MainActor
@Observable
final class ScreenshotPushController {
    /// Plans with something to show, by app.
    private(set) var plans: [StoreApp.ID: ScreenshotPushPlan] = [:]
    private(set) var loadingAppIDs: Set<StoreApp.ID> = []
    private(set) var loadErrors: [StoreApp.ID: String] = [:]
    /// The current or last push; nil before the first and once dismissed.
    var run: ScreenshotPushRun?
    /// Bumped whenever a push, a discard or a restore saved an app's
    /// screenshot document, so the Screenshots view reloads it.
    var revisions: [StoreApp.ID: Int] = [:]
    /// Show in Captions, for the Screenshots view to pick up.
    var captionsRequest: ScreenshotCaptionsRequest?
    /// What went wrong noting a restore or a push on this Mac, until dismissed.
    var notice: String?
    /// What a restore queued, for the app's Screenshots page to say.
    var restored: ScreenshotRestoredMessage?
    /// Kept screenshots' thumbnails by backup image ID.
    var backupThumbnails: [String: CGImage] = [:]
    /// Files given by hand, small, by file ID.
    var handThumbnails: [String: CGImage] = [:]
    /// Restore Previous Screenshots… for Activity to open when it appears
    /// (DEBUG scenes).
    var pendingRestore: ScreenshotRestorePresentation?
    /// Autopilot's header, search image and App Previews, planned from the
    /// same documents (`+Extras`).
    let extras = ExtrasPushController()

    private(set) var workspace: ScreenshotPushWorkspace?
    /// The app names Activity records carry.
    @ObservationIgnored var appName: (StoreApp.ID) -> String = { $0 }
    /// Called with the apps a push changed, so their numbers reload.
    @ObservationIgnored var onPushed: (Set<StoreApp.ID>) -> Void = { _ in }
    /// How a paused push waits; tests return at once.
    @ObservationIgnored var sleep: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    @ObservationIgnored var apps: [StoreApp.ID: StoreApp] = [:]
    @ObservationIgnored var contexts: [StoreApp.ID: ScreenshotsContext] = [:]
    @ObservationIgnored var liveSets: [StoreApp.ID: LiveScreenshots] = [:]
    @ObservationIgnored var renderQueues: [String: ScreenshotRenderQueue] = [:]
    @ObservationIgnored private var refreshCount: Int?
    /// Where "Create version 1.4" waits while images need it
    /// (`+NextVersion`).
    @ObservationIgnored weak var queue: ChangeQueue?
    /// A version the changes' push makes, once it's there.
    @ObservationIgnored var nextVersion: @MainActor (StoreApp.ID, NewAppVersion) async throws -> MadeAppStoreVersion = { _, version in
        throw QueuedVersionPlaceholder.NotCreated(versionString: version.versionString)
    }

    /// Waits for a new language's page the changes' push makes; false when
    /// it isn't in it, or wasn't made.
    @ObservationIgnored var nextPage: @MainActor (PendingChange.ID) async -> Bool = { _ in false }

    /// The versions pushes made, by app, until App Store Connect lists
    /// them: what was read before is the version on the App Store.
    @ObservationIgnored var madeVersionIDs: [StoreApp.ID: String] = [:]
    /// How long a new version's screenshots are waited for (tests:
    /// `.immediate`).
    @ObservationIgnored var versionPacing = QueuedVersionPacing.standard

    let rate: RequestRateTracker
    let history: PushHistory
    let now: () -> Date

    init(history: PushHistory, rate: RequestRateTracker, now: @escaping () -> Date = { .now }) {
        self.history = history
        self.rate = rate
        self.now = now
    }

    /// Whether these services can push screenshots at all.
    var canPush: Bool { workspace?.pushing != nil }

    /// Points the controller at an account. Another account starts over.
    func attach(_ workspace: ScreenshotPushWorkspace?) {
        if workspace?.teamName != self.workspace?.teamName {
            plans = [:]
            loadErrors = [:]
            apps = [:]
            contexts = [:]
            liveSets = [:]
            madeVersionIDs = [:]
            renderQueues = [:]
            backupThumbnails = [:]
            extras.removeAll()
        }
        self.workspace = workspace
        #if DEBUG
        if pendingRestore == nil, let debug = workspace?.pushing as? DebugScreenshotPushServices {
            pendingRestore = debug.consumeRestoreOnOpen()
        }
        #endif
    }

    // MARK: - Plans

    /// The plans for `appIDs` that have something to show, in that order.
    func plans(for appIDs: [StoreApp.ID]) -> [ScreenshotPushPlan] {
        appIDs.compactMap { plans[$0] }
    }

    /// The plans in the order the apps were loaded.
    var orderedPlans: [ScreenshotPushPlan] {
        plans.values.sorted { $0.appName.localizedStandardCompare($1.appName) == .orderedAscending }
    }

    var isLoading: Bool { !loadingAppIDs.isEmpty }

    /// The images every planned app would push, for the toolbar's Review &
    /// Push badge. Apps are planned once Review & Push has opened.
    var imageCount: Int { plans.values.reduce(0) { $0 + $1.countedItems.count } }

    /// Plans the selected app, or every app. `refreshCount` is Refresh's
    /// (⌘R) count: when it changed, live sets are read again.
    func loadPlans(selectedAppID: StoreApp.ID?, allApps: Bool, refreshCount: Int = 0) async {
        guard let workspace, workspace.pushing != nil else {
            plans = [:]
            return
        }
        if self.refreshCount != refreshCount {
            self.refreshCount = refreshCount
            contexts = [:]
            liveSets = [:]
            madeVersionIDs = [:]
        }
        let library = await (try? workspace.apps()) ?? []
        for app in library {
            apps[app.id] = app
        }
        let targets = allApps ? library : library.filter { $0.id == selectedAppID }
        for app in targets {
            await loadPlan(for: app)
        }
        #if DEBUG
        // Push scenes start sending once the plans are in.
        if let debug = workspace.pushing as? DebugScreenshotPushServices, debug.consumeAutoPush() { push(orderedPlans) }
        if let debug = workspace.pushing as? DebugScreenshotPushServices, debug.consumeAutoPushExtras() { pushExtras(extras.orderedPlans) }
        if let debug = workspace.pushing as? DebugScreenshotPushServices, let placement = debug.consumeOpenTest(),
           let plan = extras.orderedPlans.first
        {
            // `shots-ppo-proposed-sheet` opens on the assistant's proposal.
            let proposal = debug.extrasScript.opensProposal ? plan.testProposals.first : nil
            let model = proposal.flatMap { proposedTestModel(for: plan, proposal: $0) } ?? testModel(for: plan, placement: placement)
            model?.asksOnAppear = debug.extrasScript.asksVariant
            extras.test = model
            if debug.extrasScript.createsTest { model?.createTest() }
        }
        #endif
    }

    /// Re-plans one app from its saved document and state, reading the
    /// version and live sets only when they aren't known yet.
    func loadPlan(for app: StoreApp) async {
        guard let workspace, let pushing = workspace.pushing else { return }
        apps[app.id] = app
        loadingAppIDs.insert(app.id)
        defer { loadingAppIDs.remove(app.id) }
        do {
            let screenshots = workspace.screenshots
            guard let guess = contexts[app.id]?.primaryLocale ?? StoreLocaleCatalog.locale(code: "en-US") else { return }
            let document = try await screenshots.document(for: app, primaryLocale: guess)
            var state = pushing.state.state(appID: app.id)
            if state.pruneRestores(keeping: { document.scope.isPinned($0) }) { try? pushing.state.save(state, appID: app.id) }
            // A run that makes only extras leaves the set as it is, so an
            // app without one can still have extras waiting.
            let hasSet = document.template != nil || !state.restores.isEmpty || document.hasHandSets
            guard hasSet || document.extras != nil else {
                setPlan(nil, for: app.id)
                extras.setPlan(nil, for: app.id)
                return
            }
            let context = try await context(for: app, pushing: pushing)
            planExtras(for: app, document: document, context: context)
            // The version a push made isn't listed yet: there's nothing to
            // compare the images with until it is.
            guard hasSet, isCurrent(context, for: app.id) else {
                setPlan(nil, for: app.id)
                loadErrors[app.id] = nil
                return
            }
            let live = try await live(for: app, context: context, screenshots: screenshots)
            // Ratings are checked before every push, so a laurel that's no
            // longer true is caught.
            let countries = document.ratingCountries(in: StoreLocaleCatalog.all)
            let ratings = countries.isEmpty ? StoreRatings.unchecked : await screenshots.storeRatings(for: app, countries: countries)
            let input = ScreenshotPlanInput(
                appID: app.id, appName: app.name, document: document.followingCopies(in: live), live: live, context: context, fonts: screenshots.fonts,
                ratings: ratings, nextVersion: nextVersion(for: app.id, in: context), nextPages: nextPages(for: app.id, in: context), state: state
            )
            let plan = await Task.detached(priority: .userInitiated) { ScreenshotPushPlanner().plan(input) }.value
            prepareThumbnails(for: plan, app: app)
            setPlan(plan, for: app.id)
            loadErrors[app.id] = nil
        } catch {
            loadErrors[app.id] = AppleErrorCopy(String(localized: "Screenshots didn’t load.", comment: "kind:error"), error: error).text
        }
    }

    func context(for app: StoreApp, pushing: any ScreenshotPushServices) async throws -> ScreenshotsContext {
        if let context = contexts[app.id], isCurrent(context, for: app.id) { return context }
        let context = try await pushing.context(for: app)
        contexts[app.id] = context
        liveSets[app.id] = nil
        return context
    }

    func live(for app: StoreApp, context: ScreenshotsContext, screenshots: any ScreenshotsServices) async throws -> LiveScreenshots {
        if let live = liveSets[app.id] { return live }
        let live = try await screenshots.liveScreenshots(for: app, context: context)
        liveSets[app.id] = live
        return live
    }

    /// Replaces an app's plan after a local change (a discard, Undo).
    func setPlan(_ plan: ScreenshotPushPlan?, for appID: StoreApp.ID) {
        plans[appID] = plan.flatMap { $0.isEmpty ? nil : $0 }
        keepNextVersionInStep(for: appID)
    }

    /// Forgets what's live for `appID`, so the next plan reads it again.
    func invalidateLive(for appID: StoreApp.ID) {
        liveSets[appID] = nil
    }

    /// "English (U.S.)": what an app's locales without a set of their own
    /// show.
    func primaryLocaleName(for appID: StoreApp.ID) -> String {
        contexts[appID]?.primaryLocale.name ?? plans[appID]?.primaryLocaleName
            ?? apps[appID]?.primaryLocale.flatMap { StoreLocaleCatalog.locale(code: $0)?.name }
            ?? String(localized: "the primary locale")
    }

    /// Reads the account's apps once, for what Activity shows before
    /// Review & Push has opened.
    func loadAppsIfNeeded() async {
        guard apps.isEmpty, let workspace, let library = try? await workspace.apps() else { return }
        for app in library {
            apps[app.id] = app
        }
    }

    func bumpRevision(for appID: StoreApp.ID) {
        revisions[appID, default: 0] += 1
    }
}

//
//  ReviewRiskFactsLoader.swift
//  Atlas
//

import Foundation

/// Gathers `ReviewRiskFacts` for one app in two steps: `read` asks App
/// Store Connect (through the workspace's services), the links, the project
/// folder and the person's other apps; `facts(for:from:)` lays what waits
/// in Review & Push on top, and asks nobody. Each part is read by its own
/// extension (`ReviewRiskFactsLoader+Texts.swift` and the rest), so a part
/// that fails leaves the others standing.
@MainActor
struct ReviewRiskFactsLoader {
    var services: WorkspaceServices
    var changes: ChangeQueue
    /// Every page's versions, told what the store page's read says.
    var versions: StoreVersionStore?
    /// Every app in the account, for 4.3 and the app's own name.
    var apps: @MainActor () async throws -> [StoreApp]
    /// Reads the app's project folder; nil without a launcher (tests).
    var launcher: ClaudeCodeLauncher?
    /// Checks whether URLs open; tests pass a canned one.
    var urlProbe: any ReviewRiskURLProbing = LiveReviewRiskURLProbe()
    var now: @MainActor () -> Date = { .now }

    /// Everything the checks need that isn't on this Mac. Nil when it was
    /// cancelled, and with `needsStorePage` when the store page couldn't be
    /// read: nothing else is asked then.
    func read(_ app: StoreApp, needsStorePage: Bool = false) async -> ReviewRiskRead? {
        let readAt = now()
        let shared = await ReviewRiskSharedContent.load(app, services: services, needsStorePage: needsStorePage)
        guard !Task.isCancelled, !needsStorePage || shared.storePage != nil else { return nil }
        if let storePage = shared.storePage { versions?.note(storePage, for: app.id) }
        var read = ReviewRiskRead(shared: shared, readAt: readAt)
        read.otherTexts = await otherTexts(for: app, shared: shared)
        read.siblings = await siblingApps(for: app)
        read.products = await productFacts(for: app, shared: shared)
        read.links = await linkFacts(shared: shared)
        guard !Task.isCancelled else { return nil }
        read.project = await projectFacts(for: app)
        read.screenshots = await screenshotFacts(for: app, shared: shared)
        return Task.isCancelled ? nil : read
    }

    /// What the checks look at now: `read`, with what waits in Review &
    /// Push and the App Compliance answers kept on this Mac on top.
    func facts(for app: StoreApp, from read: ReviewRiskRead) -> ReviewRiskFacts {
        var facts = ReviewRiskFacts(appID: app.id, appName: app.name, bundleID: app.bundleID, now: now())
        if let content = read.shared.storePage {
            let listing = Self.queuedListing(content: content, changes: changes.changes(for: app.id), appID: app.id)
            facts.version = Self.versionFacts(content: content, listing: listing)
            facts.texts = textFacts(for: app, content: content, listing: listing, read: read)
            facts.links = read.links.map { Self.laying(listing, over: $0) }
        }
        facts.siblings = read.siblings
        facts.products = read.products.map { preparing($0, for: app) }
        facts.project = read.project
        facts.content = contentFacts(for: app, shared: read.shared)
        facts.screenshots = read.screenshots
        facts.readGaps = Self.gaps(from: read.shared)
        return facts
    }

    /// The mark of what `facts(for:from:)` lays on top now.
    func queueStamp(for appID: StoreApp.ID) -> String {
        ReviewRiskQueueStamp.make(for: appID, changes: changes, notes: services.appInformation.notes)
    }

    /// The checks a part that couldn't be read stops, with Apple's reason.
    nonisolated static func gaps(from shared: ReviewRiskSharedContent) -> [ReviewRiskGap] {
        let stops: [String: [ReviewRiskCheckID]] = [
            "storePage": [
                .storeTexts, .whatsNew, .subscriptionTerms, .trademarksAndNames, .payElsewhere, .similarApps, .links, .inAppProducts,
                .screenshotText,
            ],
            "appInformation": [.ageRating, .userContent, .accountDeletion],
            "catalog": [.subscriptionTerms, .inAppProducts],
            "inAppTexts": [.inAppProducts],
            "compliance": [.chinaSecurityAssessment, .chinaAIContent],
            "privacyURLs": [.links, .subscriptionTerms],
        ]
        return shared.errors.sorted { $0.key < $1.key }.flatMap { part, reason in
            (stops[part] ?? []).map { ReviewRiskGap(check: $0, reason: reason) }
        }
    }
}

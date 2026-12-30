//
//  SectionBadgeCounts.swift
//  Atlas
//

import Foundation

/// How many suggestions wait in each workspace section, for the counts in
/// the sidebar and the section menu. Sections without suggestions have no
/// count.
struct SectionBadgeCounts: Equatable {
    /// More than this reads "99+".
    static let maximumShown = 99

    private let counts: [AppWorkspaceSection: Int]
    /// Sections where Autopilot waits for the person (the guided run's
    /// Pick, Choose or Review; replies Reply Automatically left): a purple
    /// mark beside the count, as the toolbar's purple button says.
    let needsYou: Set<AppWorkspaceSection>
    /// New Analytics findings to read: a gray count, since purple stays
    /// for suggestions to accept.
    private let newFindings: Int
    /// Answers and fixes that stop App Review, per section where they're
    /// made: an amber count that wins over the purple one (board 97).
    let blockers: [AppWorkspaceSection: Int]
    /// Price tests whose old prices aren't on their way back, in Pricing:
    /// amber too, since they need the person and no AI brought them.
    let oldPricesMissing: Int
    /// Answers with Apple's date, when no version waits on them: the same
    /// amber count, with its own words.
    let due: AgeRatingDeadline?

    init(
        _ counts: [AppWorkspaceSection: Int] = [:], newFindings: Int = 0, needsYou: Set<AppWorkspaceSection> = [],
        blockers: [AppWorkspaceSection: Int] = [:], oldPricesMissing: Int = 0, due: AgeRatingDeadline? = nil
    ) {
        self.counts = counts
        self.newFindings = newFindings
        self.needsYou = needsYou
        self.blockers = blockers
        self.oldPricesMissing = oldPricesMissing
        self.due = due
    }

    /// The open field suggestions, captions an assistant suggested, from
    /// Pricing products with an open price suggestion, and what `extras`
    /// adds: Reviews' suggested replies, In-App Events' suggested
    /// languages, the Overview's release proposals, assistants'
    /// nominations and Analytics' new findings. `checking` are the areas
    /// still reading for the first time: no count until their own checks
    /// ran, so none shows and then changes.
    @MainActor
    init(
        appID: StoreApp.ID, suggestions: FieldSuggestionStore, screenshots: ScreenshotsDocumentCenter? = nil, captionsWait: Bool = false,
        pricing: Int = 0, checking: Set<SuggestionArea> = [], extras: Extras = Extras()
    ) {
        var counts: [AppWorkspaceSection: Int] = [:]
        for area in SuggestionArea.allCases where !checking.contains(area) {
            counts[area.section, default: 0] += suggestions.toReview(for: appID, area: area).count
        }
        // Captions go into the next version: they wait with it.
        if !captionsWait { counts[.screenshots, default: 0] += screenshots?.openCaptionCount(appID: appID) ?? 0 }
        counts[.subscriptionPricing, default: 0] += pricing
        counts[.reviews, default: 0] += extras.reviewReplies
        counts[.inAppEvents, default: 0] += extras.eventLanguages
        counts[.appInformation, default: 0] += extras.complianceAnswers
        counts[.productPages, default: 0] += extras.productPages
        counts[.overview, default: 0] += extras.releaseProposals
        counts[.nominations, default: 0] += extras.nominations
        self.counts = counts
        newFindings = extras.newFindings
        needsYou = extras.needsYou
        blockers = extras.blockers
        oldPricesMissing = extras.oldPricesMissing
        due = extras.due
    }

    /// The counts that don't come from field suggestions.
    struct Extras: Equatable {
        /// New Analytics findings to read; none before Apple's first
        /// reports (`AnalyticsStore.findingsBadgeCount(for:)`).
        var newFindings = 0
        /// Replies an assistant suggested, waiting for Send Reply.
        var reviewReplies = 0
        /// Languages of In-App Events with a suggestion or a revision the
        /// section shows (`InAppEventsStore.count(for:changes:)`).
        var eventLanguages = 0
        /// App Compliance answers an assistant suggested, still open.
        var complianceAnswers = 0
        /// Suggested pages and promotional texts.
        var productPages = 0
        /// Release actions an assistant proposed, waiting on the
        /// Overview's version card.
        var releaseProposals = 0
        /// Nominations and requests to submit or archive an assistant
        /// suggested (`NominationsStore.count(for:)`).
        var nominations = 0
        /// Sections where Autopilot waits for the person.
        var needsYou: Set<AppWorkspaceSection> = []
        /// What stops App Review, per section (`SubmissionBlocker.sectionCounts`).
        var blockers: [AppWorkspaceSection: Int] = [:]
        /// Price tests whose old prices aren't on their way back.
        var oldPricesMissing = 0
        /// The age rating answers Apple wants by a day, when no version
        /// being prepared already counts them.
        var due: AgeRatingDeadline?
    }

    /// Where Autopilot waits for the person: Screenshots while the guided
    /// run is at Pick, Choose or Review; Reviews while Reply Automatically
    /// left replies for them.
    @MainActor
    static func needsYou(appID: StoreApp.ID, repliesArePro: Bool) -> Set<AppWorkspaceSection> {
        needsYou(run: AutopilotCenter.shared.run(for: appID), autoReplyNeeds: repliesArePro ? AutoReplyCenter.shared.needsYouCount(for: appID) : 0)
    }

    static func needsYou(run: AutopilotRun?, autoReplyNeeds: Int) -> Set<AppWorkspaceSection> {
        var sections: Set<AppWorkspaceSection> = []
        if let run, WorkspaceAutopilotState.screenshotNeeds(run) != nil { sections.insert(.screenshots) }
        if autoReplyNeeds > 0 { sections.insert(.reviews) }
        return sections
    }

    /// The App Compliance answers waiting for the person: the section's
    /// exact count once it read what App Store Connect has, else the
    /// suggestions kept on this Mac.
    @MainActor
    static func complianceCount(appID: StoreApp.ID, model: AppInformationViewModel?, notes: any AppInformationNotesStore) -> Int {
        if let model, model.complianceReport != nil { return model.complianceSuggestions.count }
        return notes.notes(for: appID).complianceSuggestions.count
    }

    /// Price tests whose old prices left Review & Push without a push, from
    /// what this Mac keeps: no section has to be read for it.
    @MainActor
    static func oldPricesMissing(appID: StoreApp.ID, changes: ChangeQueue, tests: PriceTestStore? = nil) -> Int {
        PriceTestReturnOffer(queue: changes, store: tests ?? .shared).missing(appID: appID).count
    }

    /// Products with an open price suggestion, ways to pay, review
    /// screenshots, promoted purchases and retention wordings to accept: Pricing's count of prices once it has
    /// read every product this launch; before that, 1 when the product the
    /// summary describes has prices likely holding people back and nothing
    /// for it is queued or dismissed. Apps set to Keep my prices have no
    /// price suggestions. The sidebar, the toolbar's section menu and the
    /// Overview's Pricing row all read this one number.
    @MainActor
    static func pricingCount(
        appID: StoreApp.ID, summaries: AppSummaryStore, modes: PricingModeStore, changes: ChangeQueue, retention: RetentionDraftStore,
        waysToPay: WaysToPaySuggestionStore? = nil
    ) -> Int {
        reviewShotCount(appID: appID, changes: changes)
            + promotedCount(appID: appID, changes: changes)
            + retention.suggestionCount(for: appID)
            + (waysToPay ?? .shared).openCount(for: appID, changes: changes)
            + pricePricingCount(appID: appID, summaries: summaries, modes: modes, changes: changes)
    }

    /// Review screenshots an assistant made, waiting for Accept.
    @MainActor
    static func reviewShotCount(appID: StoreApp.ID, changes: ChangeQueue) -> Int {
        changes.changes(for: appID, section: .subscriptionPricing).count {
            $0.awaitingAcceptance != nil && $0.id.hasPrefix(PurchaseReviewScreenshotChangeBuilder.idPrefix)
        }
    }

    /// Promoted purchases an assistant suggested, waiting for Accept.
    @MainActor
    static func promotedCount(appID: StoreApp.ID, changes: ChangeQueue) -> Int {
        PromotedQueuedChanges(changes.changes(for: appID, section: .subscriptionPricing)).proposals.count
    }

    /// The price suggestions alone.
    @MainActor
    private static func pricePricingCount(appID: StoreApp.ID, summaries: AppSummaryStore, modes: PricingModeStore, changes: ChangeQueue) -> Int {
        guard modes.mode(for: appID).showsSuggestions else { return 0 }
        if let exact = summaries.pricingSuggestionCounts[appID] { return exact }
        guard let summary = summaries.pricing[appID]?.value, summary.sellsAnything, (summary.heldBackTerritoryCount ?? 0) > 0,
              modes.dismissedPriceSuggestions[appID]?.isEmpty ?? true,
              changes.changes(for: appID, section: .subscriptionPricing).isEmpty
        else { return 0 }
        return 1
    }

    /// Every section's suggestions together, for the app in the app menu.
    var total: Int {
        counts.values.reduce(0, +)
    }

    func count(for section: AppWorkspaceSection) -> Int {
        section == .analytics ? newFindings : counts[section] ?? 0
    }

    /// Whether the section's count is the gray one.
    func isNeutral(_ section: AppWorkspaceSection) -> Bool {
        section == .analytics
    }

    /// "12", "99+", or nil when the section has none.
    func text(for section: AppWorkspaceSection) -> String? {
        let count = count(for: section)
        guard count > 0 else { return nil }
        return count > Self.maximumShown ? "\(Self.maximumShown)+" : "\(count)"
    }

    /// What stops App Review in `section`, or has Apple's date: its amber
    /// count.
    func blockerCount(for section: AppWorkspaceSection) -> Int {
        blockers[section] ?? dueCount(for: section)
    }

    private func dueCount(for section: AppWorkspaceSection) -> Int {
        section == .appInformation ? due?.count ?? 0 : 0
    }

    /// What needs the person in `section`, in amber: it wins over the
    /// purple count.
    func amberCount(for section: AppWorkspaceSection) -> Int {
        blockerCount(for: section) + (section == .subscriptionPricing ? oldPricesMissing : 0)
    }

    /// "Store Page, 12 suggestions to review", "Analytics, 2 new
    /// findings", "App Information, 4 answers block App Review", or just
    /// the section's name.
    func accessibilityText(for section: AppWorkspaceSection) -> String {
        let text = if let blocking = blockers[section], blocking > 0 {
            Self.blockerText(blocking, section: section)
        } else if section == .subscriptionPricing, oldPricesMissing > 0 {
            Self.oldPricesText(oldPricesMissing, countText: countText(for: section))
        } else if let due, section == .appInformation {
            "\(section.title), \(due.badgeText)"
        } else {
            countText(for: section)
        }
        return needsYou.contains(section) ? String(localized: "\(text), Autopilot needs you") : text
    }

    /// "App Information, 4 answers block App Review".
    static func blockerText(_ count: Int, section: AppWorkspaceSection) -> String {
        count == 1
            ? String(localized: "\(section.title), 1 answer blocks App Review", comment: "kind:accessibility-label · sidebar row with a blocker badge")
            : String(localized: "\(section.title), \(count) answers block App Review", comment: "kind:accessibility-label · sidebar row with a blocker badge")
    }

    /// "Pricing, 2 suggestions to review, 1 price test needs its old prices".
    static func oldPricesText(_ count: Int, countText: String) -> String {
        count == 1
            ? String(localized: "\(countText), 1 price test needs its old prices", comment: "kind:accessibility-label · sidebar row, after the section’s name")
            : String(localized: "\(countText), \(count) price tests need their old prices", comment: "kind:accessibility-label · sidebar row, after the section’s name")
    }

    private func countText(for section: AppWorkspaceSection) -> String {
        let count = count(for: section)
        guard count > 0 else { return section.title }
        if isNeutral(section) {
            return count == 1 ? String(localized: "\(section.title), 1 new finding") : String(localized: "\(section.title), \(count) new findings")
        }
        return count == 1
            ? String(localized: "\(section.title), 1 suggestion to review")
            : String(localized: "\(section.title), \(count) suggestions to review")
    }

    /// Every section's exact count, for VoiceOver: "Store Page, 12
    /// suggestions to review. App Information, 1 suggestion to review."
    var accessibilitySummary: String {
        let parts = AppWorkspaceSection.allCases.filter { count(for: $0) > 0 || needsYou.contains($0) || amberCount(for: $0) > 0 }
            .map(accessibilityText)
        return parts.isEmpty ? String(localized: "No suggestions to review") : parts.joined(separator: ". ")
    }
}

//
//  ReleaseViewModel+Review.swift
//  Atlas
//

import Foundation

// What App Review has and what's ready for it, for the Submit sheet and
// the Overview: read when either shows, and again after a push or a
// Submit. The list itself is worked out by `ReviewItemBuilder` and
// `SubmitFacts`.
extension ReleaseViewModel {
    /// Reads it again when it's older than this.
    static let reviewAge: TimeInterval = 300
    /// After Refresh or a push, unless what did it just read it.
    private static let refreshAge: TimeInterval = 5
    /// For the Submit sheet: what the Overview read a moment ago counts.
    static let sheetAge: TimeInterval = 15

    /// For the Overview: kept for a while, and read again after every
    /// Refresh, push and Submit.
    func readReview(refreshCount: Int) async {
        let isRefresh = reviewRefreshCount != refreshCount
        reviewRefreshCount = refreshCount
        await readReview(olderThan: isRefresh ? Self.refreshAge : Self.reviewAge)
    }

    /// For the Submit sheet: a read under way is waited for, and one that
    /// just ended isn't made again.
    func readReviewForSheet() async {
        while isReadingReview { await Self.pause() }
        await readReview(olderThan: Self.sheetAge)
    }

    /// Reads the submissions and what could go next, unless that was just
    /// read. A read that fails keeps what was known.
    func readReview(force: Bool = false, olderThan age: TimeInterval = reviewAge) async {
        // A forced read is after a write: one that started before it doesn't
        // have what it changed.
        while force, isReadingReview { await Self.pause() }
        guard !isReadingReview, let status else { return }
        if !force, let reviewReadAt, now().timeIntervalSince(reviewReadAt) < age { return }
        isReadingReview = true
        reviewStepsRead = []
        reviewReadNumber += 1
        let number = reviewReadNumber
        defer { isReadingReview = false }
        do {
            let read = try await services.release.review(for: app, platform: status.version.platform) { [weak self] step in
                Task { @MainActor in self?.note(step, ofReview: number) }
            }
            review = read
            reviewFailed = false
            reviewReadAt = now()
            // Once an item changed, what was said of it is old.
            let items = reviewItems
            refusals = refusals.filter { id, refusal in items.contains { $0.id == id && $0.revision == refusal.revision } }
        } catch {
            reviewFailed = true
        }
    }

    private func note(_ step: ReviewReadingStep, ofReview number: Int) {
        if number == reviewReadNumber { reviewStepsRead.insert(step) }
    }

    // MARK: - What's ready

    /// Everything ready or almost, besides the version.
    var reviewItems: [ReviewItem] {
        guard let review else { return [] }
        let offered = offeredEvents.filter(Self.isWorthOffering)
        var problems: [InAppEvent.ID: ReviewItem.Problem] = [:]
        var cautions: [InAppEvent.ID: String] = [:]
        for event in offered {
            let preflight = preflight(of: event)
            problems[event.id] = Self.problem(of: event, preflight: preflight)
            cautions[event.id] = preflight.reviewTime.first?.text ?? preflight.warnings.first
        }
        return ReviewItemBuilder(
            snapshot: review, events: offered, eventProblems: problems, eventCautions: cautions,
            queuedPictures: Set(PromotedQueuedChanges(queue.changes(for: app.id)).pictures.keys)
        ).items()
    }

    /// An event with neither its texts nor its pictures is barely started:
    /// it isn't something the review misses.
    private static func isWorthOffering(_ event: InAppEvent) -> Bool {
        event.primaryLocalization?.isComplete == true || event.media(.card) != nil || event.media(.details) != nil
    }

    private static func problem(of event: InAppEvent, preflight: EventSubmitPreflight) -> ReviewItem.Problem? {
        guard let first = preflight.missing.first else { return nil }
        let intent: WorkspaceIntent = first.need?.dateField.map { .showInAppEventDates(eventID: event.id, field: $0) } ?? .showInAppEvents(eventID: event.id)
        let others = preflight.missing.count - 1
        let text = switch others {
        case 0: first.text
        case 1: String(localized: "\(first.text) 1 more thing is missing.", comment: "kind:description · Submit sheet, why an event can’t go")
        default: String(localized: "\(first.text) \(others) more things are missing.", comment: "kind:description · Submit sheet, why an event can’t go")
        }
        return ReviewItem.Problem(text: text, destination: .section(.inAppEvents, intent))
    }

    // MARK: - The sheet's facts

    /// Everything the sheet and the Overview say about submitting.
    var submitFacts: SubmitFacts {
        var facts = SubmitFacts(appName: app.name)
        facts.version = submitVersion
        facts.draft = writtenDraft?.version.versionString
        facts.items = reviewItems
        facts.leftOut = leftOut
        facts.refusals = refusals.mapValues(\.text)
        facts.submissions = knownSubmissions
        facts.names = reviewNames(facts.items)
        facts.liveVersion = review?.liveVersion
        if phase == .rejected, status?.submission?.hasUnresolvedIssues == true { facts.resubmitBuild = selectedBuild?.number }
        if sampleState != nil { facts.sampleMessage = SampleRejection.message }
        facts.sentFirst = sentFirst(before: facts)
        facts.hasUnread = reviewFailed || review?.unread.isEmpty == false
        facts.justSentID = justSentID
        facts.now = now()
        return facts
    }

    /// The submissions as last read; the version's own before the rest was.
    private var knownSubmissions: [VersionSubmission] {
        if let review { return review.submissions }
        return status?.submission.map { [$0] } ?? []
    }

    /// The next version while only Atlas has it, once the one before it is
    /// out for everyone.
    var writtenDraft: StoreVersionDraft? {
        guard let status, status.phase == .live else { return nil }
        return versions?.writtenDraft(for: app.id, platform: status.version.platform)
    }

    /// The version while it can be submitted.
    private var submitVersion: SubmitFacts.Version? {
        guard let status, phase == .prepare || (phase == .rejected && status.submission?.hasUnresolvedIssues != true) else { return nil }
        return SubmitFacts.Version(
            id: status.version.id, string: versionString, build: selectedBuild?.number, line: versionLine, problem: versionProblem,
            release: options.releaseText(version: versionString, isFirstVersion: status.isFirstVersion)
        )
    }

    /// "What’s New in 12 languages, age rating and review notes".
    private var versionLine: String {
        let count = whatsNewRows.count
        guard count > 0 else {
            return String(localized: "Its page, age rating and review notes", comment: "kind:description · Submit sheet, what goes with a first version")
        }
        return String(
            localized: "What’s New in \(ReviewText.languages(count)), age rating and review notes",
            comment: "kind:description · Submit sheet, what goes with the version"
        )
    }

    /// The first thing that stops the version.
    var versionProblem: ReviewItem.Problem? {
        if let blocker = openBlockers.first {
            // No build is ready, and the newest one says why.
            guard blocker == .build(isOneReady: false), let upload = status?.tries.latestUnfinished else { return blocker.problem }
            return ReviewItem.Problem(text: upload.problemText, destination: blocker.destination)
        }
        guard options.timing == .scheduled, options.releaseDate <= now() else { return nil }
        return ReviewItem.Problem(
            text: String(localized: "Its release date has passed.", comment: "kind:description · why a version can’t be submitted"), destination: .submitSheet
        )
    }

    private func sentFirst(before facts: SubmitFacts) -> SubmitSentFirst? {
        let changes = queue.counted(queue.changes(for: app.id)).filter(facts.sendsFirst)
        guard !changes.isEmpty else { return nil }
        let sections = Set(changes.map(\.section))
        return SubmitSentFirst(count: changes.count, sections: AppWorkspaceSection.allCases.filter(sections.contains).map(\.title))
    }

    /// What each thing with Apple is called: the pages', purchases' and
    /// events' own names, which a submission's items don't carry.
    private func reviewNames(_ items: [ReviewItem]) -> [ReviewItemPart: String] {
        var names: [ReviewItemPart: String] = [:]
        for event in events { names[ReviewItemPart(kind: .event, resourceID: event.id)] = Self.displayName(of: event) }
        for item in items {
            guard let last = item.parts.last else { continue }
            names[last] = item.name
        }
        for (part, name) in review?.names ?? [:] { names[part] = name }
        if let version = status?.version { names[ReviewItemPart(kind: .version, resourceID: version.id)] = versionName }
        return names
    }
}

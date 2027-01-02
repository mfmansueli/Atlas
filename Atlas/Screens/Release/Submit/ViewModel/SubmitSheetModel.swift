//
//  SubmitSheetModel.swift
//  Atlas
//

import Foundation
import Observation

/// Which page the Submit sheet shows, over one list that's never lost: the
/// questions that come first, the list, the build, how it's released,
/// what's inside a review and Take It Out's question.
@MainActor
@Observable
final class SubmitSheetModel {
    enum Page: Hashable, Sendable {
        case list
        case question(Int)
        case build
        case release
        case inside(VersionSubmission.ID)
        case takeOut(VersionSubmission.ID, ReviewSubmissionItem.ID)
    }

    let release: ReleaseViewModel
    let intent: SubmitIntent
    private(set) var page = Page.list
    /// Counted together: "1 of 2".
    private(set) var questions: [SubmitQuestion] = []
    /// The first read: the list isn't known yet.
    private(set) var isReading = false
    /// What the first read is done with, besides the review's parts.
    private var finishedSteps: Set<SubmitReadingStep> = []
    /// Set once the sheet is done.
    private(set) var exit: SubmitExit?
    /// Read the Message: App Store Connect opens over the sheet.
    var opensMessage = false

    // MARK: Chosen on a page, and kept only with its button

    var buildID: ReleaseBuild.ID?
    var releaseOptions = SubmissionOptions()
    var encryption: EncryptionAnswer?
    var ageRating: [OverviewQuestion.ID: OverviewQuestion.Choice.ID] = [:]
    var writtenTexts: [StoreLocale: String] = [:]
    private(set) var isSaving = false

    /// Finish 1.4 started the questions: leaving them goes back to the list.
    private var cameFromList = false
    /// Where the build and the release go back to.
    private var origin = Page.list

    /// What Apple may reject the version for, as the Overview counts it.
    @ObservationIgnored private let riskCount: @MainActor (ReleaseViewModel) -> Int

    init(release: ReleaseViewModel, intent: SubmitIntent, riskCount: @escaping @MainActor (ReleaseViewModel) -> Int = { $0.openRiskCount() }) {
        self.release = release
        self.intent = intent
        self.riskCount = riskCount
        // Without the version's questions either, the list would come first.
        isReading = release.review == nil || (intent == .version && release.isReadingFirst)
        if !isReading { show(intent) }
    }

    // MARK: - Reading

    /// Shows what's known at once and reads it again; without a list yet,
    /// reads what the list needs first, all of it side by side.
    func start() async {
        release.startSheet()
        let knowsReview = release.review != nil
        if knowsReview { finishedSteps.formUnion(SubmitReadingStep.ofReview) }
        await release.loadIfUnread()
        finishedSteps.insert(.version)
        // The version was read just now, or is on screen: its builds are
        // read again without holding the list.
        async let builds: Void = release.refreshStatus()
        async let questions: Void = finish(.questions) { await $0.readAppInformationIfNeeded() }
        async let events: Void = finish(.events) { await $0.refreshEvents() }
        async let review: Void = release.readReviewForSheet()
        if isReading {
            _ = await (questions, events)
            if !knowsReview {
                await review
                release.checkProposedItems()
            }
            isReading = false
            show(intent)
        }
        _ = await (builds, questions, events, review)
        release.checkProposedItems()
        leaveClosedReview()
    }

    private func finish(_ step: SubmitReadingStep, _ read: (ReleaseViewModel) async -> Void) async {
        await read(release)
        finishedSteps.insert(step)
    }

    /// What the sheet has gone through while `isReading`.
    var readSteps: Set<SubmitReadingStep> {
        finishedSteps.union(release.reviewStepsRead.map(SubmitReadingStep.init))
    }

    /// The builds every minute: Apple lists an upload a few minutes after
    /// Xcode sends it.
    func keepFresh() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(60))
            guard !Task.isCancelled, !release.isSubmitting else { continue }
            await release.refreshStatus()
        }
    }

    private func show(_ intent: SubmitIntent) {
        switch intent {
        case .version:
            questions = release.blockerOutsideSheet == nil && release.submitFacts.withVersion == nil ? release.submitQuestions : []
            page = questions.isEmpty ? .list : .question(0)
        case .list, .item:
            page = .list
        case let .inside(id):
            let facts = release.submitFacts
            let submission = id.flatMap { id in facts.submissions.first { $0.id == id } } ?? facts.withVersion ?? facts.withoutVersion
            page = submission.map { .inside($0.id) } ?? .list
        }
    }

    /// The review on screen ended or was taken back meanwhile.
    private func leaveClosedReview() {
        let known = Set(release.submitFacts.submissions.map(\.id))
        switch page {
        case let .inside(id) where !known.contains(id), let .takeOut(id, _) where !known.contains(id): page = .list
        default: break
        }
    }

    // MARK: - What's on screen

    /// The list, what's inside a review or Take It Out's question; nil on
    /// the other pages.
    var content: SubmitContent? {
        var facts = release.submitFacts
        switch page {
        case .list:
            facts.riskCount = riskCount(release)
            return SubmitListBuilder(facts: facts).content
        case let .inside(id): return facts.submissions.first { $0.id == id }.map { .inside($0, facts: facts) }
        case let .takeOut(id, itemID):
            guard let submission = facts.submissions.first(where: { $0.id == id }), let item = submission.items.first(where: { $0.id == itemID }) else {
                return nil
            }
            return .takeOut(item, of: submission, facts: facts)
        case .question, .build, .release: return nil
        }
    }

    /// The row the sheet was opened for, scrolled to.
    var firstRowID: String? {
        if case let .item(id) = intent { return id }
        return nil
    }

    var isBusy: Bool { release.isSubmitting || release.busyAction != nil || isSaving }

    // MARK: - Buttons

    func perform(_ action: SubmitAction) async {
        switch action {
        case let .toggle(id): release.toggleItem(id)
        case .readChanges: exit = .changes
        case .showRisks: exit = .risks
        case .changeBuild:
            buildID = release.options.buildID
            origin = page
            page = .build
        case .changeRelease: showRelease()
        case let .fix(destination): fix(destination)
        case .finishVersion: finishVersion()
        case let .showInside(id): page = .inside(id)
        case .back: back()
        case let .askTakeOut(id, itemID): page = .takeOut(id, itemID)
        case let .takeOut(id, itemID): await takeOut(itemID, from: id)
        case .readMessage: opensMessage = true
        case let .cancelSubmission(id): release.askCancel(id)
        case let .submitAgain(id): if await release.submitAgain(id) { exit = .close }
        case .submit: if await release.submit() { exit = .close }
        case .close: exit = .close
        }
    }

    private func fix(_ destination: SubmissionBlocker.Destination) {
        if destination == .submitSheet { showRelease() } else { exit = .place(destination) }
    }

    private func showRelease() {
        releaseOptions = release.options
        origin = page
        page = .release
    }

    /// The version's questions, else the page that fixes what it misses.
    private func finishVersion() {
        questions = release.submitQuestions
        if !questions.isEmpty {
            cameFromList = true
            page = .question(0)
        } else if let blocker = release.blockerOutsideSheet {
            fix(blocker.destination)
        } else {
            showRelease()
        }
    }

    private func takeOut(_ itemID: ReviewSubmissionItem.ID, from id: VersionSubmission.ID) async {
        if await release.takeOut(itemID, from: id) { exit = .close } else { page = .inside(id) }
    }

    /// Cancel Submission went through.
    func canceled() {
        exit = .close
    }

    // MARK: - The build and the release

    func useBuild() {
        if let build = release.status?.builds.first(where: { $0.id == buildID }) { release.useBuild(build) }
        page = origin
    }

    func useRelease() {
        release.options.timing = releaseOptions.timing
        release.options.releaseDate = releaseOptions.releaseDate
        release.options.isPhased = releaseOptions.isPhased
        page = origin
    }

    // MARK: - Questions

    var question: SubmitQuestion? {
        guard case let .question(index) = page, questions.indices.contains(index) else { return nil }
        return questions[index]
    }

    /// "1 of 2"; nil when there's one.
    var place: String? {
        guard case let .question(index) = page, questions.count > 1 else { return nil }
        return String(localized: "\(index + 1) of \(questions.count)", comment: "kind:label · Submit sheet’s questions, which one this is")
    }

    var isFirstQuestion: Bool { page == .question(0) }

    /// A language's row as it is now.
    func whatsNew(_ locale: StoreLocale) -> WhatsNewRow? {
        release.whatsNewRows.first { $0.locale == locale }
    }

    var canContinue: Bool {
        guard !isSaving else { return false }
        switch question {
        case let .whatsNew(locale):
            guard whatsNew(locale)?.state == .missing else { return true }
            let text = writtenTexts[locale] ?? ""
            return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && ListingField.whatsNew.limit?.isExceeded(by: text) != true
        case .encryption: return encryption != nil
        case let .ageRating(question): return question.choice(ageRating[question.id]) != nil
        case nil: return false
        }
    }

    /// Continue, or Accept and Continue. The last one opens the list.
    func continueQuestions() async {
        guard case let .question(index) = page, let question, canContinue else { return }
        isSaving = true
        defer { isSaving = false }
        guard await keep(question) else { return }
        page = questions.indices.contains(index + 1) ? .question(index + 1) : .list
    }

    private func keep(_ question: SubmitQuestion) async -> Bool {
        switch question {
        case let .whatsNew(locale):
            switch whatsNew(locale)?.state {
            case let .suggested(suggestion): return await release.accept(suggestion)
            case .missing: return await release.writeWhatsNew(writtenTexts[locale] ?? "", in: locale)
            case .written, .notPushed, nil: return true
            }
        case .encryption:
            release.options.encryption = encryption
        case let .ageRating(question):
            if let choice = ageRating[question.id] { release.answer(question, with: choice) }
        }
        return true
    }

    /// Back, or Cancel on the first question.
    private func back() {
        switch page {
        case let .question(index) where index > 0: page = .question(index - 1)
        case .question where cameFromList: page = .list
        case .question: exit = .close
        case let .takeOut(id, _): page = .inside(id)
        case .inside where !openedInside: page = .list
        case .inside, .list: exit = .close
        case .build, .release: page = origin
        }
    }

    /// See What's Inside: closing it closes the sheet.
    private var openedInside: Bool {
        if case .inside = intent { return true }
        return false
    }

    /// Esc, and the first button of what's inside a review.
    func leave() async {
        await perform(page == .list ? .close : .back)
    }
}

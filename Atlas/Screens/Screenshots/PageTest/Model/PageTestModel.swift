//
//  PageTestModel.swift
//  Atlas
//

import CoreGraphics
import Foundation
import Observation

/// The page test's page (README-DS §38): the test being prepared on this
/// Mac, or the one Apple has, whoever made it. What it does at Apple is in
/// `+Actions`, what the version sheet changes in `+Versions` and what it
/// says in `+Texts`.
@MainActor
@Observable
final class PageTestModel {
    /// Kept while other sections show, so Screenshots hands it the icon
    /// that arrives later.
    var app: StoreApp
    let services: any PageTestServices
    let suggestions: PageTestSuggestionStore

    private(set) var snapshot: PageTestSnapshot?
    private(set) var isLoading = false
    private(set) var loadError: AppleErrorCopy?
    /// Something changed at Apple while it was being read.
    @ObservationIgnored private var readsAgain = false

    /// The test being prepared. Every change is kept while Atlas is open.
    var draft: PageTestDraft {
        didSet { if draft != oldValue { services.drafts.keep(draft, for: app.id) } }
    }

    private(set) var closedTestID: String?

    var sheet: PageTestSheet?
    var toast: ToastMessage?
    /// What Apple refused outside a sheet.
    var failure: AppleErrorCopy?
    /// Stopping, starting or deleting now.
    var isActing = false
    /// Making the test, from the submit sheet.
    var run: PageTestRun?
    /// Using a version, from its sheet.
    var promotion: PageTestPromotion?
    /// A made test App Review has to see, which the submission's sheet
    /// opens on once this one closes.
    var submits: String?

    /// What the toast's Undo brings back.
    @ObservationIgnored var undoneDraft: PageTestDraft?
    /// The icons of files chosen for versions, and live screenshots, as the
    /// Screenshots section draws them.
    @ObservationIgnored let image: @MainActor (LiveScreenshot, Int) async -> CGImage?

    init(
        app: StoreApp, services: any PageTestServices, suggestions: PageTestSuggestionStore = .shared,
        image: @escaping @MainActor (LiveScreenshot, Int) async -> CGImage? = { _, _ in nil }
    ) {
        self.app = app
        self.services = services
        self.suggestions = suggestions
        self.image = image
        draft = services.drafts.draft(for: app.id)
        closedTestID = services.drafts.kept(for: app.id).closedTestID
    }

    // MARK: - State

    var stage: PageTestStage { PageTestStage(snapshot?.test, closed: closedTestID, today: services.today) }

    /// Why Submit the Test… waits, the first one first.
    var problems: [PageTestProblem] { snapshot.map { PageTestReadiness.problems(draft, in: $0) } ?? [] }

    func problem(of version: PageTestVersionDraft) -> PageTestProblem? {
        problems.first { $0.versionID == version.id }
    }

    /// The assistant's suggestion, while it's about what the page shows.
    var suggestion: PageTestSuggestion? {
        suggestions.suggestion(for: app.id).flatMap { snapshot != nil && $0.applies(to: stage) ? $0 : nil }
    }

    var languages: [String] { snapshot?.languages ?? [] }

    // MARK: - Reading

    /// Reads the page, its build's icons and the test again. What's shown
    /// stays until the answer.
    func load() async {
        guard !isLoading else {
            readsAgain = true
            return
        }
        isLoading = true
        defer { isLoading = false }
        repeat {
            readsAgain = false
            await read()
        } while readsAgain && !Task.isCancelled
    }

    private func read() async {
        do {
            snapshot = try await services.snapshot(for: app)
            loadError = nil
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            loadError = AppleErrorCopy(String(localized: "The page test didn’t load.", comment: "kind:error · page test"), error: error)
        }
    }

    /// New Page Test, once a version was used.
    func startAnother() {
        guard let test = stage.test else { return }
        services.drafts.close(testID: test.experiment.id, for: app.id)
        closedTestID = test.experiment.id
    }

    /// The draft is at Apple: this Mac has nothing left of it.
    func clearDraft() {
        draft = PageTestDraft()
        services.drafts.clear(for: app.id)
        pruneFiles()
    }

    /// Deletes the chosen files no version or suggestion needs.
    func pruneFiles() {
        let waiting = suggestions.suggestion(for: app.id)?.draft?.filePaths ?? []
        let undone = undoneDraft?.filePaths ?? []
        services.files.prune(appID: app.id, keeping: services.drafts.filePaths(for: app.id).union(waiting).union(undone))
    }
}

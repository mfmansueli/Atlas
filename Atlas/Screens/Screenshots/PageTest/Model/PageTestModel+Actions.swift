//
//  PageTestModel+Actions.swift
//  Atlas
//

import Foundation

extension PageTestModel {
    // MARK: - On this Mac

    /// Save for Later: the draft survives a relaunch.
    func saveForLater() {
        do {
            var saved = draft
            saved.savedAt = services.today
            try services.drafts.save(saved, for: app.id)
            pruneFiles()
            toast = ToastMessage(text: String(localized: "Page test saved on this Mac.", comment: "kind:toast · page test"))
        } catch {
            failure = AppleErrorCopy(
                summary: String(localized: "The test couldn’t be saved on this Mac. Free some space and try again.", comment: "kind:error · page test"),
                details: error.localizedDescription
            )
        }
    }

    // MARK: - Submit the Test…

    /// Makes the test at Apple. A test App Review has to see then waits for
    /// the one submission; one it doesn't is running.
    func submit(named name: String) {
        guard run?.isRunning != true, problems.isEmpty else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.name = trimmed.isEmpty ? suggestedName : trimmed
        let run = PageTestRun(requests: services.requests, transport: services.transport)
        self.run = run
        run.start(draft, for: app, languages: languages) { [weak self] outcome in
            await self?.made(outcome)
        }
    }

    private func made(_ outcome: PageTestOutcome) async {
        guard outcome.isMade else {
            // Another test is in the way: the page shows it.
            if case .inProgress = outcome { await load() }
            return
        }
        clearDraft()
        suggestions.remove(for: app.id)
        await load()
        switch outcome {
        case let .needsReview(testID):
            submits = testID
            closeSheet()
        case .started:
            toast = ToastMessage(text: PageTestConfirmation.start.done)
            closeSheet()
        case let .notStarted(_, copy):
            failure = copy
            closeSheet()
        case .inProgress, .failed, .cancelled: break
        }
    }

    /// The sheet closes, and what it was doing is over.
    func closeSheet() {
        sheet = nil
        run = nil
        promotion = nil
    }

    // MARK: - Stop, start, delete

    func confirm(_ confirmation: PageTestConfirmation) async {
        guard !isActing, let test = stage.test else { return }
        isActing = true
        defer { isActing = false }
        sheet = nil
        failure = nil
        let requests = services.requests, id = test.experiment.id
        do {
            let calls = PageTestCalls()
            try await calls {
                switch confirmation {
                case .stop: try await requests.stopProductPageExperiment(id: id)
                case .start: try await requests.startProductPageExperiment(id: id)
                case .delete: try await requests.deleteProductPageExperiment(id: id)
                }
            }
            suggestions.remove(for: app.id)
            toast = ToastMessage(text: confirmation.done)
            await load()
        } catch {
            failure = AppleErrorCopy(confirmation.failure, error: error)
            await load()
        }
    }

    // MARK: - Use Version B…

    /// Puts the version on the page, and on the one being prepared when
    /// `andNext`.
    func use(_ version: PageTestVersionAtApple, in test: PageTestAtApple, andNext: Bool) async {
        guard let live = snapshot?.liveVersion, promotion?.isSending != true else { return }
        let promotion = PageTestPromotion(requests: services.requests)
        self.promotion = promotion
        await promotion.use(version.id, titled: test.title(of: version), on: live, andOn: andNext ? snapshot?.preparedVersion : nil)
        await settle(promotion)
    }

    /// Try Again, for the version being prepared alone.
    func tryNextAgain(_ version: PageTestVersionAtApple, in test: PageTestAtApple) async {
        guard let promotion else { return }
        await promotion.tryAgain(version.id, titled: test.title(of: version))
        await settle(promotion)
    }

    private func settle(_ promotion: PageTestPromotion) async {
        guard case .used = promotion.outcome else { return }
        suggestions.remove(for: app.id)
        closeSheet()
        await load()
    }

    /// Done, after the page changed and the version being prepared didn't.
    func finishUsing() async {
        suggestions.remove(for: app.id)
        closeSheet()
        await load()
    }

    // MARK: - Suggestions

    /// Goes on with what the assistant suggests: the versions come to the
    /// page, with Undo; using one or stopping still asks.
    func takeSuggestion() {
        guard let suggestion else { return }
        switch suggestion.action {
        case let .prepare(suggested):
            undoneDraft = draft
            draft = suggested
            suggestions.remove(for: app.id)
            toast = ToastMessage(text: String(localized: "Versions added. Check them before you submit.", comment: "kind:toast · page test"), canUndo: true)
        case let .use(_, versionID, _): sheet = .use(versionID)
        case .stop: sheet = .confirm(.stop)
        }
    }

    func dismissSuggestion() {
        suggestions.remove(for: app.id)
        pruneFiles()
    }

    /// Undo in the toast: the versions as they were.
    func undo() {
        toast = nil
        guard let before = undoneDraft else { return }
        undoneDraft = nil
        draft = before
        pruneFiles()
    }

    // MARK: - The app's icon

    /// Add It to the App…: the code change a version's icon needs.
    func addIconRequest(for version: PageTestVersionDraft) -> ChangeAppRequest? {
        guard let icon = version.icon else { return nil }
        return ChangeAppRequest(
            appID: app.id, appName: app.name, bundleID: app.bundleID,
            title: String(localized: "Add the icon \(icon.name)", comment: "kind:title · a change in the app’s code, the variable is the icon’s name"),
            why: String(
                localized: "\(draft.title(of: version)) of the page test shows it, and Apple only takes an icon that is in the app.",
                comment: "kind:why · a change in the app’s code; the variable is “Version B”"
            ),
            change: String(
                localized: "Add \(icon.name) as an alternate icon in the asset catalog and include every alternate icon in the build.",
                comment: "kind:description · a change in the app’s code, the variable is the icon’s name"
            )
        )
    }

    /// Change the App…: the used version's icon for everyone.
    func makeDefaultIconRequest(for version: PageTestVersionAtApple, in test: PageTestAtApple) -> ChangeAppRequest? {
        guard let name = version.treatment.iconName else { return nil }
        return ChangeAppRequest(
            appID: app.id, appName: app.name, bundleID: app.bundleID,
            title: String(localized: "Make \(name) the app’s icon", comment: "kind:title · a change in the app’s code, the variable is the icon’s name"),
            why: String(
                localized: "You chose \(test.title(of: version)) in the page test, and its icon only changes with a new build.",
                comment: "kind:why · a change in the app’s code; the variable is “Version B”"
            ),
            change: String(
                localized: "Make \(name) the default icon in the asset catalog, in every size.",
                comment: "kind:description · a change in the app’s code, the variable is the icon’s name"
            )
        )
    }
}

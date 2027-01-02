//
//  ReleaseViewModel+Submit.swift
//  Atlas
//

import Foundation

// Submitting: the questions before the list, what's checked, and Submit
// itself, which pushes what waits and then sends one review.
extension ReleaseViewModel {
    // MARK: - What's New

    /// One row per language of the version; empty for a first version,
    /// which has no What's New.
    var whatsNewRows: [WhatsNewRow] {
        WhatsNewRow.rows(for: content, appID: app.id, queue: queue, suggestions: suggestions)
    }

    /// Accept on a suggested What's New: accepted as the Store Page does
    /// it, so it waits in Review & Push with the other changes.
    func accept(_ suggestion: FieldSuggestion) async -> Bool {
        guard let model = await storePageForWhatsNew() else { return false }
        model.acceptSuggestion(suggestion)
        // The Store Page's own toast isn't on screen here.
        model.toast = nil
        return true
    }

    /// What's New written in the sheet: an edit like any on the Store Page.
    func writeWhatsNew(_ text: String, in locale: StoreLocale) async -> Bool {
        guard let model = await storePageForWhatsNew() else { return false }
        model.edit(.whatsNew, in: locale, to: text)
        return true
    }

    private func storePageForWhatsNew() async -> StorePageViewModel? {
        guard let model = await storePageModel?() else {
            submitError = AppleErrorCopy(
                summary: String(localized: "The Store Page didn’t load. Accept the text there.", comment: "kind:error · Submit sheet"), details: nil
            )
            return nil
        }
        return model
    }

    /// Nothing stops the version.
    var canSubmit: Bool { status != nil && versionProblem == nil && !isSubmitting }

    // MARK: - What's checked

    /// A row's checkbox. Checking one App Store Connect refused tries it
    /// again.
    func toggleItem(_ id: String) {
        if refusals.removeValue(forKey: id) != nil {
            leftOut.remove(id)
            return
        }
        if leftOut.remove(id) == nil { leftOut.insert(id) }
    }

    /// The sheet opens with everything checked.
    func startSheet() {
        leftOut = []
        submitError = nil
    }

    /// A confirmed proposal's choice of what goes, once it's read: the rest
    /// that's ready starts unchecked.
    func checkProposedItems() {
        guard let proposedItems else { return }
        self.proposedItems = nil
        leftOut = Set(reviewItems.map(\.id)).subtracting(proposedItems)
    }

    // MARK: - Submitting

    /// Pushes what waits in Review & Push, then sends what's checked as one
    /// review. Nothing is submitted when a change doesn't go, or when the
    /// push made something ready the person hasn't seen in the list.
    @discardableResult
    func submit() async -> Bool {
        let shown = submitFacts
        guard !isSubmitting, shown.goingCount > 0 else { return false }
        let known = Set(shown.items.flatMap(\.parts)).union(shown.version.map { [$0.part] } ?? [])
        return await submitting {
            guard await prepareToSend(ageRating: shown.isVersionGoing, pushing: shown.sendsFirst) else { return false }
            // The version as it was checked: its page is read again later.
            var facts = submitFacts
            facts.version = shown.version
            guard !Self.hasNews(facts, since: shown) else {
                submitError = AppleErrorCopy(
                    summary: String(localized: "Your changes are sent, and the list changed. Check it, then submit.", comment: "kind:error · Submit sheet"),
                    details: nil
                )
                return false
            }
            let plan = SubmissionPlan(
                appID: app.id, platform: status?.version.platform, version: shown.isVersionGoing ? planVersion : nil,
                parts: facts.goingItems.flatMap(\.parts), knownParts: known.union(facts.items.flatMap(\.parts))
            )
            return await send(plan, count: facts.goingCount) { try await services.release.submit(plan) }
        }
    }

    /// Sends a review Apple returned back to it, with its rejected items
    /// fixed; the version's with the chosen build.
    @discardableResult
    func submitAgain(_ id: VersionSubmission.ID) async -> Bool {
        guard !isSubmitting else { return false }
        let shown = submitFacts.submissions.first { $0.id == id }
        let hasVersion = shown?.versionID != nil
        let kinds = Set(shown?.activeItems.map(\.part.kind) ?? [])
        return await submitting {
            guard await prepareToSend(ageRating: hasVersion, pushing: { change in
                hasVersion || kinds.contains { $0.isMade(by: change) }
            }) else { return false }
            guard let submission = submitFacts.submissions.first(where: { $0.id == id }), submission.hasUnresolvedIssues else {
                submitError = AppleErrorCopy(
                    summary: String(localized: "This review isn’t waiting for you anymore.", comment: "kind:error · Submit sheet"), details: nil
                )
                return false
            }
            let isVersions = submission.versionID != nil && submission.versionID == status?.version.id && phase == .rejected
            let plan = SubmissionPlan(
                appID: app.id, platform: status?.version.platform, version: isVersions ? planVersion : nil,
                parts: submission.activeItems.map(\.part).filter { $0.kind != .version }, knownParts: submission.parts
            )
            return await send(plan, count: submitFacts.shownItems(of: submission).count) {
                if isVersions {
                    try await services.release.submit(plan)
                } else {
                    try await services.release.resubmit(id, fixed: submission.rejectedItems.map(\.id))
                }
            }
        }
    }

    private func submitting(_ work: () async -> Bool) async -> Bool {
        isSubmitting = true
        submitError = nil
        defer {
            isSubmitting = false
            submitProgress = nil
        }
        return await work()
    }

    /// Everything that has to be in App Store Connect before a review is
    /// sent: the age rating answers, which go with a version, then the
    /// changes in `isPushed`. True when it is, and what's there was read
    /// again.
    private func prepareToSend(ageRating: Bool, pushing isPushed: (PendingChange) -> Bool) async -> Bool {
        if ageRating, await !saveAgeRating() { return false }
        guard queue.changes(for: app.id).contains(where: isPushed) else { return true }
        guard await pushFirst(isPushed) else { return false }
        await readEvents()
        await readReview(force: true)
        // What a push made has new IDs: without them, nothing is sent.
        guard !reviewFailed else {
            return stop(String(
                localized: "Your changes are sent, but Atlas couldn’t read what’s ready. Submit again in a minute.", comment: "kind:error · Submit sheet"
            ))
        }
        return true
    }

    /// Something is ready now that wasn't in the list, or something that
    /// was checked can't go anymore.
    static func hasNews(_ facts: SubmitFacts, since shown: SubmitFacts) -> Bool {
        let before = Set(shown.items.map(\.id))
        let going = Set(facts.goingItems.map(\.id))
        return !going.isSubset(of: before) || !Set(shown.goingItems.map(\.id)).isSubset(of: going)
    }

    /// The version as chosen in the sheet.
    private var planVersion: SubmissionPlan.Version? {
        guard let status, let build = selectedBuild else { return nil }
        let answer = options.encryption?.usesNonExemptEncryption
        return SubmissionPlan.Version(
            id: status.version.id, buildID: build.id, attachedBuildID: status.attachedBuildID,
            usesNonExemptEncryption: answer == build.usesNonExemptEncryption ? nil : answer,
            timing: options.releaseTiming, isPhased: status.isFirstVersion ? nil : options.isPhased
        )
    }

    private func send(_ plan: SubmissionPlan, count: Int, write: () async throws -> Void) async -> Bool {
        let sampleText = SampleStage.isOpen ? sampleSentText(plan, count: count) : nil
        submitProgress = sampleText != nil ? SampleText.submitting : count == 1
            ? String(localized: "Sending 1 thing to Apple…", comment: "kind:loading · Submit sheet")
            : String(localized: "Sending \(count) things to Apple…", comment: "kind:loading · Submit sheet")
        let sent = reviewItems.filter { !Set($0.parts).isDisjoint(with: plan.parts) }
        do {
            try await write()
        } catch {
            await note(error, plan: plan)
            return false
        }
        noteSent(plan.parts, items: sent)
        if plan.version != nil, let answer = options.encryption { saveEncryption(answer) }
        leftOut = []
        if let version = plan.version {
            proposals.settle(.submit, appID: app.id, versionID: version.id)
            proposals.settle(.resubmit, appID: app.id, versionID: version.id)
        }
        ReleaseNotifier.shared.requestAuthorization()
        onMessage(sampleText ?? Self.sentText(count, version: count == 1 && plan.version != nil ? versionString : nil))
        await loadAfterWrite()
        await readReview(force: true)
        justSentID = plan.orderedParts.first.flatMap { review?.submission(containing: $0)?.id }
        onChanged()
        return true
    }

    /// "Sent 5 things to Apple."; the version alone by its number.
    static func sentText(_ count: Int, version: String? = nil) -> String {
        if SampleStage.isOpen { return SampleText.submitted(count) }
        if let version { return String(localized: "Sent \(version) to Apple.", comment: "kind:toast · after Submit, only the version") }
        return count == 1
            ? String(localized: "Sent 1 thing to Apple.", comment: "kind:toast · after Submit")
            : String(localized: "Sent \(count) things to Apple.", comment: "kind:toast · after Submit")
    }

    /// What App Store Connect refused: the item it's about moves on top,
    /// unchecked; the others stay checked for the next try.
    private func note(_ error: any Error, plan: SubmissionPlan) async {
        let items = reviewItems
        let names = submitFacts.names
        let failure = error as? SubmissionFailure
        let refused = Set(failure?.refusedParts(among: plan.parts) ?? [])
        for item in items where !refused.isDisjoint(with: item.parts) {
            refusals[item.id] = ReviewRefusal(revision: item.revision)
        }
        submitError = SubmitFailureText(names: names).copy(error)
        // Some of it may have gone: what's there now is where the next try
        // starts, and what's new in a draft shows in the list.
        await refreshStatus()
        await readEvents()
        await readReview(force: true)
    }

    // MARK: - Before it's sent

    /// Pushes the changes in `isPushed` and waits. False, with the reason
    /// in `submitError`, when any of them didn't go: nothing is submitted
    /// then, so App Review never sees half of what was edited.
    private func pushFirst(_ isPushed: (PendingChange) -> Bool) async -> Bool {
        guard !push.isRunning else {
            return stop(String(localized: "A push is still running. Submit again when it has finished."))
        }
        let changes = queue.changes(for: app.id).filter(isPushed)
        let blocked = changes.count(where: \.isBlocked)
        guard blocked == 0 else {
            return stop(blocked == 1
                ? String(localized: "1 change can’t be pushed yet. Read it in Review & Push.", comment: "kind:error · Submit sheet")
                : String(localized: "\(blocked) changes can’t be pushed yet. Read them in Review & Push.", comment: "kind:error · Submit sheet"))
        }
        let count = queue.count(of: changes)
        submitProgress = count == 1 ? String(localized: "Pushing 1 change…") : String(localized: "Pushing \(count) changes…")
        push.dismissFinished()
        push.push(changes)
        await push.waitUntilFinished()
        let failed = push.failedCount
        let left = queue.count(of: queue.changes(for: app.id).filter(isPushed))
        guard failed == 0, left == 0 else {
            return stop(String(
                localized: "\(max(failed, left)) changes couldn’t be pushed, so nothing was submitted. Review & Push says why."
            ))
        }
        push.dismissFinished()
        return true
    }

    private func stop(_ text: String) -> Bool {
        submitError = AppleErrorCopy(summary: text, details: nil)
        return false
    }

    /// Keeps the answer in App Information → Export Compliance.
    private func saveEncryption(_ answer: EncryptionAnswer) {
        let notesStore = services.appInformation.notes
        var notes = notesStore.notes(for: app.id)
        guard notes.exportAnswers != answer.answers else { return }
        notes.exportAnswers = answer.answers
        notesStore.setNotes(notes, for: app.id)
    }
}

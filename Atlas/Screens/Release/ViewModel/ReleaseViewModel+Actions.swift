//
//  ReleaseViewModel+Actions.swift
//  Atlas
//

import Foundation

// The version card's buttons after submitting. Each is one write; the
// ones that can't be taken back ask first.
extension ReleaseViewModel {
    /// A button on the card: asks first when the action needs it.
    func request(_ action: ReleaseAction) {
        actionError = nil
        cancelingID = nil
        if action.confirmation(version: versionString) != nil {
            confirming = action
        } else {
            Task { await perform(action) }
        }
    }

    /// Cancel Submission… on one review: the Submit sheet's, or the one a
    /// product page or an event is in.
    func askCancel(_ id: VersionSubmission.ID) {
        actionError = nil
        cancelingID = id
        confirming = .cancelSubmission
    }

    /// Cancel Submission… on a page or an event: reads the reviews first,
    /// since it can be in one Atlas didn't send. False when it isn't in one
    /// that can be taken back.
    func askCancel(containing part: ReviewItemPart) async -> Bool {
        sampleState?.makeReview(for: part)
        if status == nil { await load() }
        await readReview(force: true)
        guard let submission = review?.submission(containing: part), submission.canCancel else { return false }
        askCancel(submission.id)
        return true
    }

    /// The review Cancel Submission… is about.
    var submissionToCancel: VersionSubmission? {
        guard let cancelingID else { return status?.submission }
        return submitFacts.submissions.first { $0.id == cancelingID }
    }

    func perform(_ action: ReleaseAction) async {
        guard busyAction == nil, let status else { return }
        confirming = nil
        busyAction = action
        actionError = nil
        defer { busyAction = nil }
        let canceled = action == .cancelSubmission ? submissionToCancel : nil
        do {
            let message = try await send(action, status: status)
            if canceled == nil || canceled?.versionID == status.version.id {
                proposals.settle(ReleaseProposal.Action(action), appID: app.id, versionID: status.version.id)
            }
            if action == .pause || action == .resume {
                // A write the person confirmed outside Review & Push: History keeps it (README-An2).
                push.history.add(DirectWriteRecord.phasedRelease(
                    appID: app.id, appName: app.name, version: status.version.versionString, paused: action == .pause, date: now()
                ))
            }
            if let message { onMessage(message) }
            if let canceled { noteCanceled(canceled) }
            await loadAfterWrite()
            if action == .cancelSubmission { await readReview(force: true) }
            // Whether it's out already is only known once it's read again.
            if let canceled { onMessage(canceledMessage(canceled)) }
            onChanged()
        } catch {
            actionError = AppleErrorCopy(String(localized: "App Store Connect didn’t make the change.", comment: "kind:error"), error: error).text
        }
    }

    /// Sends the write; returns what to say once it went.
    private func send(_ action: ReleaseAction, status: ReleaseStatus) async throws -> String? {
        let version = status.version.versionString
        switch action {
        case .cancelSubmission:
            guard let submission = submissionToCancel else { throw ReleaseActionError.nothingToAct }
            try await services.release.cancelSubmission(submission.id)
            return nil
        case .releaseNow:
            try await services.release.release(versionID: status.version.id)
            if SampleStage.isOpen { return SampleText.released }
            return status.phased == nil
                ? String(localized: "Releasing \(version). It’s on the App Store once Apple processes it.", comment: "kind:toast · after Release Now")
                : String(localized: "Releasing \(version). Phased release: 1% of automatic updates today.")
        case .pause, .resume:
            guard let phased = status.phased else { throw ReleaseActionError.nothingToAct }
            try await services.release.setPhasedRelease(phased.id, to: action == .pause ? .paused : .active)
            return nil
        case .releaseToEveryone:
            guard let phased = status.phased else { throw ReleaseActionError.nothingToAct }
            try await services.release.setPhasedRelease(phased.id, to: .complete)
            if SampleStage.isOpen { return SampleText.released }
            return String(localized: "\(version) now goes to everyone with automatic updates.")
        }
    }

    /// What to say after Cancel Submission: Apple takes a submission out in
    /// its own time, so the version may still be locked.
    private func canceledMessage(_ submission: VersionSubmission) -> String {
        let name = CancelSubmissionQuestion(submission, facts: submitFacts).name
        let isOut = submission.versionID == nil ? submitFacts.submissions.allSatisfy { $0.id != submission.id } : phase == .prepare
        return isOut
            ? String(localized: "\(name) is out of App Review. Edit it, then submit again.", comment: "kind:toast")
            : String(localized: "Apple is taking \(name) out of App Review. Refresh in a few minutes.", comment: "kind:toast")
    }

    /// The question before `action`; Cancel Submission's names what's in
    /// the review.
    func question(of action: ReleaseAction) -> String {
        guard action == .cancelSubmission, let submissionToCancel else { return action.confirmation(version: versionString) ?? "" }
        return CancelSubmissionQuestion(submissionToCancel, facts: submitFacts).title
    }

    /// What it says under the question.
    func consequence(of action: ReleaseAction) -> String {
        guard action == .cancelSubmission, let submissionToCancel else { return action.consequence(version: versionString) }
        return CancelSubmissionQuestion(submissionToCancel, facts: submitFacts).message
    }

    /// The version is with App Review and can be taken back now.
    var canCancelSubmission: Bool {
        (phase == .waitingForReview || phase == .inReview) && status?.submission?.canCancel == true
    }

    /// Take It Out: one rejected thing leaves its review, and the others go
    /// ahead without it.
    @discardableResult
    func takeOut(_ itemID: ReviewSubmissionItem.ID, from submissionID: VersionSubmission.ID) async -> Bool {
        let facts = submitFacts
        guard !isSubmitting, let submission = facts.submissions.first(where: { $0.id == submissionID }),
              let item = submission.items.first(where: { $0.id == itemID }) else { return false }
        isSubmitting = true
        submitError = nil
        defer { isSubmitting = false }
        let name = facts.name(of: item)
        do {
            try await services.release.takeOut(itemID)
        } catch {
            submitError = AppleErrorCopy(
                String(localized: "App Store Connect didn’t take \(name) out.", comment: "kind:error · Take It Out, an item’s name"), error: error
            )
            return false
        }
        onMessage(Self.takenOutText(name, place: SubmitContent.place(of: item)))
        await loadAfterWrite()
        await readReview(force: true)
        onChanged()
        return true
    }

    static func takenOutText(_ name: String, place: String) -> String {
        String(localized: "\(name) went back to \(place).", comment: "kind:toast · Take It Out, an item’s name and its section")
    }

    /// Where Apple's message and the conversation with App Review are.
    var appStoreConnectURL: URL {
        AppStoreConnectWebPage.distribution(appID: app.id)
    }
}

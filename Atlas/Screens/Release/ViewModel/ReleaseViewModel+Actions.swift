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
        if action.confirmation(version: versionString) != nil {
            confirming = action
        } else {
            Task { await perform(action) }
        }
    }

    /// Pause Phased Release, or Resume.
    var pauseAction: ReleaseAction {
        if case .phased(_, true) = phase { return .resume }
        return .pause
    }

    var pauseTitle: String {
        pauseAction == .resume ? String(localized: "Resume Phased Release") : String(localized: "Pause Phased Release")
    }

    func perform(_ action: ReleaseAction) async {
        guard busyAction == nil, let status else { return }
        confirming = nil
        busyAction = action
        actionError = nil
        defer { busyAction = nil }
        do {
            let message = try await send(action, status: status)
            proposals.settle(ReleaseProposal.Action(action), appID: app.id, versionID: status.version.id)
            if action == .pause || action == .resume {
                // A write the person confirmed outside Review & Push: History keeps it (README-An2).
                push.history.add(DirectWriteRecord.phasedRelease(
                    appID: app.id, appName: app.name, version: status.version.versionString, paused: action == .pause, date: now()
                ))
            }
            if let message { onMessage(message) }
            await load()
            // Whether it's out already is only known once it's read again.
            if action == .cancelSubmission { onMessage(canceledMessage(version: status.version.versionString)) }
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
            guard let submission = status.submission else { throw ReleaseActionError.nothingToAct }
            try await services.release.cancelSubmission(submission.id)
            return nil
        case .releaseNow:
            try await services.release.release(versionID: status.version.id)
            return status.phased == nil
                ? String(localized: "Releasing \(version). It’s live once Apple processes it.")
                : String(localized: "Releasing \(version). Phased release: 1% of automatic updates today.")
        case .pause, .resume:
            guard let phased = status.phased else { throw ReleaseActionError.nothingToAct }
            try await services.release.setPhasedRelease(phased.id, to: action == .pause ? .paused : .active)
            return nil
        case .releaseToEveryone:
            guard let phased = status.phased else { throw ReleaseActionError.nothingToAct }
            try await services.release.setPhasedRelease(phased.id, to: .complete)
            return String(localized: "\(version) now goes to everyone with automatic updates.")
        case .submitAgain:
            guard let submission = status.submission, submission.hasUnresolvedIssues else { throw ReleaseActionError.nothingToAct }
            try await services.release.resubmit(submission.id)
            return String(localized: "\(version) is submitted again.")
        }
    }

    /// What to say after Cancel Submission: Apple takes a submission out in
    /// its own time, so the version may still be locked.
    private func canceledMessage(version: String) -> String {
        phase == .prepare
            ? String(localized: "\(version) is out of App Review. Edit it, then submit again.", comment: "kind:toast")
            : String(localized: "Apple is taking \(version) out of App Review. Refresh in a few minutes.", comment: "kind:toast")
    }

    /// What Cancel Submission's confirmation says, by what else goes out.
    func consequence(of action: ReleaseAction) -> String {
        action.consequence(version: versionString, takesMore: status?.submission?.eventIDs.isEmpty == false)
    }

    /// The version is with App Review and can be taken back now.
    var canCancelSubmission: Bool {
        (phase == .waitingForReview || phase == .inReview) && status?.submission?.canCancel == true
    }

    /// Submit Again goes straight back to App Review when the submission
    /// is still open there; otherwise the Submit sheet starts a new one.
    var resubmitsDirectly: Bool {
        status?.submission?.hasUnresolvedIssues == true
    }

    /// Where Apple's message and the conversation with App Review are.
    var appStoreConnectURL: URL {
        URL(string: "https://appstoreconnect.apple.com/apps/\(app.id)/distribution") ?? URL(filePath: "/")
    }
}

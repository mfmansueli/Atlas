//
//  ReviewsViewModel+AppleModel.swift
//  Atlas
//

import Foundation

// Apple's model in Reviews (README-DS §27.1): what it has to do here, what
// a review it hasn't written for says, and the sidebar's line while there
// are no groups.
extension ReviewsViewModel {
    /// Changes when Apple's model may have something to write: it got
    /// ready, was chosen, or the reviews were read again.
    struct AppleWork: Hashable {
        var writesReplies: Bool
        var writesSummaries: Bool
        var fetchedAt: Date?
    }

    var appleWork: AppleWork {
        let center = appleWriter.center
        return AppleWork(writesReplies: isPro && center.writesReplies, writesSummaries: isPro && center.writesSummaries, fetchedAt: archive.fetchedAt)
    }

    func writeWithAppleModel() async {
        guard isPro, hasLoaded else { return }
        await appleWriter.write(app: app, store: store)
    }

    /// Under a review without a suggestion: "Waiting for Apple's model",
    /// or why it wrote none.
    func appleLine(for review: AppReview) -> String? {
        guard isPro, !isDismissed(review) else { return nil }
        return appleWriter.line(for: review, appID: app.id)
    }

    /// Instead of "No groups yet. Your assistant groups reviews…" when
    /// Apple's model makes them; nil leaves the assistant's button.
    var appleThemesLine: String? {
        let center = appleWriter.center
        guard center.wantsSummaries else { return nil }
        if center.isWaitingForSummaries { return String(localized: "Waiting for Apple’s model", comment: "kind:loading") }
        guard center.state == .ready else { return nil }
        return String(
            localized: "No groups yet. Apple’s model groups reviews once several are about the same thing.",
            comment: "kind:empty-state · What people write about, with Apple’s model chosen"
        )
    }
}

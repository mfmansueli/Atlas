//
//  SampleReviewsServices.swift
//  Atlas
//

import Foundation

/// Reviews without App Store Connect: scenes load the sample reviews into
/// the store, so reading brings them back, and a reply "sent" here goes
/// nowhere. Optionally failing, never finishing, or refusing replies.
@MainActor
struct SampleReviewsServices: ReviewsServices {
    var error: AppStoreConnectError?
    /// A read that never ends, for the loading scene.
    var neverFinishes = false
    /// Apple refuses every reply, as it does for a key that may not write.
    var refusesReplies = false
    /// Apple has a summary of Lumen's reviews; only the Sample App and the
    /// scenes about them say so.
    var hasAppleSummaries = SampleStage.isOpen
    var translator: any ReviewTranslator = SampleReviewTranslator()

    func reviews(for app: StoreApp, after _: String?) async throws -> ReviewsPage {
        if neverFinishes { try await Task.sleep(for: .seconds(3600)) }
        if let error { throw error }
        let isLumen = app.id == SampleApps.AppID.lumen
        return ReviewsPage(reviews: isLumen ? SampleReviewsData.reviews : [], next: nil, total: isLumen ? SampleReviewsData.writtenTotal : 0)
    }

    func currentVersion(for app: StoreApp) async throws -> String? {
        app.id == SampleApps.AppID.lumen ? SampleReviewsData.currentVersion : nil
    }

    func sendReply(_ text: String, to reviewID: AppReview.ID) async throws -> ReviewReply {
        if refusesReplies {
            throw AppStoreConnectError.forbidden(detail: nil, needs: AppleRoleNeed(method: "POST", path: "/v1/customerReviewResponses", keyKind: .team))
        }
        return ReviewReply(id: "debug-reply-\(reviewID)", text: text, date: SampleReviewsData.today)
    }

    func deleteReply(_: ReviewReply.ID) async throws {}

    func appleSummaries(for app: StoreApp) async throws -> [AppleReviewSummary] {
        if neverFinishes { try await Task.sleep(for: .seconds(3600)) }
        if let error { throw error }
        return hasAppleSummaries && app.id == SampleApps.AppID.lumen ? SampleReviewsData.appleSummaries : []
    }

    func ratings(for app: StoreApp, countries: Set<String>) async -> StoreRatings {
        guard app.id == SampleApps.AppID.lumen else { return .unchecked }
        return SampleReviewsData.ratings(in: countries)
    }
}

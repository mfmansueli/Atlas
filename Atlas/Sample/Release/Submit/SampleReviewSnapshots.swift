//
//  SampleReviewSnapshots.swift
//  Atlas
//

import Foundation

/// What board 107's scenes have ready for App Review and in it: Lumen Plus
/// Family (new), new texts for Lumen Plus Monthly, the Private diary page
/// and the Mood Calendar event. The Sample App has only what its other
/// pages have: no Family, which Pricing doesn't sell.
enum SampleReviewSnapshots {
    static let liveVersion = SampleFacts.liveVersion

    static let familyPart = ReviewItemPart(kind: .subscription, resourceID: "family-v1")
    static let monthlyPart = ReviewItemPart(kind: .subscription, resourceID: "monthly-v2")
    static let diaryPart = ReviewItemPart(kind: .productPage, resourceID: "page-diary-v1")
    static let winterPart = ReviewItemPart(kind: .productPage, resourceID: "page-winter-v1")
    static let moodPart = ReviewItemPart(kind: .event, resourceID: SampleInAppEventsData.moodID)
    static let versionPart = ReviewItemPart(kind: .version, resourceID: SampleReleaseData.versionID)

    static let withVersionID = "review-1.4"
    static let withoutVersionID = "review-alone"

    private static let group = ReviewPurchase.Group(id: "group-plus", name: "Lumen Plus", isApproved: true)

    static func family(hasScreenshot: Bool = true) -> ReviewPurchase {
        ReviewPurchase(
            kind: .subscription, id: "family", name: "Lumen Plus Family", type: .autoRenewable, state: "READY_TO_SUBMIT",
            history: PurchaseVersionHistory([PurchaseVersion(
                id: familyPart.resourceID, number: 1, state: "PREPARE_FOR_SUBMISSION",
                texts: ["en-US": PurchaseVersion.Text(name: "Lumen Plus Family", detail: "Lumen Plus for up to 6 people")]
            )]),
            price: "$59.99 a year", group: group, hasReviewScreenshot: hasScreenshot, versionIDs: [familyPart.resourceID]
        )
    }

    /// Pricing's own.
    private static let monthlyPrice = SampleSummaries.pricing(for: SampleApps.AppID.lumen).products.first { $0.name == SampleFacts.monthly }?.basePrice ?? ""

    static let monthly: ReviewPurchase = {
        func texts(_ detail: String) -> [String: PurchaseVersion.Text] {
            Dictionary(uniqueKeysWithValues: ["en-US", "de-DE", "fr-FR"].map { ($0, PurchaseVersion.Text(name: "Lumen Plus Monthly", detail: detail)) })
        }
        return ReviewPurchase(
            kind: .subscription, id: "monthly", name: "Lumen Plus Monthly", type: .autoRenewable, state: "APPROVED",
            history: PurchaseVersionHistory([
                PurchaseVersion(id: "monthly-v1", number: 1, state: "APPROVED", texts: texts("Every prompt")),
                PurchaseVersion(
                    id: monthlyPart.resourceID, number: 2, state: "PREPARE_FOR_SUBMISSION", texts: texts("Every prompt and the Mood Calendar")
                ),
            ]),
            price: "\(monthlyPrice) a month", group: group, versionIDs: ["monthly-v1", monthlyPart.resourceID]
        )
    }()

    static let diary = ReviewPage(id: "page-diary", name: "Private diary", versionID: diaryPart.resourceID, languages: 4, screenshots: 20)
    static let winter = ReviewPage(id: "page-winter", name: "Winter reading", versionID: winterPart.resourceID, languages: 2, screenshots: 10)

    private static let names: [ReviewItemPart: String] = [
        familyPart: "Lumen Plus Family", monthlyPart: "Lumen Plus Monthly", diaryPart: "Private diary", winterPart: "Winter reading", moodPart: "Mood Calendar",
    ]

    /// Everything ready, in `submissions`' company.
    static func snapshot(
        submissions: [VersionSubmission] = [], purchases: [ReviewPurchase] = [family(), monthly], pages: [ReviewPage] = [diary],
        liveVersion: String = SampleReviewSnapshots.liveVersion
    ) -> ReviewSnapshot {
        ReviewSnapshot(
            platform: "IOS", submissions: submissions, liveVersion: liveVersion, purchases: purchases, approvedTypes: [.autoRenewable], pages: pages,
            names: names
        )
    }

    /// What waits in the Sample App: new texts for a subscription Pricing
    /// has, and the Private diary page under the IDs Product Pages has it.
    static var sampleApp: ReviewSnapshot {
        let diary = SampleProductPagesData.pushedPrivateDiary(.prepareForSubmission)
        let pages = diary.versions.map { version in
            ReviewPage(
                id: diary.id, name: diary.name, versionID: version.id, languages: version.localizations.count,
                screenshots: version.localizations.reduce(0) { $0 + $1.screenshotDisplayTypes.count }
            )
        }
        var snapshot = snapshot(purchases: [monthly], pages: pages)
        for page in pages { snapshot.names[ReviewItemPart(kind: .productPage, resourceID: page.versionID)] = page.name }
        return snapshot
    }

    // MARK: - With Apple

    /// 1.4 and everything else, sent today.
    static func together(
        state: String, mood: ReviewSubmissionItem.State? = .readyForReview, others: ReviewSubmissionItem.State = .readyForReview
    ) -> VersionSubmission {
        review(
            id: withVersionID, state: state, sent: SampleReleaseData.date(day: 16, hour: 9),
            items: [(versionPart, others), (familyPart, others), (monthlyPart, others), (diaryPart, others)] + (mood.map { [(moodPart, $0)] } ?? [])
        )
    }

    /// 1.4 with Lumen Plus Family, or alone.
    static func version(with parts: [ReviewItemPart] = []) -> VersionSubmission {
        review(
            id: withVersionID, state: "IN_REVIEW", sent: SampleReleaseData.date(day: 14, hour: 9),
            items: ([versionPart] + parts).map { ($0, .readyForReview) }
        )
    }

    /// The second review: three things without a version.
    static var alone: VersionSubmission {
        review(
            id: withoutVersionID, state: "WAITING_FOR_REVIEW", sent: SampleReleaseData.date(day: 16, hour: 9),
            items: [moodPart, monthlyPart, diaryPart].map { ($0, .readyForReview) }
        )
    }

    private static func review(
        id: String, state: String, sent: Date, items: [(ReviewItemPart, ReviewSubmissionItem.State)]
    ) -> VersionSubmission {
        VersionSubmission(id: id, state: state, submitted: sent, items: items.enumerated().map { index, item in
            ReviewSubmissionItem(id: "\(id)-\(index)", part: item.0, state: item.1)
        })
    }

    /// The Mood Calendar in `together`: the last one added.
    static let moodItemID = "\(withVersionID)-4"
}

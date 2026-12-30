//
//  DebugReviewData+Drafts.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Review & Push with an event, a product page and two products in a draft
/// submission (`review-draft`, `review-draft-refused`).
extension DebugReviewData {
    /// One transport per scene: it remembers what was taken out, and debug
    /// scenes are made again on every render.
    static let draftTransport = DebugDraftSubmissionTransport(items: draftItems, versions: draftVersions)
    static let refusedDraftTransport = DebugDraftSubmissionTransport(items: draftItems, versions: draftVersions, refusal: .rejected(
        statusCode: 409, code: "STATE_ERROR", detail: "The review submission is not in a state that allows items to be removed."
    ))

    private static let draftItems = [
        DraftSubmissionItem(id: "item-event", relationship: "appEvent", resourceID: SampleInAppEventsData.winter.id),
        DraftSubmissionItem(id: "item-page", relationship: "appCustomProductPageVersion", resourceID: "page-version"),
        DraftSubmissionItem(id: "item-monthly", relationship: "subscriptionVersion", resourceID: "monthly-version"),
        DraftSubmissionItem(id: "item-annual", relationship: "subscriptionVersion", resourceID: "annual-version"),
    ]
    private static let draftVersions = [
        SampleProductPagesData.PageID.privateDiary: "page-version", "6450100001": "monthly-version", annualID: "annual-version",
    ]

    @MainActor static var draftChanges: [PendingChange] {
        let app = DebugFixtures.AppID.lumen
        let shots = ProductPageScreenshotsPush(.init(
            appID: app, pageID: SampleProductPagesData.PageID.privateDiary, pageName: "Private diary", currentDeepLink: nil, locale: "de-DE",
            displayType: .iPhone, files: []
        ))
        let page = PendingChange(
            id: "draft.page", appID: app, section: .productPages, group: "Product Pages · Private diary",
            title: "German · Screenshots", flagRegion: "DE", oldValue: String(localized: "The default page’s screenshots"),
            newValue: String(localized: "\(6) screenshots for this page"), requests: [shots.request]
        )
        let texts = [("6450100001", "Lumen Plus Monthly", "FR"), (annualID, "Lumen Plus Annual", "FR"), ("6450100009", "Lumen Plus Weekly", "FR")]
            .map { id, name, region in
                PendingChange(
                    id: "storePage.\(app).inApp.product.\(id).fr-FR.description", appID: app, section: .storePage,
                    group: String(localized: "Store Page · In-App Texts"), title: "\(name) · French", flagRegion: region,
                    oldValue: "Toutes les fonctions", newValue: "Toutes les fonctions, sur tous vos appareils",
                    requests: [PushRequest(method: .patch, path: "/v2/subscriptionLocalizations/\(id)-fr")]
                )
            }
        return DebugInAppEventArtwork.changes().prefix(2).map { change in
            var accepted = change
            accepted.awaitingAcceptance = nil
            return accepted
        } + [page] + texts
    }
}
#endif

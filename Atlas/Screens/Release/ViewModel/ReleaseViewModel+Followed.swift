//
//  ReleaseViewModel+Followed.swift
//  Atlas
//

// What waits elsewhere for App Review's answer, told once something went or
// came back: product pages are followed from now, and an assistant's "submit
// it" on a page or an event is done.
extension ReleaseViewModel {
    /// `items` are what the list had of them; a review sent again has only
    /// its parts.
    func noteSent(_ parts: [ReviewItemPart], items: [ReviewItem]) {
        for item in items where item.kind == .productPage {
            pageSuggestions.done(.submit, appID: app.id, pageID: item.ownerID)
        }
        for part in parts {
            switch part.kind {
            case .productPage: pageStore.followReview(versionID: part.resourceID, state: .waitingForReview, for: app.id)
            case .event: eventSuggestions.remove(for: app.id, eventID: part.resourceID)
            default: break
            }
        }
    }

    func noteCanceled(_ submission: VersionSubmission) {
        for item in submission.items where item.part.kind == .productPage {
            pageStore.followReview(versionID: item.part.resourceID, state: .prepareForSubmission, for: app.id)
        }
    }
}

//
//  AutoReplyCenter+AppleModel.swift
//  Atlas
//

import Foundation

// Writing the replies with Apple's model on this Mac, when neither Claude
// Code nor an API key can. It never sends: `AutoReplyDecision` leaves each
// one for the person, and `send` refuses it again.
extension AutoReplyCenter {
    /// One at a time; a review it can't write for is asked again only
    /// after `requestTimeout`, and its row says why.
    func writeWithAppleModel(app: StoreApp, reviews toWrite: [AppReview], store: ReviewsStore, writer: AppleReviewWriter) async {
        let date = now()
        var left = 0
        for review in toWrite.prefix(AppleReviewWriter.batch) {
            guard !Task.isCancelled else { return }
            update(app.id) { $0.requested[review.id] = date }
            guard let suggestion = await writer.draft(for: review, app: app) else {
                left += 1
                continue
            }
            let added = store.add([suggestion], for: app.id)
            received(added, flags: [:], reviews: store.archive(for: app.id), app: app)
        }
        let leftOut = left
        update(app.id) { archive in
            archive.writeProblem = switch leftOut {
            case 0: nil
            case 1: String(localized: "Apple’s model left 1 review without a reply.", comment: "kind:description · Reply Automatically’s strip")
            default: String(localized: "Apple’s model left \(leftOut) reviews without a reply.", comment: "kind:description · Reply Automatically’s strip")
            }
        }
    }
}

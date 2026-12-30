//
//  PendingChange+RetentionReview.swift
//  Atlas
//

import Foundation

/// Retention messages queued before everything went to App Review from one
/// sheet carry their own review submission as last steps.
extension PendingChange {
    /// Without those steps: pushing it only writes the message.
    var withoutOwnReview: PendingChange {
        let reviewPaths = [RetentionRequests.reviewSubmissionsPath, RetentionRequests.reviewItemsPath]
        guard section == .subscriptionPricing, requests.contains(where: { request in reviewPaths.contains { request.path.hasPrefix($0) } }) else { return self }
        var change = self
        change.requests.removeAll { request in reviewPaths.contains { request.path.hasPrefix($0) } }
        return change
    }
}

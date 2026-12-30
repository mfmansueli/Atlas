//
//  ReviewItemKind+Changes.swift
//  Atlas
//

import Foundation

extension ReviewItemKind {
    /// Whether `change`, waiting in Review & Push, is to something of this
    /// kind: it's pushed before a review with one of them goes. What's
    /// written for a version is only the version's, and an approved
    /// purchase's prices go without a review, so neither waits here.
    func isMade(by change: PendingChange) -> Bool {
        switch self {
        case .version, .image, .video, .other: false
        case .subscriptionGroup, .subscription, .inAppPurchase:
            change.id.contains(".inApp.") || change.id.contains(".inAppReviewNote.") || PromotedPurchaseChangeBuilder.picture(in: change) != nil
        case .productPage: change.section == .productPages
        case .event: change.section == .inAppEvents
        case .pageTest: change.id.hasPrefix(ProductPageTestDeletion.idPrefix)
        case .retentionMessage: change.id.hasPrefix(RetentionChangeBuilder.messagePrefix)
        }
    }
}

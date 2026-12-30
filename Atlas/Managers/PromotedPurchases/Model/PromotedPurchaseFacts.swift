//
//  PromotedPurchaseFacts.swift
//  Atlas
//

import Foundation

/// Everything that decides where a promoted purchase stands: what Apple
/// says about the promotion and about its picture, what waits in Review &
/// Push, and whether the app can finish the purchase.
struct PromotedPurchaseFacts: Hashable, Sendable {
    /// Nil until it's been pushed.
    var promotion: PromotedPurchase?
    var history = PurchaseVersionHistory([])
    /// Waiting in Review & Push.
    var isQueuedToStop = false
    var hasQueuedPicture = false
    /// The app has to take a purchase made on the App Store, and can't yet.
    var isAppMissingCode = false
    /// Pictures uploaded into a version Apple had rejected: until it's sent
    /// again Apple still calls that version rejected.
    var replacedPictureIDs: Set<String> = []
}

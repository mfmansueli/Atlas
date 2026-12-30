//
//  ProductPageWriteResult.swift
//  Atlas
//

import Foundation

/// Where a `ProductPageLocaleWrite` went, with the last response's rate
/// limit.
struct ProductPageWriteResult: Hashable, Sendable {
    var versionID: String
    var localizationID: String?
    var rateLimit: AppStoreConnectRateLimit?
    /// On the approved version, which takes some texts without a review.
    /// The page's other changes still need a version that takes edits.
    var isOnApproved = false
}

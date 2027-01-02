//
//  EncryptionDocumentAttributes.swift
//  Atlas
//

import Foundation

/// The `appEncryptionDeclarationDocuments` attributes Atlas shows: the
/// document's name, size and where Apple is with it.
struct EncryptionDocumentAttributes: Decodable, Sendable {
    struct Delivery: Decodable, Sendable {
        /// `AWAITING_UPLOAD`, `UPLOAD_COMPLETE`, `COMPLETE` or `FAILED`.
        var state: String?
    }

    var fileName: String?
    var fileSize: Int?
    var assetDeliveryState: Delivery?
}

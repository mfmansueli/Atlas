//
//  CustomerReviewSummarizationAttributes.swift
//  Atlas
//

import Foundation

/// A `customerReviewSummarizations` resource: "an AI-generated summary of
/// customer reviews for an app in a specific App Store territory".
struct CustomerReviewSummarizationAttributes: Decodable, Sendable {
    var createdDate: String?
    /// The language it's written in, e.g. "en-US".
    var locale: String?
    var platform: String?
    var text: String?
}

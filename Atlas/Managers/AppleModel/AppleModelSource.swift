//
//  AppleModelSource.swift
//  Atlas
//

import Foundation

/// How what Apple's model wrote is tagged. `client` is kept with each
/// suggestion, the same in every language; `title` is what people read.
enum AppleModelSource {
    static let client = "Apple, on this Mac"

    static var title: String {
        String(localized: "Apple, on this Mac", comment: "kind:label · who wrote a suggestion: Apple’s on-device model")
    }

    /// Where there's no room for the whole name.
    static var shortTitle: String {
        String(localized: "Apple", comment: "kind:label · who wrote a suggestion: Apple’s on-device model, short")
    }

    static let monogram = "AI"

    static func isSource(_ client: String) -> Bool { client == Self.client }
}

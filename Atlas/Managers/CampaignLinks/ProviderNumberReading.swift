//
//  ProviderNumberReading.swift
//  Atlas
//

import Foundation

/// The provider number in what the person pasted: a whole campaign link
/// (its `pt`) or only the number. Apple's API doesn't have the number, so
/// a link made in App Store Connect is where it comes from.
enum ProviderNumberReading: Hashable, Sendable {
    /// Nothing typed yet, or too little to say anything.
    case waiting
    case found(String)
    /// What's wrong, for the line under the field.
    case problem(String)

    /// Shorter is still being typed.
    private static let shortest = 4
    private static let longest = 12

    var number: String? {
        if case let .found(number) = self { return number }
        return nil
    }

    /// Reads `text`. `appIDs` and `vendorNumber` are numbers from App Store
    /// Connect that are easy to paste here by mistake.
    static func read(_ text: String, appIDs: [String] = [], vendorNumber: String? = nil) -> ProviderNumberReading {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return .waiting }
        if text.allSatisfy({ $0.isASCII && $0.isNumber }) { return readNumber(text, appIDs: appIDs, vendorNumber: vendorNumber) }
        guard text.contains("apple.com") || text.contains("pt=") else {
            return .problem(String(localized: "Paste a whole campaign link, or only its number.", comment: "kind:error · Provider number field"))
        }
        let query = text.split(separator: "?", maxSplits: 1).last ?? ""
        let value = query.split(separator: "&").first { $0.hasPrefix("pt=") }?.dropFirst(3).prefix { $0.isASCII && $0.isNumber }
        guard let value, !value.isEmpty else {
            return .problem(String(localized: "This link has no provider number. Copy one from Campaigns.", comment: "kind:error · Provider number field"))
        }
        return .found(String(value))
    }

    private static func readNumber(_ number: String, appIDs: [String], vendorNumber: String?) -> ProviderNumberReading {
        if appIDs.contains(number) {
            return .problem(String(
                localized: "That’s the app’s Apple ID. The provider number is in a campaign link, after “pt=”.", comment: "kind:error · Provider number field"
            ))
        }
        if let vendorNumber, number == vendorNumber {
            return .problem(String(
                localized: "That’s your vendor number. The provider number is in a campaign link, after “pt=”.", comment: "kind:error · Provider number field"
            ))
        }
        guard number.count >= shortest else { return .waiting }
        guard number.count <= longest else {
            return .problem(String(localized: "That’s too long for a provider number.", comment: "kind:error · Provider number field"))
        }
        return .found(number)
    }
}

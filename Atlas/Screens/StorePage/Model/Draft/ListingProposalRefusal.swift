//
//  ListingProposalRefusal.swift
//  Atlas
//

import Foundation

/// Why an assistant's proposal was refused, worded so the assistant can act
/// on it. Proposals go through the same validation as a manual edit.
enum ListingProposalRefusal: Hashable, Sendable {
    case unknownLocale(String)
    /// An App Store locale the app doesn't have yet; the person adds it.
    case localeNotInListing(StoreLocale)
    /// The field can't change in this version now.
    case notEditable(ListingVersion)
    case overLimit(count: Int, limit: ListingTextLimit)
    case invalidURL
    /// It breaks App Review's metadata rules: pricing, other platforms…
    case guidelines([StoreTextGuidelineIssue])

    /// Why a field of `version` can't change. When the version itself can,
    /// the field is the app info's, which Apple has with another platform's
    /// version.
    static func lockReason(_ version: ListingVersion?) -> String {
        version?.lockReason ?? QueuedVersionPlaceholder.AppInfoWithApple().localizedDescription
    }

    var reason: String {
        switch self {
        case let .unknownLocale(code):
            String(localized: "“\(code)” isn’t an App Store locale.")
        case let .localeNotInListing(locale):
            String(localized: "\(locale.name) isn’t one of this app’s locales yet. Ask the person to add it in Atlas.")
        case let .notEditable(version):
            Self.lockReason(version)
        case let .overLimit(count, limit):
            String(localized: "Over the limit: \(count) of \(limit.maximum) \(limit.unit.name).")
        case .invalidURL:
            String(localized: "Not a full web address, like https://example.com.", comment: "kind:error")
        case let .guidelines(issues):
            issues.assistantReason
        }
    }
}

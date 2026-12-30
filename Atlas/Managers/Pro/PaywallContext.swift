//
//  PaywallContext.swift
//  Atlas
//

import Foundation

/// Why the paywall opened: the action that needed Pro, in the person's own
/// numbers, or the toolbar's Pro button (`menu`, no card). The card says
/// what was blocked and that the one-at-a-time way stays free.
enum PaywallContext: Hashable, Sendable {
    case acceptAllLanguages(suggestions: Int, languages: Int)
    case acceptAllPages(suggestions: Int, pages: Int)
    case translateAll(languages: Int)
    case autopilot
    case recommendedPrices(countries: Int)
    case retention
    case secondApp
    /// Add Another Key… in Free, with one account already saved.
    case secondAccount
    case template
    /// A template on a device Free's editor doesn't lay out: "iPhone Duo".
    case templateDevice(String)
    /// Make the Artwork… on an In-App Event.
    case eventArtwork
    /// Make the Picture… for a promoted purchase (board 110).
    case promotedPicture
    /// Test a Price… in Free (board 76, `pt-res-free`).
    case priceTest
    case menu

    /// The feature highlighted in the paywall's list.
    var feature: ProFeature? {
        switch self {
        case .acceptAllLanguages, .acceptAllPages, .translateAll: .acceptAll
        case .autopilot, .eventArtwork, .promotedPicture: .autopilot
        case .recommendedPrices, .priceTest: .recommendedPrices
        case .retention: .retention
        case .secondApp, .secondAccount: .multipleApps
        case .template, .templateDevice: .allTemplates
        case .menu: nil
        }
    }

    /// "Accept All Languages is part of Pro".
    var title: String? {
        switch self {
        case .acceptAllLanguages: String(localized: "Accept All Languages is part of Pro")
        case .acceptAllPages: String(localized: "Accept All Pages is part of Pro")
        case .translateAll: String(localized: "Translate All is part of Pro")
        case .autopilot: String(localized: "Autopilot is part of Pro")
        case .recommendedPrices: String(localized: "Suggested prices are part of Pro")
        case .retention: String(localized: "Retention is part of Pro")
        case .secondApp: String(localized: "More than one app is part of Pro")
        case .secondAccount: String(localized: "More than one account is part of Pro", comment: "kind:sheet-title")
        case .template: String(localized: "This template is part of Pro")
        case let .templateDevice(device): String(localized: "Templates on \(device) are part of Pro", comment: "kind:sheet-title")
        case .eventArtwork: String(localized: "Event artwork is part of Pro")
        case .promotedPicture: String(localized: "Purchase pictures are part of Pro", comment: "kind:sheet-title · Make the Picture… in Free")
        case .priceTest: String(localized: "Price tests are part of Pro", comment: "kind:sheet-title")
        case .menu: nil
        }
    }

    var detail: String? {
        switch self {
        case let .acceptAllLanguages(suggestions, languages):
            String(localized: "Accept \(suggestions) suggestions in \(languages) languages at once. One at a time stays free.")
        case let .acceptAllPages(suggestions, pages):
            String(localized: "Accept \(suggestions) suggestions on \(pages) pages at once. One at a time stays free.")
        case let .translateAll(languages):
            String(localized: "Translate what’s missing in \(languages) languages at once. One language at a time stays free.")
        case .autopilot:
            String(localized: "Screenshots, App Preview and header artwork in every language, made in the background. Editing yourself stays free.")
        case let .recommendedPrices(countries):
            String(localized: "Set \(countries) prices for local purchasing power at once, previewed per country. Your own prices stay free.")
        case .retention:
            String(localized: "Messages and offers for people who are about to cancel, in every language.")
        case .secondApp:
            String(localized: "All your apps and App Store Connect accounts in one window. Your first app, and its work, stays free.")
        case .secondAccount:
            String(
                localized: "Every App Store Connect account and its apps in one window. Your first account, and its work, stays free.",
                comment: "kind:sheet-body"
            )
        case .template, .templateDevice:
            String(localized: "All 14 templates for every device: Mac, iPad, iPhone Duo, Vision Pro, Apple Watch. 3 iPhone and iPad templates stay free.")
        case .eventArtwork:
            String(localized: "A matching event card and details image, in three concepts. Using your own files stays free.")
        case .promotedPicture:
            String(
                localized: "Three pictures drawn for the purchase, with no price in them. Using your own files stays free.",
                comment: "kind:sheet-body · Make the Picture… in Free"
            )
        case .priceTest:
            String(
                localized: "One region pays a different price for 28 days, compared with another. Setting prices yourself stays free.",
                comment: "kind:sheet-body"
            )
        case .menu: nil
        }
    }

    /// After buying, the button that finishes what they started: "Accept
    /// 32 Suggestions…".
    var continueTitle: String? {
        switch self {
        case let .acceptAllLanguages(suggestions, _), let .acceptAllPages(suggestions, _):
            String(localized: "Accept \(suggestions) Suggestions…")
        case .translateAll: String(localized: "Translate All…")
        case .autopilot: String(localized: "Start Autopilot…")
        case .recommendedPrices: String(localized: "Accept Suggested Prices")
        case .retention: String(localized: "Open Retention")
        case .secondApp: String(localized: "Open the App")
        case .secondAccount: String(localized: "Add the Key…", comment: "kind:button")
        case .template: String(localized: "Use the Template")
        case let .templateDevice(device): String(localized: "Show \(device)", comment: "kind:button")
        case .eventArtwork: String(localized: "Make the Artwork…")
        case .promotedPicture: MakePictureLabel.title
        case .priceTest: String(localized: "Test a Price…", comment: "kind:button")
        case .menu: nil
        }
    }
}

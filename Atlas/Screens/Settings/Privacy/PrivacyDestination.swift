//
//  PrivacyDestination.swift
//  Atlas
//

import Foundation

/// One line of Settings → Privacy & Data → "What leaves this Mac": who
/// gets something, and what. The list is the app's network code in words
/// (App Store Connect, the public App Store lookup and search, Apple's
/// image servers, Apple Ads, open.er-api.com, the store page's own links,
/// the local MCP server, the AI providers): a new request adds a line here.
enum PrivacyDestination: String, CaseIterable, Identifiable, Sendable {
    case appStoreConnect
    case appStore
    case appleAds
    case exchangeRates
    case storePageLinks
    case assistant
    case aiProvider
    case appleModel
    case developer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appStoreConnect: String(localized: "To App Store Connect", comment: "kind:label · What leaves this Mac")
        case .appStore: String(localized: "To the App Store", comment: "kind:label · What leaves this Mac")
        case .appleAds: String(localized: "To Apple Ads, if you connect it", comment: "kind:label · What leaves this Mac")
        case .exchangeRates: String(localized: "For exchange rates", comment: "kind:label · What leaves this Mac")
        case .storePageLinks: String(localized: "To your store page’s links", comment: "kind:label · What leaves this Mac")
        case .assistant: String(localized: "To your assistant, and the company behind it", comment: "kind:label · What leaves this Mac")
        case .aiProvider: String(localized: "To an AI provider, with an API key")
        case .appleModel: String(localized: "To Apple’s model and translation", comment: "kind:label · What leaves this Mac")
        case .developer: String(localized: "To Atlas’s developer")
        }
    }

    var detail: String {
        switch self {
        case .appStoreConnect:
            String(
                localized: "What you push, submit and reply, signed here with your key. Your apps, reviews and reports are read there.",
                comment: "kind:description · What leaves this Mac"
            )
        case .appStore:
            String(
                localized: "Your apps’ IDs, and each word you check with a country (itunes.apple.com). Images load from Apple’s servers.",
                comment: "kind:description · What leaves this Mac"
            )
        case .appleAds:
            String(
                localized: "Words, a country, a category, and your app’s and account’s numbers, for scores and ideas (api.ads.apple.com).",
                comment: "kind:description · What leaves this Mac"
            )
        case .exchangeRates:
            String(
                localized: "Atlas asks open.er-api.com for today’s rates. Nothing about you or your apps goes with it.",
                comment: "kind:description · What leaves this Mac"
            )
        case .storePageLinks:
            String(
                localized: "Atlas opens your support, marketing and privacy links to see that they work.",
                comment: "kind:description · What leaves this Mac"
            )
        case .assistant:
            String(
                localized: "Through a server on this Mac: texts, captures, prices, reports, reviews, your review contact. Never a key.",
                comment: "kind:description · What leaves this Mac"
            )
        case .aiProvider:
            String(
                localized: "The texts behind each suggestion, and the reviews, commits and changelog you allow. Your key signs in.",
                comment: "kind:description · What leaves this Mac"
            )
        case .appleModel:
            String(localized: "Nothing. Both run on this Mac.", comment: "kind:description · What leaves this Mac")
        case .developer:
            String(localized: "Nothing. Atlas has no analytics or crash reporting of its own.")
        }
    }
}

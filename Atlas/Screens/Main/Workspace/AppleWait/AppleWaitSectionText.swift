//
//  AppleWaitSectionText.swift
//  Atlas
//

import Foundation

/// What each section calls what it reads, in the sentences of a wait for
/// Apple (`AppleWaitText`). Whole sentences, so a language can order them
/// its own way.
struct AppleWaitSectionText {
    let section: AppWorkspaceSection

    /// "Reviews load at 15:10".
    func loads(at time: String) -> String {
        switch section {
        case .overview: String(localized: "The overview loads at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        case .storePage: String(localized: "The Store Page loads at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        case .screenshots: String(localized: "Screenshots load at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        case .productPages: String(localized: "Product pages load at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        case .inAppEvents: String(localized: "Events load at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        case .nominations: String(localized: "Nominations load at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        case .appInformation: String(localized: "App Information loads at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        case .subscriptionPricing: String(localized: "Prices load at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        case .reviews: String(localized: "Reviews load at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        case .analytics: String(localized: "Analytics loads at \(time)", comment: "kind:empty-state · a section waits for Apple before its first read; e.g. 15:10, or around 15:10")
        }
    }

    /// "Reading reviews from Apple…".
    var reading: String {
        switch section {
        case .overview: String(localized: "Reading the overview from Apple…", comment: "kind:loading")
        case .storePage: String(localized: "Reading the Store Page from Apple…", comment: "kind:loading")
        case .screenshots: String(localized: "Reading screenshots from Apple…", comment: "kind:loading")
        case .productPages: String(localized: "Reading product pages from Apple…", comment: "kind:loading")
        case .inAppEvents: String(localized: "Reading events from Apple…", comment: "kind:loading")
        case .nominations: String(localized: "Reading nominations from Apple…", comment: "kind:loading")
        case .appInformation: String(localized: "Reading App Information from Apple…", comment: "kind:loading")
        case .subscriptionPricing: String(localized: "Reading prices from Apple…", comment: "kind:loading")
        case .reviews: String(localized: "Reading reviews from Apple…", comment: "kind:loading")
        case .analytics: String(localized: "Reading Analytics from Apple…", comment: "kind:loading")
        }
    }

    /// What the section's grey rows say to VoiceOver: "Loading the reviews".
    var loading: String {
        switch section {
        case .overview: LoadingCopy.overview.spoken
        case .storePage: LoadingCopy.storePage.spoken
        case .screenshots: LoadingCopy.screenshots.spoken
        case .productPages: LoadingCopy.productPages(appName: "").spoken
        case .inAppEvents: LoadingCopy.events.spoken
        case .nominations: LoadingCopy.nominations.spoken
        case .appInformation: LoadingCopy.appInformation.spoken
        case .subscriptionPricing: LoadingCopy.prices.spoken
        case .reviews: LoadingCopy.reviews.spoken
        case .analytics: LoadingCopy.analytics(appName: "").spoken
        }
    }

    /// "… You can keep working: these reviews are from 14:32."
    func message(from time: String) -> String {
        switch section {
        case .overview:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: this overview is from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        case .storePage:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: these texts are from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        case .screenshots:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: these screenshots are from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        case .productPages:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: these pages are from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        case .inAppEvents:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: these events are from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        case .nominations:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: these nominations are from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        case .appInformation:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: this information is from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        case .subscriptionPricing:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: these prices are from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        case .reviews:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: these reviews are from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        case .analytics:
            String(
                localized: "This key used up its requests to Apple for the hour. You can keep working: these numbers are from \(time).",
                comment: "kind:banner · a section waits for Apple; when what it shows was read"
            )
        }
    }
}

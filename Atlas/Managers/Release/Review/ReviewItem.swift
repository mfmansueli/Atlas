//
//  ReviewItem.swift
//  Atlas
//

import Foundation

/// One thing ready (or almost) for App Review, as the Submit sheet's list
/// shows it: a purchase, new texts, a product page, an event… The version
/// has its own row. Pure values: `ReviewItemBuilder` makes them.
struct ReviewItem: Identifiable, Hashable, Sendable {
    /// What its pill says.
    enum Change: Hashable, Sendable {
        case new
        case newTexts
        case newPicture
        case newTextsAndPicture
        case productPage
        case event
        case pageTest
        case retentionMessage
        case artwork
        /// Put in the draft outside Atlas.
        case outside
    }

    /// The sheet's groups, in order.
    enum Group: Int, CaseIterable, Hashable, Sendable {
        case purchases
        case pagesAndEvents
    }

    /// Why it can't go yet, and its one fix.
    struct Problem: Hashable, Sendable {
        var text: String
        var fixTitle: String?
        var destination: SubmissionBlocker.Destination?
    }

    var kind: ReviewItemKind
    /// What it is outside its versions: the subscription's, page's or
    /// event's ID. A push can give it another version; it's still it.
    var ownerID: String
    /// What goes into the submission, in order.
    var parts: [ReviewItemPart]
    var name: String
    var change: Change
    /// "4 languages · 20 screenshots".
    var facts: String
    /// It only goes with a version of the app.
    var needsVersion = false
    /// Why it needs one: "Your first subscription goes with a new version."
    var needsVersionReason: String?
    var problem: Problem?
    /// Said under the facts without stopping it: "Apple rejected it last
    /// time. Check it’s fixed."
    var caution: String?
    /// Changes when the item does, so a refusal's words go once it's
    /// another item.
    var revision = ""

    var id: String { Self.id(kind, ownerID) }

    static func id(_ kind: ReviewItemKind, _ ownerID: String) -> String { "\(kind.rawValue).\(ownerID)" }

    var group: Group {
        switch kind {
        case .version, .subscriptionGroup, .subscription, .inAppPurchase, .retentionMessage: .purchases
        case .productPage, .event, .pageTest, .image, .video, .other: .pagesAndEvents
        }
    }

    /// The section it's edited in, on it when the section can open one.
    var home: SubmissionBlocker.Destination {
        switch kind {
        case .version, .other: .section(.storePage, nil)
        case .subscriptionGroup: .section(.storePage, .showInAppTexts)
        case .subscription where change == .new, .inAppPurchase where change == .new: .section(.subscriptionPricing, nil)
        case .subscription, .inAppPurchase: .section(.storePage, .showInAppTexts)
        case .retentionMessage: .section(.subscriptionPricing, .showRetention)
        case .productPage: .section(.productPages, .showProductPage(name: name))
        case .event: .section(.inAppEvents, .showInAppEvents(eventID: ownerID))
        case .pageTest: .section(.screenshots, .showPageTest)
        case .image, .video: .section(.screenshots, .showScreenshots)
        }
    }

    /// The neutral pill: "New", "New texts", "Product page"…
    var changeTitle: String {
        switch change {
        case .new: String(localized: "New", comment: "kind:badge · a purchase Apple hasn’t seen, in the Submit sheet")
        // Its line says the picture too.
        case .newTexts, .newTextsAndPicture: String(localized: "New texts", comment: "kind:badge · an approved purchase with other texts, in the Submit sheet")
        case .newPicture: String(localized: "New picture", comment: "kind:badge · an approved purchase with another picture, in the Submit sheet")
        case .productPage: String(localized: "Product page", comment: "kind:badge · a custom product page, in the Submit sheet")
        case .event: String(localized: "In-App Event", comment: "kind:badge · an event, in the Submit sheet")
        case .pageTest: String(localized: "Page test", comment: "kind:badge · a product page test, in the Submit sheet")
        case .retentionMessage: String(localized: "Retention message", comment: "kind:badge · a retention message, in the Submit sheet")
        case .artwork: String(localized: "Artwork", comment: "kind:badge · header and search artwork, in the Submit sheet")
        case .outside: String(localized: "Outside Atlas", comment: "kind:badge · put in the review outside Atlas, in the Submit sheet")
        }
    }
}

//
//  PromotedStatusText.swift
//  Atlas
//

import Foundation

/// What a promoted purchase's row says about where it stands: its pill and
/// the line under it (README-DS §24, "When"). A push only uploads a
/// picture, so nothing here says Apple is looking at one before it was
/// submitted.
struct PromotedStatusText: Hashable, Sendable {
    let status: PromotedPurchaseStatus
    /// The app decides who sees it (App Store Connect's "Visible to
    /// everyone" is off).
    var isHiddenByDefault = false

    var pill: (text: String, style: PillStyle) {
        switch status {
        case .leaving: (String(localized: "Leaves when you push", comment: "kind:pill · a promoted purchase that stops"), .accent)
        case .notPushed: (String(localized: "Not pushed", comment: "kind:pill · a promoted purchase"), .accent)
        case .rejected: (String(localized: "Rejected", comment: "kind:pill · a promoted purchase's picture"), .danger)
        case .needsPicture: (String(localized: "Needs a picture", comment: "kind:pill · a promoted purchase"), .warning)
        case .waitingForApp: (String(localized: "Waiting for the app", comment: "kind:pill · a promoted purchase"), .neutral)
        case .readyToSubmit: (String(localized: "Ready to submit", comment: "kind:pill · a promoted purchase's picture"), .accent)
        case .inReview: (String(localized: "In review", comment: "kind:pill · a promoted purchase's picture"), .accent)
        case .approved: (String(localized: "Approved", comment: "kind:pill · a promoted purchase's picture"), .ok)
        case .onAppStore: (String(localized: "On the App Store", comment: "kind:pill · a promoted purchase"), .ok)
        }
    }

    var note: String? {
        switch status {
        case .leaving:
            nil
        case .notPushed(replacesPicture: false):
            String(localized: "Push it, then submit it: Apple reviews the picture first.", comment: "kind:status · a promoted purchase")
        case .notPushed(replacesPicture: true):
            String(localized: "The new picture isn’t pushed. The current one stays until Apple approves it.", comment: "kind:status · a promoted purchase")
        case .rejected(keepsPicture: false):
            String(localized: "Apple rejected the picture.", comment: "kind:status · a promoted purchase")
        case .rejected(keepsPicture: true):
            String(localized: "Apple rejected the new picture. The one before it stays.", comment: "kind:status · a promoted purchase")
        case .needsPicture:
            String(localized: "People see it once it has a picture Apple approved.", comment: "kind:status · a promoted purchase")
        case .waitingForApp(pictureIsReady: false):
            String(localized: "Shows up when a build with the change is on the App Store.", comment: "kind:status · a promoted purchase")
        case .waitingForApp(pictureIsReady: true):
            String(localized: "Its picture is ready to submit. It also needs a build with the change.", comment: "kind:status · a promoted purchase")
        case .readyToSubmit(replacesPicture: false):
            String(localized: "The picture is in App Store Connect. Apple reviews it once you submit it.", comment: "kind:status · a promoted purchase")
        case .readyToSubmit(replacesPicture: true):
            String(
                localized: "Apple reviews the new picture once you submit it. The current one stays until then.",
                comment: "kind:status · a promoted purchase"
            )
        case .inReview(replacesPicture: false):
            String(localized: "Apple is looking at the picture. It shows up once it’s approved.", comment: "kind:status · a promoted purchase")
        case .inReview(replacesPicture: true):
            String(localized: "Apple is looking at the new picture. The current one stays until then.", comment: "kind:status · a promoted purchase")
        case .approved:
            String(localized: "Apple can take a day to show it.", comment: "kind:status · a promoted purchase")
        case .onAppStore:
            isHiddenByDefault
                ? String(localized: "Hidden until the app shows it to someone.", comment: "kind:status · a promoted purchase the app hides")
                : nil
        }
    }
}

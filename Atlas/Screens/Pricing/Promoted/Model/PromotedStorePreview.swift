//
//  PromotedStorePreview.swift
//  Atlas
//

import Foundation

/// What the App Store shows, or will: the app, then its promoted
/// purchases in order. Only what people can see is in it; before anything
/// is there, what's on its way, and says so.
struct PromotedStorePreview: Hashable, Sendable {
    struct Entry: Identifiable, Hashable, Sendable {
        var owner: PromotedPurchaseOwner
        var name: String
        var detail: String?
        var price: String?
        var picture: PromotedPictureSource

        var id: PromotedPurchaseOwner { owner }
    }

    enum Moment: Hashable, Sendable {
        /// On the App Store now, or once the push took some away.
        case now
        case onceApproved
        case onceBuilt
        /// Nothing is promoted: an example with one of the app's purchases.
        case example
        /// Everything promoted was rejected or has no picture.
        case nothing
    }

    var entries: [Entry] = []
    var moment = Moment.example

    func caption(appName: String) -> String {
        switch moment {
        case .now, .example:
            String(
                localized: "People buy here first. If they don’t have \(appName), it downloads.",
                comment: "kind:caption · under the App Store preview of promoted purchases"
            )
        case .onceApproved:
            String(localized: "How it will look once Apple approves the picture.", comment: "kind:caption · under the App Store preview")
        case .onceBuilt:
            String(localized: "How it will look once a build with the change is out.", comment: "kind:caption · under the App Store preview")
        case .nothing:
            String(localized: "Nothing shows until Apple approves a picture.", comment: "kind:caption · under the App Store preview")
        }
    }
}

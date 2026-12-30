//
//  PurchaseVersionHistory.swift
//  Atlas
//

import Foundation

/// A purchase's versions, read together: the one on the App Store, the one
/// that comes next, and what's new in it.
struct PurchaseVersionHistory: Hashable, Sendable {
    /// Newest first, without the replaced ones.
    let versions: [PurchaseVersion]

    init(_ versions: [PurchaseVersion]) {
        self.versions = versions.filter { $0.stage != .replaced }.sorted { $0.number > $1.number }
    }

    /// The one on the App Store.
    var live: PurchaseVersion? { versions.first { $0.stage == .approved } }

    /// The one after it: not sent, in review or rejected.
    var next: PurchaseVersion? {
        guard let newest = versions.first, newest.stage != .approved else { return nil }
        return newest
    }

    /// The picture people see now.
    var livePicture: PurchasePicture? { live?.picture }

    /// The next version's picture when it isn't the one on the App Store.
    var newPicture: PurchasePicture? {
        guard let picture = next?.picture else { return nil }
        if let livePicture, picture.isSame(as: livePicture) { return nil }
        return picture
    }

    /// The newest picture, on the App Store or not.
    var newestPicture: PurchasePicture? { newPicture ?? livePicture ?? versions.lazy.compactMap(\.picture).first }

    /// The languages whose texts differ from the App Store's.
    var newTextLocales: [String] {
        guard let next else { return [] }
        return next.texts.filter { live?.texts[$0.key] != $0.value }.keys.sorted()
    }
}

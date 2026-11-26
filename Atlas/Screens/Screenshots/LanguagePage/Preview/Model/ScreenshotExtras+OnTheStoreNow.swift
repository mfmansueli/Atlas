//
//  ScreenshotExtras+OnTheStoreNow.swift
//  Atlas
//

import Foundation

// Preview's Now (board 93A): the header and search artwork as the App
// Store shows them today, without what waits in Review & Push.
extension ScreenshotExtras {
    /// The set without the files waiting to go and the deletions marked, so
    /// the App Store preview draws only what's live. Files a push already
    /// put there stay: a moving header Atlas pushed still plays from this
    /// Mac.
    var onTheStoreNow: ScreenshotExtras {
        var now = self
        now.artwork.removeAll { waits($0) }
        now.artworkRemovals = nil
        return now
    }
}

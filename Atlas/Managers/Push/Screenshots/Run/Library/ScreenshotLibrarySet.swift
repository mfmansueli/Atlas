//
//  ScreenshotLibrarySet.swift
//  Atlas
//

import Foundation

/// What a push knows of a set in the App Asset Library beside its order:
/// the library has no sets, only images and where each one is placed.
struct ScreenshotLibrarySet: Hashable, Sendable {
    var localizationID: String
    /// Apple's placement groups for the device, from its reference data.
    var groups: [String]
    /// The group each placement on the page is in, by the placement's ID.
    var placements: [LiveScreenshot.ID: String] = [:]
    /// Images uploaded for the set, by the item they're for: a retry
    /// places one without sending it again.
    var images: [ScreenshotPlanItem.ID: ScreenshotPlacement] = [:]
    /// The same for the old set's screenshots that move, by their ID there.
    var movedImages: [LiveScreenshot.ID: ScreenshotPlacement] = [:]
    /// The set is still of the old type, with nothing in the library when
    /// the push started: every placement here is the push's own.
    var isMovingOldSet = false

    /// Whether `placement` shows an image this push uploaded.
    func isOwn(_ placement: AssetLibraryPlacement) -> Bool {
        guard let id = placement.assetID else { return false }
        return images.values.contains { $0.imageID == id } || movedImages.values.contains { $0.imageID == id }
    }
}

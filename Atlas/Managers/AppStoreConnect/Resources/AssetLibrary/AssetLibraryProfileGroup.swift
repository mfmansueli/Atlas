//
//  AssetLibraryProfileGroup.swift
//  Atlas
//

import Foundation

/// One of the reference data's `placementProfileGroups`: a placement group
/// and the devices it's for. Groups are named by Apple at runtime, never
/// here; what's stable is the display class.
struct AssetLibraryProfileGroup: Hashable, Sendable {
    /// `placementProfileGroupId`, as a placement names it.
    var id: String
    /// `IPHONE_APP_STORE`, `IMESSAGE_APP_STORE`, …
    var platform: String?
    /// `IPHONE_DUO`, `IPAD_13_DISPLAY`, …
    var displayClass: String?
}

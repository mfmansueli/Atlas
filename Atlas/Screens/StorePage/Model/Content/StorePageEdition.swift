//
//  StorePageEdition.swift
//  Atlas
//

import Foundation

/// One tab of the Store Page: a version's texts as App Store Connect has
/// them, and the same with this Mac's changes on top. The live version and
/// the next one are both kept, so switching tabs reads nothing.
struct StorePageEdition: Hashable, Sendable {
    let tab: StoreVersionTab
    /// App Store Connect's values and IDs; for a version it doesn't have
    /// yet, the live version's values under placeholder IDs.
    var content: StorePageContent
    /// What the editor shows.
    var listing: StoreListing
    /// The version its changes wait for, while only this Mac has it.
    var queued: QueuedAppVersion?
}

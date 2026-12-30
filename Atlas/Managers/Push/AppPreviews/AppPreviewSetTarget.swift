//
//  AppPreviewSetTarget.swift
//  Atlas
//

import Foundation

/// A set of App Previews as a push finds it: the change as it is for that
/// set, what of it is already there from a push that stopped, and what goes.
struct AppPreviewSetTarget: Hashable, Sendable {
    /// The change with the IDs this set uses (`carried(onto:)`).
    var content: AppPreviewSetPush.Content
    /// The videos an earlier push sent, by place.
    var sent: [Int: String]
    /// The App Previews in the set that aren't this change's videos, in
    /// order.
    var live: [String]
    /// What goes of `live`, after the uploads.
    var deletedIDs: [String]
    /// Reservations of an earlier push that never got their video.
    var leftoverIDs: [String]

    /// Nil when `files` isn't the set the change was made for. `isCopying`:
    /// App Store Connect may still be copying the set from the version
    /// before, so one that's missing isn't taken for deleted.
    init?(_ content: AppPreviewSetPush.Content, videos: [Int: MediaSetUpload], in files: [MediaSetFile], isCopying: Bool = false) {
        let known = content.knownIDs
        let isLeftover = { (file: MediaSetFile) in !known.contains(file.id) && videos.values.contains(where: file.isLeftover) }
        let whole = files.filter { !isLeftover($0) }
        var rest = whole
        let sent = ProductPageMedia.takeSent(videos.mapValues(\.checksum), from: &rest, except: known)
        let canBeDeleted = !isCopying || !sent.isEmpty
        if let carried = content.carried(onto: rest.map(AppPreviewSetPush.Original.init), canBeDeleted: canBeDeleted) {
            self.content = carried
            self.sent = sent
        } else if !sent.isEmpty, let carried = content.carried(onto: whole.map(AppPreviewSetPush.Original.init), canBeDeleted: !isCopying) {
            // The same video as one the version before had: nothing was sent.
            self.content = carried
            self.sent = [:]
            rest = whole
        } else {
            return nil
        }
        live = rest.map(\.id)
        deletedIDs = self.content.deletedIDs.filter(live.contains)
        leftoverIDs = files.filter(isLeftover).map(\.id)
    }
}

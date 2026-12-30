//
//  MediaPushResult.swift
//  Atlas
//

import Foundation

/// How the push of a set's files, or of an event's art, ended: everything
/// is in App Store Connect, and Apple may still be processing some of it.
struct MediaPushResult: Hashable, Sendable {
    /// The set's ID, or the event's image or video.
    var id: String
    /// Apple has the files and hadn't finished with one when the push
    /// stopped looking. A video can take up to 24 hours: it counts as
    /// pushed.
    var isProcessing = false

    /// What the row says after it's done, when Apple isn't.
    func note(isVideo: Bool) -> String? {
        guard isProcessing else { return nil }
        return isVideo
            ? String(localized: "Apple is processing it. A video can take up to 24 hours.", comment: "kind:status · Review & Push, a pushed video")
            : String(localized: "Apple is processing it.", comment: "kind:status · Review & Push, a pushed image")
    }
}

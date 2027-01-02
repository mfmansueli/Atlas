//
//  DeviceSpec+Pieces.swift
//  Atlas
//

import Foundation

// Which pieces a device's set has (boards 115 and 117, README-DS §30 and
// §32). They're a column of the table the sizes are in, so a page, the
// Autopilot bar and an import ask it, never "is this an iPhone?".
extension DeviceSpec {
    /// What a device's set has besides its screenshots.
    struct Pieces: Hashable, Sendable {
        /// The product page's header and the search artwork show on the
        /// device: iOS 27 and iPadOS 27, iPhone Duo with them.
        let hasHeaderAndSearch: Bool
        /// App Previews can be added to its set. iPhone Duo's aren't made
        /// or added in Atlas yet.
        let takesAppPreviews: Bool
        /// Autopilot can record its App Preview: in Simulator, as iPhone and
        /// iPad.
        let recordsAppPreview: Bool
        /// The template writes a caption on its screenshots, so an assistant
        /// can suggest one on the page.
        let showsCaptions: Bool
        /// What an import does with its captures.
        let captures: CaptureUse
    }

    /// What becomes of a picture of the app running on a device.
    enum CaptureUse: Hashable, Sendable {
        /// Matched to languages and slots in the captures editor, then drawn
        /// by the template.
        case matched
        /// It's the finished screenshot already (Apple Watch).
        case finished
        /// Atlas puts it in a window and writes its caption on top (Apple
        /// Vision Pro).
        case framed
    }
}

//
//  LiveAppPreviewSet+Originals.swift
//  Atlas
//

import Foundation

extension LiveAppPreviewSet {
    /// Its App Previews as a change made by hand remembers them.
    var originals: [AppPreviewSetPush.Original] {
        (previews ?? []).map { AppPreviewSetPush.Original(id: $0.id, fileName: $0.fileName) }
    }
}

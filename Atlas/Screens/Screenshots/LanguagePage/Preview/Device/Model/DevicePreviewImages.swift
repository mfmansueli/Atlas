//
//  DevicePreviewImages.swift
//  Atlas
//

import CoreGraphics
import Foundation
import Observation

/// The images of the page Preview draws, loaded once for both pages (Now
/// and After the Push) and for the watch's list beside it.
@MainActor
@Observable
final class DevicePreviewImages {
    private(set) var images: [CellImageSource: CGImage] = [:]
    /// The ones that couldn't be read: a still tile, not a spinner.
    private(set) var unavailable: Set<CellImageSource> = []

    func load(_ sources: [CellImageSource], with image: (CellImageSource) async -> CGImage?) async {
        for source in sources where images[source] == nil {
            guard !Task.isCancelled else { return }
            if let image = await image(source) {
                images[source] = image
                unavailable.remove(source)
            } else if !Task.isCancelled {
                unavailable.insert(source)
            }
        }
    }
}

//
//  DevicePageShot.swift
//  Atlas
//

import Foundation

/// One screenshot of the page Preview draws: where its image comes from,
/// and whether it waits in Review & Push.
struct DevicePageShot: Identifiable, Hashable, Sendable {
    /// Its place on the page, from 1.
    let position: Int
    let image: CellImageSource
    /// Not pushed yet: it has the accent's edge.
    var isNew = false

    var id: Int { position }

    /// "Screenshot 1 of 5" or "Screenshot 1 of 5, not pushed".
    func accessibilityText(of count: Int) -> String {
        isNew
            ? String(localized: "Screenshot \(position) of \(count), not pushed", comment: "kind:accessibility-label")
            : String(localized: "Screenshot \(position) of \(count)", comment: "kind:accessibility-label")
    }
}

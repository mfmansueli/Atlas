//
//  BuildIcon.swift
//  Atlas
//

import Foundation

/// An icon inside a build that a page test can show.
struct BuildIcon: Hashable, Sendable, Identifiable {
    /// Its name in the app's asset catalog, e.g. "AppIcon-Warm".
    var name: String
    /// Where Apple serves it, its size left open.
    var urlTemplate: String?

    var id: String { name }

    func url(side: Int) -> URL? { Self.url(urlTemplate, side: side) }

    /// The image at `template`, `side` pixels square.
    static func url(_ template: String?, side: Int) -> URL? {
        BuildIconAssetAttributes.IconAsset(templateUrl: template).url(side: side)
    }
}

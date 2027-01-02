//
//  PageTestIcon.swift
//  Atlas
//

import Foundation

/// The icon a version of the page shows: one the app's build already has,
/// or an image chosen on this Mac that isn't in the app yet. Apple only
/// takes the first.
struct PageTestIcon: Codable, Hashable, Sendable {
    /// Its name in the app's asset catalog, e.g. "AppIcon-Warm".
    var name: String
    /// The chosen image, kept by Atlas; nil for an icon of the build.
    var filePath: String?
}

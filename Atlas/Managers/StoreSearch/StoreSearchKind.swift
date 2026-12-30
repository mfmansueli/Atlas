//
//  StoreSearchKind.swift
//  Atlas
//

import Foundation

/// Which apps a word is looked up among, as Apple's public search names
/// them (`entity`): a Mac app's words among Mac apps, any other's among
/// iPhone apps. Apple lists none for Apple TV or Apple Vision Pro.
enum StoreSearchKind: String, Codable, Sendable {
    case iPhone = "software"
    case mac = "desktopSoftware"

    /// From App Store Connect's platform, e.g. `IOS`.
    init(platform: String?) {
        self = platform == "MAC_OS" ? .mac : .iPhone
    }
}

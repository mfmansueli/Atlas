//
//  BuildBundlesDocument.swift
//  Atlas
//

import Foundation

/// `GET /v1/builds/{id}?include=buildBundles`: what a build holds, one
/// bundle per app in it. Apple's types are `APP`, `APP_CLIP` and
/// `WATCH_APP`.
struct BuildBundlesDocument: Decodable, Sendable {
    struct Attributes: Decodable, Sendable {
        var bundleType: String?
    }

    struct Included: Decodable, Sendable {
        var type: String
        var attributes: Attributes?
    }

    /// The most bundles App Store Connect includes. The list can't be
    /// paged, so a full one may leave some out.
    static let limit = 50

    var included: [Included]?

    /// A watch app and no other app, in a list that's whole and typed.
    var isWatchOnly: Bool {
        let types = (included ?? []).filter { $0.type == "buildBundles" }.map(\.attributes?.bundleType)
        guard !types.isEmpty, types.count < Self.limit else { return false }
        return types.allSatisfy { $0 == "WATCH_APP" }
    }
}

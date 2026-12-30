//
//  AppTagAttributes.swift
//  Atlas
//

import Foundation

/// An `appTags` resource: a label Apple gave the app.
struct AppTagAttributes: Decodable, Hashable, Sendable {
    var name: String?
    var visibleInAppStore: Bool?
}

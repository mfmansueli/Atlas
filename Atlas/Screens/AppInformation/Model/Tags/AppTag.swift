//
//  AppTag.swift
//  Atlas
//

import Foundation

/// One of the labels Apple makes for an app from its English (U.S.) texts
/// and may show in the U.S. App Store. Only whether it shows can change.
struct AppTag: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    var isShown: Bool
}

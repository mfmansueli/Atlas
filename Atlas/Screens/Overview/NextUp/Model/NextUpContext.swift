//
//  NextUpContext.swift
//  Atlas
//

import Foundation

/// What every source may need about the app it's read for.
struct NextUpContext: Hashable, Sendable {
    var appID: StoreApp.ID
    var appName: String
    /// The App Store page's primary language code, e.g. "en-US".
    var primaryLocale: String?
    var now: Date
}

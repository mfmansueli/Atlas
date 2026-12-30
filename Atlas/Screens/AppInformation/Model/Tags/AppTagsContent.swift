//
//  AppTagsContent.swift
//  Atlas
//

import Foundation

/// App Tags as App Store Connect has them, with the texts the preview draws
/// them under.
struct AppTagsContent: Hashable, Sendable {
    /// Every tag, in Apple's order.
    var tags: [AppTag]
    /// The app's name and subtitle in English (U.S.); nil when they
    /// couldn't be read or the app has none in that language.
    var storeName: String?
    var subtitle: String?
}

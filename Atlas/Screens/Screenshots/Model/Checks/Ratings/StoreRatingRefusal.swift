//
//  StoreRatingRefusal.swift
//  Atlas
//

import Foundation

/// itunes.apple.com answered with an error instead of a rating or the apps
/// for a word.
struct StoreRatingRefusal: Error, Hashable {
    var statusCode: Int

    /// 403 (what Apple sends past its limit) or 429: too many in a minute.
    var isTooMany: Bool { statusCode == 403 || statusCode == 429 }
}

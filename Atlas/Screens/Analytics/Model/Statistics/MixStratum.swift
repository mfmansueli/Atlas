//
//  MixStratum.swift
//  Atlas
//

import Foundation

/// One part of a mix compared at the reference's own rate: a source's
/// downloads of impressions in a territory, and the same source's
/// downloads of impressions elsewhere (or before).
struct MixStratum: Hashable, Sendable {
    var count: Int
    var total: Int
    var referenceCount: Int
    var referenceTotal: Int
}

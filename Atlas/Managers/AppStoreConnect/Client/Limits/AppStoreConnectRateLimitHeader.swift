//
//  AppStoreConnectRateLimitHeader.swift
//  Atlas
//

import Foundation

/// The numbers in the `X-Rate-Limit` header, by name:
/// `user-hour-lim:3600;user-hour-rem:3562;user-minute-lim:150;user-minute-rem:121;`.
/// Each answer carries the counts its request went against.
struct AppStoreConnectRateLimitHeader: Hashable, Sendable {
    static let name = "X-Rate-Limit"

    var hourLimit: Int?
    var hourRemaining: Int?
    /// App information's requests only.
    var minuteLimit: Int?
    var minuteRemaining: Int?

    /// Whatever can't be read is left out.
    init(_ header: String?) {
        var values: [String: Int] = [:]
        for pair in (header ?? "").split(separator: ";") {
            let parts = pair.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2, let value = Int(parts[1]) { values[parts[0]] = value }
        }
        hourLimit = values["user-hour-lim"]
        hourRemaining = values["user-hour-rem"]
        minuteLimit = values["user-minute-lim"]
        minuteRemaining = values["user-minute-rem"]
    }
}

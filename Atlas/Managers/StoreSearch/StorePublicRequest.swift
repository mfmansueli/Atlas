//
//  StorePublicRequest.swift
//  Atlas
//

import Foundation

/// One request to the App Store's public pages at itunes.apple.com: the
/// lookup (ratings) and the search (words) alike. No account and no key
/// goes with it. Whoever asks takes a turn in `StoreRatingPace.shared`
/// first, which counts both.
enum StorePublicRequest {
    /// The answer's body; throws `StoreRatingRefusal` when Apple answers
    /// with an error.
    static func data(from url: URL) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(from: url)
        if let status = (response as? HTTPURLResponse)?.statusCode, !(200..<300).contains(status) { throw StoreRatingRefusal(statusCode: status) }
        return data
    }
}

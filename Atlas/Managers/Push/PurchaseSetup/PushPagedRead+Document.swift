//
//  PushPagedRead+Document.swift
//  Atlas
//

import Foundation

extension PushPagedRead {
    /// Every page of a pricing list as one document.
    @MainActor
    static func document<Attributes>(
        at path: String, via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void = { _ in }
    ) async throws -> PricingAPIDocument<Attributes> {
        var next: String? = path
        var merged = PricingAPIDocument<Attributes>(data: [], included: [])
        while let page = next {
            let response = try await transport.fetch(page)
            note(response.rateLimit)
            guard let document = try? JSONDecoder().decode(PricingAPIDocument<Attributes>.self, from: response.data) else {
                throw AppStoreConnectError.unexpectedPayload
            }
            merged.data += document.data
            merged.included = (merged.included ?? []) + (document.included ?? [])
            next = document.links?.next?.absoluteString
        }
        return merged
    }

    /// "39.99", as App Store Connect writes a price.
    static func decimal(_ text: String) -> Decimal? {
        Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }
}

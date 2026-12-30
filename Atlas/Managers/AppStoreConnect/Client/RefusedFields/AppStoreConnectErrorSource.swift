//
//  AppStoreConnectErrorSource.swift
//  Atlas
//

import Foundation

/// Where in a request an error is, as App Store Connect points to it
/// ("Pinpointing the Location of Errors"): `pointer` into the body
/// ("/data/attributes/contactPhone") or the query `parameter`
/// ("filter[vendorNumber]"). The pointer may name something the request
/// should have had.
struct AppStoreConnectErrorSource: Decodable, Hashable, Sendable {
    var pointer: String?
    var parameter: String?

    /// The name of the attribute, relationship or parameter; nil when it
    /// points at the whole resource ("/data") or a place without a name.
    var field: String? {
        if let pointer { return Self.field(atPointer: pointer) }
        guard let parameter else { return nil }
        // "filter[vendorNumber]" is about vendorNumber.
        let inside = parameter.split(separator: "[").last.map { $0.prefix { $0 != "]" } }
        return inside.map(String.init).flatMap { $0.isEmpty ? nil : $0 }
    }

    /// As Apple wrote it, for Details.
    var text: String? {
        pointer ?? parameter
    }

    private static func field(atPointer pointer: String) -> String? {
        let parts = pointer.split(separator: "/").map(String.init)
        guard let kind = parts.lastIndex(where: { $0 == "attributes" || $0 == "relationships" }), parts.indices.contains(kind + 1) else { return nil }
        return parts[kind + 1]
    }
}

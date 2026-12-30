//
//  ReviewAPIDocument.swift
//  Atlas
//

import Foundation

/// A list of `ReviewAPIResource` with what it includes.
struct ReviewAPIDocument: Decodable, Sendable {
    var data: [ReviewAPIResource]
    var included: [ReviewAPIResource]?
    var links: AppStoreConnectPageLinks?

    /// What `resource`'s `name` relationship points at, among the included.
    func included(_ name: String, of resource: ReviewAPIResource) -> [ReviewAPIResource] {
        let wanted = Set(resource.related(name))
        guard !wanted.isEmpty else { return [] }
        return (included ?? []).filter { wanted.contains($0.identifier) }
    }
}

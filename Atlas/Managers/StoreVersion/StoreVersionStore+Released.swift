//
//  StoreVersionStore+Released.swift
//  Atlas
//

import Foundation

extension StoreVersionStore {
    /// The versions people have, for what compares versions.
    func released(for appID: StoreApp.ID) -> ReleasedVersions {
        let contexts = contexts(for: appID)
        return ReleasedVersions(live: Set(contexts.compactMap(\.liveNumber)), next: Set(contexts.compactMap { $0.next.apple?.versionString }))
    }
}

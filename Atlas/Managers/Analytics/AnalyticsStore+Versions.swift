//
//  AnalyticsStore+Versions.swift
//  Atlas
//

import Foundation

extension AnalyticsStore {
    /// Compares only versions people have, as every page's versions say
    /// (`StoreVersionStore`).
    func follow(_ versions: StoreVersionStore) {
        releasedVersions = { [weak versions] in versions?.released(for: $0) ?? ReleasedVersions() }
    }
}

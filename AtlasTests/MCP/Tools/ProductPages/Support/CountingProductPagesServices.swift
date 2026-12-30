//
//  CountingProductPagesServices.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Product Pages' services that answer with one snapshot and count the
/// reads, to tell a kept read from one of App Store Connect.
@MainActor
final class CountingProductPagesServices: ProductPagesServices {
    var snapshot: ProductPagesSnapshot
    private(set) var reads = 0

    init(_ snapshot: ProductPagesSnapshot) {
        self.snapshot = snapshot
    }

    func pages(for _: StoreApp) async throws -> ProductPagesSnapshot {
        reads += 1
        return snapshot
    }
}

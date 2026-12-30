//
//  FakePromotedServices.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// `PromotedPurchasesServices` with what a test gives it.
@MainActor
final class FakePromotedServices: PromotedPurchasesServices {
    var answer: Result<PromotedPurchasesContent, AppStoreConnectError>
    var otherVersions: [String: [PurchaseVersion]]
    private(set) var reads = 0

    init(_ content: PromotedPurchasesContent = PromotedPurchasesContent(), otherVersions: [String: [PurchaseVersion]] = [:]) {
        answer = .success(content)
        self.otherVersions = otherVersions
    }

    func content(for _: StoreApp) async throws -> PromotedPurchasesContent {
        reads += 1
        return try answer.get()
    }

    func versions(of owners: [PromotedPurchaseOwner]) async throws -> [String: [PurchaseVersion]] {
        let keys = Set(owners.map(\.key))
        return try answer.get().versions.merging(otherVersions) { own, _ in own }.filter { keys.contains($0.key) }
    }
}

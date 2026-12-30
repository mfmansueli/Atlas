//
//  FakeProductPagesServices.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
@testable import Atlas

/// Canned pages for the Custom Product Pages tests.
@MainActor
final class FakeProductPagesServices: ProductPagesServices {
    var snapshot = SampleProductPagesData.snapshot
    var readError: AppStoreConnectError?
    private(set) var reads = 0

    func pages(for _: StoreApp) async throws -> ProductPagesSnapshot {
        reads += 1
        if let readError { throw readError }
        return snapshot
    }

    func screenshotImage(_: LiveScreenshot, pixelWidth _: Int) async -> CGImage? { nil }

    /// Private diary as if its creation was pushed: in App Store Connect,
    /// its first version in `state`.
    func pushPrivateDiary(_ state: ProductPageState) {
        snapshot.pages.append(SampleProductPagesData.pushedPrivateDiary(state))
    }
}

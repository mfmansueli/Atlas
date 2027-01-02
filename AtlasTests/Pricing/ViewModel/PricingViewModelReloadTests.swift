//
//  PricingViewModelReloadTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Read again, the prices stay until the new ones come: that can take a
/// while when Apple asks for fewer requests (README-DS §35).
@MainActor
@Suite("PricingViewModel reload")
struct PricingViewModelReloadTests {
    @Test func thePricesStayWhileTheyreReadAgain() async {
        let services = HoldingPricingServices()
        let modes = PricingModeStore(defaults: nil, modes: [PricingModelFixtures.appID: .showSuggestions])
        let model = PricingViewModel(
            app: PricingModelFixtures.app, services: services, queue: ChangeQueue(), modes: modes, commission: PricingModelFixtures.commission
        )
        await model.load()
        #expect(model.catalog != nil)

        services.isHeld = true
        let reload = Task { await model.reload() }
        #expect(await ScreenshotsTestWaiting.until { services.catalogReads == 2 })
        #expect(model.catalog != nil)
        services.isHeld = false
        await reload.value
        #expect(model.catalog != nil)
    }
}
#endif

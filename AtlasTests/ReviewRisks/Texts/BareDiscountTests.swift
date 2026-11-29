//
//  BareDiscountTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "−N%" is a discount only beside a sale or price word; a sum ("400 - 5%
/// loss") isn't one, and a bare "−20%" is only worth a look.
@Suite("Store texts · −N% as a discount")
struct BareDiscountTests {
    private typealias Fixture = ReviewRiskTextFixtures

    private func pricing(_ text: String) -> Bool {
        StoreTextGuidelineCheck.issues(in: text, for: .description).contains { $0.kind == .pricing }
    }

    @Test(arguments: ["Sale −50% this week", "Black Friday: -30%", "−50% on Premium", "Now −40% off", "Angebot −20 %"])
    func aMinusPercentBesideASaleWordIsPricing(_ text: String) {
        #expect(pricing(text), "\(text)")
    }

    @Test(arguments: ["400 - 5% loss after a year", "Battery use −5% in 1.3", "Lost 12 - 3 % in a week", "Score 80–20%"])
    func aSumOrAChangeIsntPricing(_ text: String) {
        #expect(!pricing(text), "\(text)")
    }

    @Test func aBareMinusPercentIsACheckNeverLikely() throws {
        let found = Fixture.risks(StoreTextsCheck().run(Fixture.facts([Fixture.listing(.description, "Battery use −5% in 1.3.")])))
        let risk = try #require(found.first)
        #expect(found.count == 1)
        #expect(risk.id == "storeTexts:storeListing.description.en-US.pricing.bareDiscount")
        #expect(risk.level == .check)
        #expect(risk.howSure == .notVerySure)
        #expect(risk.evidence.first?.excerpt.contains("−5%") == true)
    }

    @Test func aSumIsNoRiskAtAll() {
        #expect(Fixture.risks(StoreTextsCheck().run(Fixture.facts([Fixture.listing(.description, "400 - 5% loss after a year.")]))).isEmpty)
    }

    @Test func aTextThatAlreadyNamesAPriceGetsOneRisk() {
        let found = Fixture.risks(StoreTextsCheck().run(Fixture.facts([Fixture.listing(.description, "Now $4.99, battery −5%.")])))
        #expect(found.map(\.id) == ["storeTexts:storeListing.description.en-US.pricing"])
    }
}

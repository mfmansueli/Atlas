//
//  WaysToPayAmountTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A price as people type it, in any of the App Store's currencies.
@Suite("Ways to Pay · typed prices")
struct WaysToPayAmountTests {
    @Test(arguments: [
        ("3.99", "USD", "3.99"), ("3,99 €", "EUR", "3.99"), ("R$ 12,90", "BRL", "12.90"), ("1.234,50", "EUR", "1234.50"),
        ("$1,234", "USD", "1234"), ("4", "USD", "4"), (".99", "USD", "0.99"), ("4.", "USD", "4"), ("¥5,800", "JPY", "5800"), ("5.800", "JPY", "5800"),
    ])
    func isRead(text: String, currency: String, price: String) {
        #expect(WaysToPayAmount.price(from: text, currency: .forCurrency(currency)) == PricingFixtures.money(price))
    }

    @Test(arguments: ["", "€", "abc", "—"])
    func withoutANumberItIsNoPrice(text: String) {
        #expect(WaysToPayAmount.price(from: text, currency: .forCurrency("EUR")) == nil)
    }

    /// What Atlas writes reads back as the same price.
    @Test(arguments: ["USD", "EUR", "BRL", "JPY", "CHF", "INR"])
    func whatAtlasWritesReadsBack(code: String) {
        let currency = CurrencyFormat.forCurrency(code)
        let price = currency.decimals == 0 ? Decimal(5800) : PricingFixtures.money("1299.90")
        #expect(WaysToPayAmount.price(from: currency.format(price), currency: currency) == price)
    }
}

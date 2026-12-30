//
//  ProviderNumberReadingTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The provider number, from a whole campaign link or only the number.
@Suite("Campaign links · the provider number")
struct ProviderNumberReadingTests {
    @Test(arguments: [
        "118834", "  118834 ", "https://apps.apple.com/app/apple-store/id6478?pt=118834&ct=test&mt=8", "https://apps.apple.com/app/apple-store/id1?mt=8&pt=118834",
        "pt=118834&ct=test",
    ])
    func itReadsALinkOrTheNumber(text: String) {
        #expect(ProviderNumberReading.read(text) == .found("118834"))
    }

    @Test func tooLittleSaysNothingYet() {
        #expect(ProviderNumberReading.read("") == .waiting)
        #expect(ProviderNumberReading.read("11") == .waiting)
    }

    @Test(arguments: ["https://apps.apple.com/app/id6478", "https://apps.apple.com/app/id6478?ct=test&mt=8", "Northpier", "https://example.com/?a=1", "1234567890123"])
    func whatIsntOneSaysWhy(text: String) {
        let reading = ProviderNumberReading.read(text)
        #expect(reading.number == nil)
        #expect(reading != .waiting)
    }

    @Test func otherNumbersFromAppStoreConnectAreCaught() {
        #expect(ProviderNumberReading.read("0450000001", appIDs: ["0450000001"]).number == nil)
        #expect(ProviderNumberReading.read("85012345", vendorNumber: "85012345").number == nil)
        #expect(ProviderNumberReading.read("85012345").number == "85012345")
    }
}

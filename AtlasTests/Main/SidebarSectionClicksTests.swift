//
//  SidebarSectionClicksTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// A click on the section already showing goes back to its list; the click
/// that opened it doesn't.
@Suite("Sidebar section clicks")
struct SidebarSectionClicksTests {
    @Test func theClickThatOpensASectionIsntAgain() {
        var clicks = SidebarSectionClicks()
        clicks.didOpen(.subscriptionPricing, withMouse: true)
        let opening = clicks.isAgain(.subscriptionPricing, showing: .subscriptionPricing)
        let second = clicks.isAgain(.subscriptionPricing, showing: .subscriptionPricing)
        #expect(!opening)
        #expect(second)
    }

    @Test func aSectionOpenedFromTheKeyboardIsAgainOnItsFirstClick() {
        var clicks = SidebarSectionClicks()
        clicks.didOpen(.subscriptionPricing, withMouse: false)
        let first = clicks.isAgain(.subscriptionPricing, showing: .subscriptionPricing)
        #expect(first)
    }

    @Test func aClickOnAnotherSectionIsNeverAgain() {
        var clicks = SidebarSectionClicks()
        let other = clicks.isAgain(.storePage, showing: .subscriptionPricing)
        #expect(!other)
    }
}

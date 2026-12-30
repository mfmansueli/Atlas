//
//  AppLinksTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The addresses from `Config/Atlas-Info.plist`: without them Contact
/// Support… has no recipient and the paywall no privacy policy (App Review
/// guideline 3.1.2).
@MainActor
struct AppLinksTests {
    @Test func supportHasAnAddress() throws {
        let email = try #require(HelpSupport.supportEmail)
        #expect(email.contains("@"))
    }

    @Test func paywallHasThePrivacyPolicyAndTheTerms() throws {
        let privacy = try #require(ProLinks.privacyPolicy)
        #expect(privacy.scheme == "https")
        #expect(privacy.path() == "/atlas/privacy")
        #expect(ProLinks.termsOfUse?.scheme == "https")
    }

    /// Settings → Privacy & Data and Help link both.
    @Test func theSupportPageHasAnAddress() throws {
        let support = try #require(HelpSupport.supportPage)
        #expect(support.scheme == "https")
        #expect(support.path() == "/atlas/support")
    }
}

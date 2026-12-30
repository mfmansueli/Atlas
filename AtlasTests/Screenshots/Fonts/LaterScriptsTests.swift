//
//  LaterScriptsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// India's scripts the App Store took later: each has a font on every Mac,
/// and a template saved before draws them without changing.
@Suite("Later scripts")
struct LaterScriptsTests {
    @Test(arguments: ScreenshotScript.addedLater)
    func aSystemFontDrawsEachScript(script: ScreenshotScript) throws {
        let font = try #require(TemplateFonts.laterFallbacks[script])
        #expect(ScreenshotFontCatalog.standard.covers(font, script.sampleText), "\(font)")
        #expect(ScreenshotFontCatalog.knownFonts.contains(font))
        #expect(!script.isRightToLeft)
        #expect(!script.breaksBetweenCharacters)
    }

    @Test func aTemplateSavedBeforeStillHasAFontForThem() {
        let fonts = TemplateFonts(display: "Anton", fallback: [.thai: "Thonburi"])
        #expect(fonts.fallback(for: .tamil) == "Tamil Sangam MN")
        #expect(fonts.fallback(for: .thai) == "Thonburi")
        #expect(fonts.fallback(for: .japanese) == nil)
        #expect(fonts.fallback.count == 1)
    }

    @Test func aFontPickedForOneWins() {
        let fonts = TemplateFonts(display: "Anton", fallback: [.telugu: "Telugu Sangam MN"])
        #expect(fonts.fallback(for: .telugu) == "Telugu Sangam MN")
    }

    @Test func urduUsesTheArabicFontAndMarathiTheDevanagariOne() throws {
        let urdu = try #require(StoreLocaleCatalog.locale(code: "ur-PK"))
        let marathi = try #require(StoreLocaleCatalog.locale(code: "mr-IN"))
        #expect(ScreenshotScript(locale: urdu) == .arabic)
        #expect(ScreenshotScript(locale: marathi) == .devanagari)
        #expect(ScreenshotFontCatalog.standard.covers("SF Arabic", "ٹڈڑںےہگچپژ"))
        #expect(ScreenshotFontCatalog.standard.covers("Kohinoor Devanagari", "अआळऱ"))
    }
}

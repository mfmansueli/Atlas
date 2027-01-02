//
//  TemplateStarterLandscapeTests.swift
//  Atlas
//

import Testing
@testable import Atlas

/// Which gallery templates work on a landscape screen, and what they're
/// called there (README-DS §34).
@MainActor
@Suite("Templates on a landscape screen")
struct TemplateStarterLandscapeTests {
    @Test func twelveWorkOnMac() {
        let starters = TemplateStarter.starters(on: .mac)
        #expect(starters.count == 12)
        #expect(!starters.contains(.playful))
        #expect(!starters.contains(.socialProof))
    }

    /// Apple Vision Pro draws the caption over an upright window and no
    /// shapes, so only type and background are left.
    @Test func sevenWorkOnAppleVisionPro() {
        #expect(Set(TemplateStarter.starters(on: .visionPro)) == [.above, .panorama, .boldStack, .poster, .spotlight, .editorial, .highlight])
    }

    @Test(arguments: [ScreenshotDisplayType.iPhone, .iPad, .iPhoneDuo])
    func theOthersKeepAllFourteen(display: ScreenshotDisplayType) {
        #expect(TemplateStarter.starters(on: display) == TemplateStarter.allCases)
    }

    @Test func theStyleFilterAppliesToTheOnesThatWork() {
        let bold = TemplateStarter.starters(in: .bold, on: .mac)
        #expect(bold == TemplateStarter.starters(in: .bold).filter { $0 != .playful && $0 != .socialProof })
        #expect(!bold.isEmpty)
    }

    @Test func aMacAppHasAWindowNotADevice() {
        #expect(TemplateStarter.above.windowTitle == "Caption above window")
        #expect(TemplateStarter.boldStack.windowTitle == "Bold Stack")
        for display in [ScreenshotDisplayType.mac, .visionPro] {
            for starter in TemplateStarter.starters(on: display) {
                let texts = [starter.windowTitle, starter.windowSummary(on: display), starter.windowLook(on: display)]
                #expect(!texts.contains { $0.localizedCaseInsensitiveContains("device") || $0.localizedCaseInsensitiveContains("phone") }, "\(starter)")
                #expect(!texts.contains(""), "\(starter)")
            }
        }
    }

    /// Plans and history find a template by this name.
    @Test func theTemplatesOwnNameStays() {
        #expect(StarterDirectionMaker.starters(named: [TemplateStarter.above.title]) == [.above])
        #expect(TemplateStarter.above.title != TemplateStarter.above.windowTitle)
    }
}

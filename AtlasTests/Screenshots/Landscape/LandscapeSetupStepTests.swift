//
//  LandscapeSetupStepTests.swift
//  Atlas
//

import Testing
@testable import Atlas

/// What to Make, Captures and Look, in that order, and what VoiceOver says.
@Suite("Landscape setup steps")
struct LandscapeSetupStepTests {
    @Test func theOrderIsMakeCapturesLook() {
        #expect(LandscapeSetupStep.allCases.map(\.title) == ["What to Make", "Captures", "Look"])
        #expect(LandscapeSetupStep.make.previous == nil)
        #expect(LandscapeSetupStep.make.next == .captures)
        #expect(LandscapeSetupStep.look.next == nil)
    }

    @Test(arguments: LandscapeSetupStep.allCases)
    func eachIsOneOfTheSetupSteps(step: LandscapeSetupStep) {
        #expect(step.guidedStep.isSetup)
        #expect(LandscapeSetupStep(step.guidedStep) == step)
    }

    @Test func voiceOverSaysTheCurrentOne() {
        #expect(LandscapeSetupStep.make.accessibilityLabel(current: .make) == "Step 1 of 3, What to Make, current")
        #expect(LandscapeSetupStep.look.accessibilityLabel(current: .make) == "Step 3 of 3, Look")
    }
}

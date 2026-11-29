//
//  TourStepTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@Suite("TourStep")
struct TourStepTests {
    @Test func sixTipsCountedOneOfSix() {
        #expect(TourStep.allCases.map(\.countText) == ["1 of 6", "2 of 6", "3 of 6", "4 of 6", "5 of 6", "6 of 6"])
    }

    @Test func theFirstFourTipsHaveNextAndSkip() {
        for step in [TourStep.apps, .sections, .autopilot, .reviewPush] {
            #expect(step.nextTitle == "Next")
            #expect(step.alternativeTitle == "Skip the Tour")
            #expect(!step.alternativeConnectsAssistant)
            #expect(!step.isLast)
        }
    }

    @Test func theSettingsTipGoesOnOrConnectsAnAssistant() {
        #expect(!TourStep.settings.isLast)
        #expect(TourStep.settings.next == .startHere)
        #expect(TourStep.settings.nextTitle == "Next")
        #expect(TourStep.settings.alternativeTitle == "Connect an Assistant…")
        #expect(TourStep.settings.alternativeConnectsAssistant)
    }

    /// Board 102: the tour ends on Overview's Next up, with only Done.
    @Test func theLastTipIsStartHereWithOnlyDone() {
        #expect(TourStep.startHere.isLast)
        #expect(TourStep.startHere.next == nil)
        #expect(TourStep.startHere.nextTitle == "Done")
        #expect(TourStep.startHere.alternativeTitle == nil)
        #expect(TourStep.startHere.countText == "6 of 6")
        #expect(TourStep.startHere.title == "Start here")
        #expect(TourStep.startHere.text == "Next up puts what blocks App Review first. Accept here, then send it all with Review & Push.")
        #expect(TourStep.startHere.systemImage == "checkmark.circle")
    }

    @Test func theTipsSayTheDesignsWords() {
        #expect(TourStep.apps.title == "Your apps are here")
        #expect(TourStep.sections.title == "Each section is a part of your App Store page")
        #expect(TourStep.autopilot.title == "Autopilot can do a section for you")
        #expect(TourStep.reviewPush.title == "Nothing changes until you push")
        #expect(TourStep.settings.title == "Settings are always here")
        #expect(TourStep.settings.text.contains("⌘,"))
        #expect(TourStep.autopilot.text.hasSuffix("Or do it by hand."))
    }

    /// Board 102: before an assistant is connected, the Autopilot tip
    /// doesn't talk about “your assistant”.
    @Test func theAutopilotTipDoesNotAssumeAnAssistant() {
        #expect(!TourStep.autopilot.title.contains("your assistant"))
        #expect(!TourStep.autopilot.text.contains("your assistant"))
        #expect(TourStep.autopilot.text.contains("Settings"))
    }

    @Test func eachTipHasItsOwnGlyph() {
        #expect(Set(TourStep.allCases.map(\.systemImage)).count == TourStep.allCases.count)
    }

    #if DEBUG
    @Test func eachTipHasItsScene() {
        #expect(TourStep.allCases.map(TourDebugScenes.id(for:)) == TourDebugScenes.ids)
    }

    @MainActor
    @Test func unknownIDsAreLeftToOtherAreas() {
        #expect(TourDebugScenes.view(for: "nav-apps") == nil)
    }
    #endif
}

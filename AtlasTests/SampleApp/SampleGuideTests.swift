//
//  SampleGuideTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the Sample App can't do opens an explanation instead; outside it,
/// nothing is stopped.
@MainActor
@Suite("Sample App · guide", .sampleStage)
struct SampleGuideTests {
    private let connect = URL(string: "https://appstoreconnect.apple.com/apps/1")
    private let other = URL(string: "https://developer.apple.com/help")

    @Test func outsideTheSampleNothingStops() throws {
        #expect(!SampleGuide.stopsWriting())
        #expect(!SampleGuide.stops(SampleNeed.screenshots))
        #expect(!SampleGuide.stops(WorkspaceAutopilotAction.makeScreenshots))
        #expect(try !SampleGuide.stops(#require(connect)))
        #expect(!SampleGuide.say(SampleText.noReportsAsked))
    }

    @Test func insideWritingScreenshotsAndApplesPagesStop() throws {
        SampleStage.open()
        defer { SampleStage.close() }
        #expect(SampleGuide.stopsWriting())
        #expect(SampleGuide.stops(WorkspaceAutopilotAction.makeScreenshots))
        #expect(!SampleGuide.stops(WorkspaceAutopilotAction.replyAutomatically), "The rule can be turned on: it only marks replies")
        #expect(try SampleGuide.stops(#require(connect)))
        #expect(try !SampleGuide.stops(#require(other)), "Apple's guidelines open")
        #expect(SampleGuide.say(SampleText.noReportsAsked))
    }

    @Test func everyButtonThatMakesPicturesOpensTheSheet() {
        let navigator = WorkspaceNavigator()
        SampleGuide.navigator = navigator
        defer { SampleGuide.navigator = nil }
        #expect(!SampleGuide.stopsPictures())
        #expect(navigator.sampleNeed == nil, "Outside the sample they go on")

        SampleStage.open()
        defer { SampleStage.close() }
        #expect(SampleGuide.stopsPictures())
        #expect(navigator.sampleNeed == .screenshots)
    }

    @Test func fromASheetItLeavesFirst() {
        var left = 0
        #expect(!SampleGuide.stopsPictures { left += 1 })
        #expect(left == 0)

        SampleStage.open()
        defer { SampleStage.close() }
        #expect(SampleGuide.stopsPictures { left += 1 })
        #expect(left == 1)
    }

    /// An assistant asked for a picture gets the sheet, not the toast
    /// about suggestions.
    @Test func whatIsAskedForChoosesWhatIsSaid() {
        let navigator = WorkspaceNavigator()
        SampleGuide.navigator = navigator
        SampleStage.open()
        defer {
            SampleStage.close()
            SampleGuide.navigator = nil
        }
        #expect(SampleGuide.stops(ClaudeCodeRunPurpose.promotedPicture(productID: "lumen.plus.annual")))
        #expect(navigator.sampleNeed == .screenshots)
        #expect(navigator.toast == nil)
    }
}

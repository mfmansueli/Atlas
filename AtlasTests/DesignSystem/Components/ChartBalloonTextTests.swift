//
//  ChartBalloonTextTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// VoiceOver reads the tooltip's text as the value of the mark, in the
/// order the lines show (README-DS §37).
@Suite("Charts · what a balloon says aloud")
struct ChartBalloonTextTests {
    /// README-DS §37's own example.
    @Test func theLinesReadInOrder() {
        let text = ChartBalloonText(
            title: "Thursday, November 6", spokenTitle: "November 6", value: "131 downloads",
            rows: [
                ChartBalloonRow(name: "Search", value: "104", fill: Palette.accent),
                ChartBalloonRow(name: "Other", value: "27", fill: Palette.label3),
            ],
            note: "Apple can still add to this day."
        )
        #expect(text.spoken == "November 6, 131 downloads, search 104, other 27. Apple can still add to this day.")
    }

    @Test func withoutSeriesOrANoteItReadsTheTitleAndTheNumber() {
        #expect(ChartBalloonText(title: "$5–10", value: "12 countries").spoken == "$5–10, 12 countries.")
    }

    @Test func namesInCapitalsKeepThem() {
        let rows = [ChartBalloonRow(name: "US base", value: "1", fill: Palette.accent)]
        #expect(ChartBalloonText(title: "Now", value: "2", rows: rows).spoken == "Now, 2, US base 1.")
    }
}

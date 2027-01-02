//
//  ChartBalloonPlacementTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

/// The balloon stays beside its bar, on the side with more room.
@Suite("Charts · where a balloon goes")
struct ChartBalloonPlacementTests {
    @Test func aBarOnTheLeftHasItsBalloonOnTheRight() {
        let place = ChartBalloonPlacement(bar: 40...60, plotWidth: 600, gap: 8)
        #expect(place.side == .trailing)
        #expect(place.x == 68)
        #expect(place.width == 532)
    }

    @Test func aBarOnTheRightHasItsBalloonOnTheLeft() {
        let place = ChartBalloonPlacement(bar: 560...580, plotWidth: 600, gap: 8)
        #expect(place.side == .leading)
        #expect(place.x == 0)
        #expect(place.width == 552)
    }

    @Test(arguments: stride(from: CGFloat(0), to: 600, by: 20).map(\.self))
    func theBalloonHasAboutHalfThePlotAndNeverCoversTheBar(start: CGFloat) {
        let bar = start...(start + 20)
        let place = ChartBalloonPlacement(bar: bar, plotWidth: 600, gap: 8)
        #expect(place.width >= 600 / 2 - 20 - 8)
        switch place.side {
        case .trailing: #expect(place.x >= bar.upperBound)
        case .leading: #expect(place.x + place.width <= bar.lowerBound)
        }
    }

    @Test func aPlotWithNoRoomNeverAsksForANegativeWidth() {
        #expect(ChartBalloonPlacement(bar: 0...10, plotWidth: 10, gap: 8).width == 0)
    }
}

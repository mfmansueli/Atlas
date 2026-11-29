//
//  LoopTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: the Loop's sizes (README-DS §18) in `Metrics` and
/// `ChartPendingHatch` are the ones `design-tokens.json → loop` holds.
@Suite("Loop tokens")
struct LoopTokensTests {
    private let loop: [String: Any]

    init() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let tokens = try #require(object as? [String: Any])
        loop = try #require(tokens["loop"] as? [String: Any], "design-tokens.json has a loop group")
    }

    private static let metrics: [String: Double] = [
        "leadSize": Metrics.loopLeadSize,
        "leadSymbol": Metrics.loopLeadSymbol,
        "nextUpLimit": Double(Metrics.nextUpLimit),
        "rowMinHeight": Metrics.loopRowMinHeight,
        "dimmedOpacity": Metrics.loopDimmedOpacity,
        "focusRing": Metrics.loopFocusRing,
        "metricTileMinWidth": Metrics.metricTileMinWidth,
        "foundFileTile": Metrics.foundFileTile,
        "foundFileSymbol": Metrics.foundFileSymbol,
        "freeAppIcon": Metrics.freeAppIcon,
        "changeAppSheet": Metrics.changeAppSheet,
        "changeAppKey": Metrics.changeAppKey,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let names = Set(loop.keys.filter { !$0.hasPrefix("$") && $0 != "chartPending" })
        #expect(names == Set(Self.metrics.keys), "the JSON names every Loop metric, and only those")
        for (name, value) in Self.metrics {
            let number = try #require(loop[name] as? NSNumber, "\(name) is a number")
            #expect(number.doubleValue == value, "\(name)")
        }
    }

    @Test func thePendingHatchMatchesTheJSON() throws {
        let hatch = try #require(loop["chartPending"] as? [String: Any])
        #expect((hatch["angle"] as? NSNumber)?.doubleValue == ChartPendingHatch.angle)
        #expect((hatch["lineWidth"] as? NSNumber)?.doubleValue == Double(ChartPendingHatch.lineWidth))
        #expect((hatch["spacing"] as? NSNumber)?.doubleValue == Double(ChartPendingHatch.spacing))
        #expect((hatch["newestDays"] as? NSNumber)?.intValue == ChartPendingHatch.newestDays)
        #expect(hatch["color"] as? String == "label3")
    }
}

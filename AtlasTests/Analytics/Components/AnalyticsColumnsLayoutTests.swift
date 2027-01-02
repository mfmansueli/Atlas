//
//  AnalyticsColumnsLayoutTests.swift
//  AtlasTests
//

import AppKit
import SwiftUI
import Testing
@testable import Atlas

/// An Analytics table's columns: a subscription's name always has room to
/// read whole, in a box as narrow as the smallest window leaves and with a
/// name as long as German makes it.
@MainActor
@Suite("Analytics table columns")
struct AnalyticsColumnsLayoutTests {
    private static let offers: [CGFloat] = [110, 70, 100, 110, 160]

    private func columns(_ total: CGFloat, _ others: [CGFloat]) -> [CGFloat] {
        AnalyticsColumnsLayout.columnWidths(total: total, others: others, spacing: Spacing.small, nameMinimum: Metrics.analyticsNameMinWidth)
    }

    @Test func withRoomTheNameTakesWhatIsLeft() {
        let widths = columns(900, Self.offers)
        #expect(Array(widths.dropFirst()) == Self.offers)
        #expect(widths.reduce(0, +) + Spacing.small * CGFloat(Self.offers.count) == 900)
    }

    /// 860 × 560 leaves a page of about 600 points beside the sidebar.
    @Test(arguments: [CGFloat(600), 560, 480])
    func inANarrowBoxTheOtherColumnsGiveUpWidthTogether(total: CGFloat) {
        let widths = columns(total, Self.offers)
        #expect(widths[0] == Metrics.analyticsNameMinWidth)
        #expect(widths.reduce(0, +) + Spacing.small * CGFloat(Self.offers.count) <= total)
        #expect(zip(widths.dropFirst(), Self.offers).allSatisfy { $0 < $1 })
    }

    @Test func theNumbersNeverShrinkPastHalf() {
        let widths = columns(100, [100, 60])
        #expect(widths == [Metrics.analyticsNameMinWidth, 50, 30])
    }

    @Test func aTableOfOnlyNamesIsOneColumn() {
        #expect(columns(300, []) == [300])
    }

    /// The narrowest table has room for a name beside its numbers.
    @Test func theNarrowestTableKeepsItsNumbersWhole() {
        let inside = Metrics.analyticsTableMinWidth - Spacing.medium * 2
        #expect(Array(columns(inside, [70, 110, 80]).dropFirst()) == [70, 110, 80])
    }

    @Test func aLongNameWrapsAndMakesTheRowTaller() {
        let short = height(of: "Lumen Plus")
        let long = height(of: "Lumen Plus Familienmitgliedschaft mit jährlicher Abrechnung")
        #expect(long > short)
    }

    private func height(of name: String) -> CGFloat {
        let row = AnalyticsColumns([AnyView(Text(name)), AnyView(Text(verbatim: "24")), AnyView(Text(verbatim: "62%"))], widths: [90, 110])
        return NSHostingView(rootView: row.frame(width: 340)).fittingSize.height
    }
}

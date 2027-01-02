//
//  WorkspaceToolbarLayoutTests.swift
//  AtlasTests
//

import SwiftUI
import Testing
@testable import Atlas

/// The workspace toolbar leads with the section's title and status; the
/// actions keep the trailing edge: the title truncates first, then the
/// Review & Push label folds to its icon, and under 620 points the title
/// goes too. Autopilot is the bar at the bottom of the section (board 80);
/// Refresh is in the sidebar's top row and Activity in Review & Push
/// (board 90), so neither takes room beside the sidebar.
@Suite("WorkspaceToolbarLayout")
struct WorkspaceToolbarLayoutTests {
    /// A label about as wide as “Review & Push”.
    private static let labels: [ToolbarRoomItem: CGFloat] = [.reviewLabel: 101]

    private func layout(_ width: CGFloat, sidebar: Bool = true, room: [ToolbarRoomItem: CGFloat] = labels) -> WorkspaceToolbarLayout {
        WorkspaceToolbarLayout(detailWidth: width, isSidebarShown: sidebar, room: room)
    }

    @Test func nothingFoldsBeforeTheColumnIsMeasured() {
        let layout = WorkspaceToolbarLayout()
        #expect(!layout.isCompact)
        #expect(!layout.isReviewCompact)
        #expect(layout.showsTitle)
    }

    @Test func aWideColumnShowsEveryLabel() {
        let layout = layout(944)
        #expect(layout.showsTitle)
        #expect(!layout.isReviewCompact)
    }

    @Test func besideTheSidebarAnOrdinaryWindowKeepsTheLabels() {
        // A 1,100 pt window with the sidebar showing: 836 pt of column,
        // with room left over even with an item of its own as wide as 121
        // pt. The title's 12 pt off the sidebar's edge count too.
        #expect(layout(836).widthForLabels == 404)
        #expect(!layout(836).isCompact)
        var withItem = Self.labels
        withItem[.proButton] = 121
        #expect(layout(836, room: withItem).widthForLabels == 533)
        #expect(!layout(836, room: withItem).isCompact)
        #expect(layout(530, room: withItem).isCompact)
    }

    @Test func theLabelsFoldOnlyWithoutRoom() {
        #expect(!layout(404).isCompact)
        #expect(layout(403).isCompact)
        // Pro takes room on Free.
        var free = Self.labels
        free[.proButton] = 72
        #expect(layout(430, room: free).isCompact)
        #expect(layout(483, room: free).isCompact)
        #expect(!layout(484, room: free).isCompact)
        // An item that went reports 0 and takes no room.
        free[.proButton] = 0
        #expect(!layout(430, room: free).isCompact)
    }

    @Test func withTheSidebarHiddenTheMinimumWindowKeepsTheLabel() {
        // The window's buttons, the sidebar button, the section menu
        // (“Store Page”, 141 pt) and Refresh share the toolbar: without
        // Autopilot in it, the 860 pt minimum keeps Review & Push's label.
        var room = Self.labels
        room[.sectionMenu] = 141
        let hidden = layout(860, sidebar: false, room: room)
        #expect(hidden.showsTitle)
        #expect(!hidden.isReviewCompact)
        #expect(hidden.widthForLabels == 713)
        #expect(layout(712, sidebar: false, room: room).isCompact)
    }

    @Test func under620PointsTheTitleGoesToo() {
        // The minimum window with the sidebar showing: 860 − 256.
        let layout = layout(604)
        #expect(!layout.showsTitle)
        #expect(!layout.isCompact)
        #expect(self.layout(620).showsTitle)
    }

    @Test func aReportThatChangesNothingIsntKept() {
        var layout = layout(836)
        let same = layout.report(.reviewLabel, width: 101.2)
        let wider = layout.report(.reviewLabel, width: 150)
        let pro = layout.report(.proButton, width: 72)
        let gone = layout.report(.proButton, width: 0)
        #expect(!same)
        #expect(wider && pro && gone)
        #expect(layout.room[.reviewLabel] == 150)
        let least = WorkspaceToolbarLayout.minimumTitleWidth
        #expect(abs(layout.widthForLabels - (WorkspaceToolbarLayout.fixedRoom + WorkspaceToolbarLayout.titleInset + least + 150)) < 0.001)
    }

    /// Alba's Overview: “Alba: Daily Motivation · Version 1.2.2 · Not
    /// submitted yet” wants about 330 pt. In a narrow column the label
    /// fits when the title truncates, so it does, and the actions keep the
    /// trailing edge instead of Review & Push going into “»”.
    @Test func theTitleTruncatesBeforeTheLabelsFold() {
        var room = Self.labels
        room[.title] = 330
        let layout = layout(444, room: room)
        #expect(!layout.isCompact)
        let title = layout.titleRoom ?? 0
        #expect(title == 220)
        #expect(title + WorkspaceToolbarLayout.fixedRoom + WorkspaceToolbarLayout.titleInset + 101 <= 444)
        // Wide, it's capped; folded, the labels' room goes to the title.
        #expect(self.layout(1400, room: room).titleRoom == WorkspaceToolbarLayout.maxTitleWidth)
        let folded = self.layout(400, room: room)
        #expect(folded.isCompact)
        #expect(folded.titleRoom == 400 - WorkspaceToolbarLayout.fixedRoom - WorkspaceToolbarLayout.titleInset)
    }

    /// The sentence of a wait for Apple (README-DS §35) shows whole beside
    /// the sidebar in the smallest window, where the title goes otherwise.
    @Test func aWaitForAppleKeepsItsLineInTheSmallestWindow() {
        let smallest = layout(604)
        #expect(!smallest.showsTitle(isWaiting: false))
        #expect(smallest.showsTitle(isWaiting: true))
        #expect(smallest.titleRoom(isWaiting: true) ?? 0 >= 370)
        #expect(layout(1400).titleRoom(isWaiting: true) == WorkspaceToolbarLayout.maxWaitingTitleWidth)
        #expect(layout(1400).titleRoom == WorkspaceToolbarLayout.maxTitleWidth)
    }

    @Test func theTitleIsOfferedNoRoomBeforeTheColumnIsMeasured() {
        #expect(WorkspaceToolbarLayout().titleRoom == nil)
    }

    /// The labels fold only once the title is down to its least width,
    /// or its own width when that's narrower.
    @Test func theLabelsFoldOnceTheTitleIsAtItsLeast() {
        var room = Self.labels
        room[.title] = 330
        #expect(layout(404, room: room).widthForLabels == 404)
        #expect(!layout(404, room: room).isCompact)
        #expect(layout(403, room: room).isCompact)
        room[.title] = 100
        #expect(layout(324, room: room).widthForLabels == 324)
    }

    /// Gone under 620 points, the title keeps its room, so the labels
    /// don't unfold as it goes.
    @Test func aTitleThatWentKeepsItsRoom() {
        var room = Self.labels
        room[.title] = 0
        #expect(layout(400, room: room).isCompact)
        #expect(layout(400, room: room).widthForLabels == 404)
    }

    /// A hidden sidebar with Pro leaves the title little; it's never
    /// offered less than its least.
    @Test func theTitleIsNeverOfferedLessThanItsLeast() {
        var room = Self.labels
        room[.sectionMenu] = 141
        room[.proButton] = 72
        // Folded: 111 fixed + 180 + 141 lead + 72 + 8 for Pro = 512.
        #expect(layout(555, sidebar: false, room: room).titleRoom == WorkspaceToolbarLayout.leastTitleWidth)
        #expect(layout(603, sidebar: false, room: room).titleRoom == 91)
    }

    @Test func aLabelsRoomIsItsWidthBeyondTheIcon() {
        #expect(ToolbarLabelRoom<EmptyView, EmptyView>.extra(full: 200.2, folded: 69) == 132)
        #expect(ToolbarLabelRoom<EmptyView, EmptyView>.extra(full: 0, folded: 69) == nil)
        #expect(ToolbarLabelRoom<EmptyView, EmptyView>.extra(full: 60, folded: 69) == 0)
    }
}

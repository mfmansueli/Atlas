//
//  PromotedPurchaseListTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the page draws: each row's place and words, and the preview that
/// only shows what people can see.
@Suite("Promoted purchase list")
struct PromotedPurchaseListTests {
    private typealias Data = PromotedTestData

    private func list(
        _ content: PromotedPurchasesContent, _ queued: PromotedQueuedChanges = PromotedQueuedChanges([]), missingCode: Bool = false
    ) -> PromotedPurchaseList {
        PromotedPurchaseList(
            state: PromotedPurchasesState(content: content, queued: queued, isAppMissingCode: missingCode, replacedPictureIDs: []),
            products: Data.products, locale: "en-US", price: { _ in "$39.99" }
        )
    }

    @Test func aNewOrderShowsBothPlaces() {
        let owners = [Data.annual, Data.lifetime, Data.monthly]
        let moved = [Data.lifetime, Data.annual, Data.monthly]
        let order = PromotedPurchaseChangeBuilder.order(moved.map(Data.purchase), before: owners.map(Data.purchase), appID: "app1")
        let list = list(Data.live(owners), PromotedQueuedChanges([order]))
        #expect(list.hasNewOrder)
        #expect(list.rows.map(\.owner) == [Data.lifetime, Data.annual, Data.monthly])
        #expect(list.rows.map(\.position) == [1, 2, 3])
        #expect(list.rows.map(\.formerPosition) == [2, 1, nil], "The third didn't move")
        #expect(list.title == "3 of 20 promoted")
    }

    @Test func oneThatLeavesHasNoPlace() throws {
        let stop = PromotedPurchaseChangeBuilder.stop(Data.purchase(Data.annual), promotionID: "p", appName: "Lumen", appID: "app1")
        let list = list(Data.live([Data.annual, Data.lifetime]), PromotedQueuedChanges([stop]))
        let leaving = try #require(list.rows.first { $0.owner == Data.annual })
        #expect(leaving.isLeaving)
        #expect(leaving.position == nil)
        #expect(list.count == 1)
        #expect(list.title == "2 of 20 promoted", "It's still there until the push")
        #expect(list.preview.entries.map(\.owner) == [Data.lifetime], "It isn't in the preview either")
    }

    @Test func thePreviewIsWhatPeopleSee() {
        let live = list(Data.live([Data.annual]))
        #expect(live.preview.moment == .now)
        #expect(live.preview.entries.map(\.owner) == [Data.annual])

        let add = PromotedPurchaseChangeBuilder.add(Data.purchase(Data.lifetime), picture: Data.file(), appID: "app1")
        let queued = PromotedQueuedChanges([add])
        #expect(list(Data.live([Data.annual]), queued).preview.entries.map(\.owner) == [Data.annual], "The new one isn't out yet")
        #expect(list(PromotedPurchasesContent(), queued).preview.moment == .onceApproved)
        #expect(list(PromotedPurchasesContent(), queued, missingCode: true).preview.moment == .onceBuilt)

        let empty = list(PromotedPurchasesContent())
        #expect(empty.preview.moment == .example)
        #expect(empty.preview.entries.map(\.owner) == [Data.annual], "A yearly subscription, when there's one")
    }

    @Test func everyStateHasItsWords() {
        let states: [PromotedPurchaseStatus] = [
            .leaving, .notPushed(replacesPicture: false), .notPushed(replacesPicture: true), .rejected(keepsPicture: false),
            .rejected(keepsPicture: true), .needsPicture, .waitingForApp(pictureIsReady: false), .waitingForApp(pictureIsReady: true),
            .readyToSubmit(replacesPicture: false), .readyToSubmit(replacesPicture: true), .inReview(replacesPicture: false),
            .inReview(replacesPicture: true), .approved, .onAppStore,
        ]
        for state in states {
            let text = PromotedStatusText(status: state)
            #expect(!text.pill.text.isEmpty)
            #expect(text.note != nil || state == .onAppStore || state == .leaving, "\(state)")
            #expect((text.note?.count ?? 0) <= 110, "\(state)")
        }
        #expect(PromotedStatusText(status: .onAppStore, isHiddenByDefault: true).note != nil)
        // Apple gives no reason, so none is said.
        #expect(PromotedStatusText(status: .rejected(keepsPicture: false)).note == "Apple rejected the picture.")
    }

    @Test func voiceOverHearsNameStateAndPlace() {
        let row = PromotedPurchaseRow(
            owner: Data.annual, name: "Lumen Plus Annual", line: "Everything, for a year · $39.99", picture: .missing,
            status: .inReview(replacesPicture: false), position: 2
        )
        #expect(row.accessibilityLabel(count: 3).hasPrefix("Lumen Plus Annual, In review, 2 of 3. Everything, for a year · $39.99. Apple is looking"))
    }

    @Test func aLineLeavesOutWhatIsntKnown() {
        #expect(PromotedPurchaseText.line(nil, detail: "Everything, for a year", price: "$39.99") == "Everything, for a year · $39.99")
        #expect(PromotedPurchaseText.line(nil, detail: "", price: nil).isEmpty)
        #expect(PromotedPurchaseText.ordinal(2, locale: Locale(identifier: "en_US")) == "2nd")
        #expect(PromotedPurchaseText.ordinal(21, locale: Locale(identifier: "en_US")) == "21st")
    }
}

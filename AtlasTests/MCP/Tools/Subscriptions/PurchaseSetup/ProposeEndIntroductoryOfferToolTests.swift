//
//  ProposeEndIntroductoryOfferToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `propose_end_introductory_offer`: ends a subscription's introductory
/// offer on a day or deletes it, or refuses with the reasons.
@MainActor
@Suite("propose_end_introductory_offer")
struct ProposeEndIntroductoryOfferToolTests {
    private let changes = ChangeQueue()

    private func call(
        _ arguments: [String: JSONValue], push: (any PushTransport)? = ProposeIntroductoryOfferToolTests.hasAWeekFree
    ) async throws -> MCPToolOutcome {
        let workspace = MCPTestFixtures.workspace(changes: changes, push: push)
        let context = MCPToolContext(workspace: workspace, clientName: "Claude Code")
        return try await ProposeEndIntroductoryOfferTool().call(MCPToolArguments(arguments), in: context)
    }

    private var changeID: PendingChange.ID {
        IntroductoryOfferChangeBuilder.changeID(appID: DebugFixtures.AppID.lumen, productID: "lumen.plus.monthly")
    }

    @Test func anEndDateEndsTheOfferThatDay() async throws {
        let outcome = try await call([
            "appId": "Lumen Journal", "productId": "lumen.plus.monthly", "endDate": "2099-12-31",
            "reason": "The paywall no longer mentions a free week",
        ])
        #expect(outcome.result["status"] == "queued")
        #expect(outcome.result["changeId"] == .string(changeID))
        let change = try #require(changes.change(id: changeID))
        #expect(change.source == .assistant(client: "Claude Code"))
        #expect(change.oldValue.contains("Free for 1 week"))
        let day = try #require(NewIntroductoryOffer.day(from: "2099-12-31"))
        #expect(IntroductoryOfferChangeBuilder.removal(in: change)?.action == .end(day))
        #expect(change.groupNote == "The paywall no longer mentions a free week")
    }

    @Test func withoutAnEndDateTheOfferIsDeleted() async throws {
        let outcome = try await call(["appId": "Lumen Journal", "productId": "lumen.plus.monthly"])
        #expect(outcome.result["status"] == "queued")
        let change = try #require(changes.change(id: changeID))
        #expect(IntroductoryOfferChangeBuilder.removal(in: change)?.action == .delete)
    }

    @Test func aSubscriptionWithoutAnOfferOrAPastDayIsRefused() async throws {
        let none = try await call(["appId": "Lumen Journal", "productId": "lumen.plus.monthly"], push: FakePushTransport())
        #expect(none.result["status"] == "refused")
        #expect(none.result["reasons"]?.arrayValue?.compactMap(\.stringValue) == [IntroductoryOfferProblem.hasNone.message])

        let past = try await call(["appId": "Lumen Journal", "productId": "lumen.plus.monthly", "endDate": "2020-01-01"])
        #expect(past.result["status"] == "refused")
        #expect(past.result["reasons"]?.arrayValue?.compactMap(\.stringValue) == [IntroductoryOfferProblem.endsBeforeToday.message])
        #expect(changes.changes.isEmpty)
    }

    @Test func anInAppPurchaseOrADayThatIsntOneIsRefused() async throws {
        let purchase = try await call(["appId": "Lumen Journal", "productId": "lumen.lifetime"])
        #expect(purchase.result["status"] == "refused")
        await #expect(throws: MCPToolError.self) {
            _ = try await call(["appId": "Lumen Journal", "productId": "lumen.plus.monthly", "endDate": "end of the year"])
        }
    }
}
#endif

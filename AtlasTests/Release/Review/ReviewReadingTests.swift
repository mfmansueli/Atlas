//
//  ReviewReadingTests.swift
//  AtlasTests
//

import Foundation
import Synchronization
import Testing
@testable import Atlas

/// What's ready and what Apple has, read from App Store Connect's answers:
/// a purchase's versions, a submission's items by their relationship, and
/// messages.
@Suite("Submit · Reading what's ready")
struct ReviewReadingTests {
    private func client(_ routes: [(text: String, response: String)]) -> AppStoreConnectClient {
        let transport = FakeHTTPTransport([], routes: routes.map { ($0.text, CannedHTTPResponse(statusCode: 200, body: $0.response)) })
        return AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
    }

    private static func version(_ id: String, _ number: Int, _ state: String, type: String = "subscriptionVersions") -> String {
        #"{"type":"\#(type)","id":"\#(id)","attributes":{"version":\#(number),"state":"\#(state)"}}"#
    }

    private static func related(_ ids: [String], type: String = "subscriptionVersions") -> String {
        let data = ids.map { #"{"type":"\#(type)","id":"\#($0)"}"# }.joined(separator: ",")
        return #""relationships":{"versions":{"data":[\#(data)]}}"#
    }

    // MARK: - Purchases

    /// Lumen Plus Monthly is approved with new texts, the group has nothing
    /// new, and no in-app purchase exists.
    @Test func newTextsOfAnApprovedSubscriptionAreFound() async throws {
        let groups = """
        {"data":[{"type":"subscriptionGroups","id":"g1","attributes":{"referenceName":"Lumen Plus"},
          \(Self.related(["gv1"], type: "subscriptionGroupVersions"))}],
         "included":[\(Self.version("gv1", 1, "APPROVED", type: "subscriptionGroupVersions"))]}
        """
        let subscriptions = """
        {"data":[{"type":"subscriptions","id":"monthly","attributes":{"name":"Lumen Plus Monthly","state":"APPROVED","subscriptionPeriod":"ONE_MONTH"},
          \(Self.related(["m1", "m2"]))}],
         "included":[\(Self.version("m1", 1, "APPROVED")),\(Self.version("m2", 2, "PREPARE_FOR_SUBMISSION"))]}
        """
        let versions = """
        {"data":[
          {"type":"subscriptionVersions","id":"m1","attributes":{"version":1,"state":"APPROVED"},
           "relationships":{"localizations":{"data":[{"type":"subscriptionLocalizations","id":"l1"}]}}},
          {"type":"subscriptionVersions","id":"m2","attributes":{"version":2,"state":"PREPARE_FOR_SUBMISSION"},
           "relationships":{"localizations":{"data":[{"type":"subscriptionLocalizations","id":"l2"}]}}}],
         "included":[
          {"type":"subscriptionLocalizations","id":"l1","attributes":{"locale":"en-US","name":"Lumen Plus Monthly","description":"Every prompt"}},
          {"type":"subscriptionLocalizations","id":"l2","attributes":{"locale":"en-US","name":"Lumen Plus Monthly","description":"Every prompt and more"}}]}
        """
        let client = client([
            ("/subscriptions/monthly/versions", versions), ("/subscriptionGroups/g1/subscriptions", subscriptions),
            ("/apps/42/subscriptionGroups", groups), ("/apps/42/inAppPurchasesV2", #"{"data":[]}"#),
        ])
        let result = try await ReviewPurchaseReader(client: client, ledger: PromotedPictureLedger(defaults: nil)).purchases(appID: "42")

        #expect(result.purchases.map(\.id) == ["monthly"], "The group has nothing Apple hasn't seen")
        let monthly = try #require(result.purchases.first)
        #expect(monthly.wasApproved)
        #expect(monthly.history.next?.id == "m2")
        #expect(monthly.history.live?.id == "m1")
        #expect(monthly.history.newTextLocales == ["en-US"])
        #expect(result.approvedTypes == [.autoRenewable])
        #expect(result.names[ReviewItemPart(kind: .subscription, resourceID: "m2")] == "Lumen Plus Monthly")
    }

    /// Lumen Lifetime's one version, in `state`, with the picture `new`.
    private func lifetime(_ state: String) -> AppStoreConnectClient {
        let type = "inAppPurchaseVersions"
        let purchases = """
        {"data":[{"type":"inAppPurchases","id":"lifetime","attributes":{"name":"Lumen Lifetime","state":"APPROVED","inAppPurchaseType":"NON_CONSUMABLE"},
          \(Self.related(["l1"], type: type))}],
         "included":[\(Self.version("l1", 1, state, type: type))]}
        """
        let versions = """
        {"data":[{"type":"\(type)","id":"l1","attributes":{"version":1,"state":"\(state)"},
           "relationships":{"images":{"data":[{"type":"\(PromotedPurchaseKind.inAppPurchase.imageType)","id":"new"}]}}}],
         "included":[{"type":"\(PromotedPurchaseKind.inAppPurchase.imageType)","id":"new",
           "attributes":{"fileName":"lifetime.png","assetToken":"t","assetDeliveryState":{"state":"COMPLETE"}}}]}
        """
        return client([
            ("/inAppPurchases/lifetime/versions", versions), ("/apps/42/inAppPurchasesV2", purchases), ("/apps/42/subscriptionGroups", #"{"data":[]}"#),
        ])
    }

    /// App Store Connect still says "Rejected" of the version whose picture
    /// this Mac replaced: what was read says so, and Promoted agrees.
    @MainActor
    @Test func aReplacedPictureIsReadyAgain() async throws {
        let ledger = PromotedPictureLedger(defaults: nil, pictureIDs: ["new"])
        let result = try await ReviewPurchaseReader(client: lifetime("REJECTED"), ledger: ledger).purchases(appID: "42")
        let purchase = try #require(result.purchases.first)
        #expect(purchase.history.newPicture?.id == "new")
        #expect(result.replacedPictureIDs == ["new"])
        #expect(purchase.history.nextStage(replacedPictureIDs: result.replacedPictureIDs) == .readyToSubmit)
    }

    /// Seen in review, the replaced picture is Apple's to judge: a later
    /// rejection is about it.
    @MainActor
    @Test func aReplacedPictureInReviewIsForgotten() async throws {
        let ledger = PromotedPictureLedger(defaults: nil, pictureIDs: ["new"])
        let result = try await ReviewPurchaseReader(client: lifetime("IN_REVIEW"), ledger: ledger).purchases(appID: "42")
        #expect(result.purchases.isEmpty)
        #expect(result.replacedPictureIDs.isEmpty)
        #expect(ledger.pictureIDs.isEmpty)
    }

    // MARK: - What's in a submission

    @Test func eachItemIsWhatItsRelationshipSays() async throws {
        func item(_ id: String, _ state: String, _ name: String, _ type: String, _ resource: String) -> String {
            #"""
            {"type":"reviewSubmissionItems","id":"\#(id)","attributes":{"state":"\#(state)"},
             "relationships":{"\#(name)":{"data":{"type":"\#(type)","id":"\#(resource)"}}}}
            """#
        }
        let body = """
        {"data":[
          \(item("i1", "ACCEPTED", "appStoreVersion", "appStoreVersions", "v14")),
          \(item("i2", "REJECTED", "appEvent", "appEvents", "mood")),
          \(item("i3", "READY_FOR_REVIEW", "subscriptionVersion", "subscriptionVersions", "m2")),
          \(item("i4", "REMOVED", "appCustomProductPageVersion", "appCustomProductPageVersions", "page-v1")),
          \(item("i5", "APPROVED", "backgroundAssetVersion", "backgroundAssetVersions", "assets"))],
         "included":[{"type":"appStoreVersions","id":"v14","attributes":{"versionString":"1.4"}},
          {"type":"appEvents","id":"mood","attributes":{"referenceName":"Mood Calendar"}}]}
        """
        let items = try await client([("/reviewSubmissions/s1/items", body)]).reviewSubmissionItems(submissionID: "s1")
        #expect(items.map(\.part.kind) == [.version, .event, .subscription, .productPage, .other])
        #expect(items.map(\.state) == [.accepted, .rejected, .readyForReview, .removed, .approved])
        #expect(items.map(\.part.resourceID) == ["v14", "mood", "m2", "page-v1", "assets"])
        #expect(items[0].name == "1.4")
        #expect(items[1].name == "Mood Calendar")
        #expect(items[4].name == "Background assets", "Made outside Atlas: said by its kind")
        #expect(items[3].isRemoved)
    }

    // MARK: - Messages

    @Test func theNewestMessageVersionThatCanGoIsTheOne() async throws {
        let ids = ["r1", "r2", "r3"]
        let body = """
        {"data":[{"type":"retentionMessages","id":"stay","attributes":{"referenceName":"Before you go"},
          \(Self.related(ids, type: "retentionMessageVersions"))},
          {"type":"retentionMessages","id":"live","attributes":{"referenceName":"Live"},
          \(Self.related(["r4"], type: "retentionMessageVersions"))}],
         "included":[\(Self.version("r3", 3, "REJECTED", type: "retentionMessageVersions")),
          \(Self.version("r1", 1, "APPROVED", type: "retentionMessageVersions")),
          \(Self.version("r2", 2, "PREPARE_FOR_SUBMISSION", type: "retentionMessageVersions")),
          \(Self.version("r4", 1, "APPROVED", type: "retentionMessageVersions"))]}
        """
        let messages = try await client([("/apps/42/retentionMessages", body)]).reviewRetentionMessages(appID: "42")
        #expect(messages.map(\.id) == ["stay"])
        #expect(messages.first?.versionID == "r3")
        #expect(messages.first?.wasRejected == true)
    }

    // MARK: - Everything together

    /// Two pages that can go, each with a language that has pictures of
    /// its own: the parts are read side by side, each told once.
    @Test func everyPartIsToldAndEachPageIsCounted() async throws {
        let pages = """
        {"data":[
          {"type":"appCustomProductPages","id":"p1","attributes":{"name":"Gratitude","visible":true},
           "relationships":{"appCustomProductPageVersions":{"data":[{"type":"appCustomProductPageVersions","id":"p1v1"}]}}},
          {"type":"appCustomProductPages","id":"p2","attributes":{"name":"Widgets","visible":true},
           "relationships":{"appCustomProductPageVersions":{"data":[{"type":"appCustomProductPageVersions","id":"p2v1"}]}}}],
         "included":[
          {"type":"appCustomProductPageVersions","id":"p1v1","attributes":{"version":"1","state":"PREPARE_FOR_SUBMISSION"}},
          {"type":"appCustomProductPageVersions","id":"p2v1","attributes":{"version":"1","state":"PREPARE_FOR_SUBMISSION"}}]}
        """
        func languages(_ page: String) -> String {
            #"""
            {"data":[{"type":"appCustomProductPageLocalizations","id":"\#(page)-en","attributes":{"locale":"en-US"},
              "relationships":{"appScreenshotSets":{"data":[{"type":"appScreenshotSets","id":"\#(page)-set"}]}}},
             {"type":"appCustomProductPageLocalizations","id":"\#(page)-de","attributes":{"locale":"de-DE"}}],
             "included":[{"type":"appScreenshotSets","id":"\#(page)-set","attributes":{"screenshotDisplayType":"APP_IPHONE_67"}}]}
            """#
        }
        func set(_ page: String) -> String {
            #"""
            {"data":[{"type":"appScreenshotSets","id":"\#(page)-set","attributes":{"screenshotDisplayType":"APP_IPHONE_67"},
              "relationships":{"appScreenshots":{"data":[{"type":"appScreenshots","id":"\#(page)-1"},{"type":"appScreenshots","id":"\#(page)-2"}]}}}],
             "included":[{"type":"appScreenshots","id":"\#(page)-1","attributes":{"fileName":"1.png"}},
              {"type":"appScreenshots","id":"\#(page)-2","attributes":{"fileName":"2.png"}}]}
            """#
        }
        let client = client([
            ("/appCustomProductPageVersions/p1v1/", languages("p1")), ("/appCustomProductPageVersions/p2v1/", languages("p2")),
            ("/appCustomProductPageLocalizations/p1-en/", set("p1")), ("/appCustomProductPageLocalizations/p2-en/", set("p2")),
            ("/apps/42/appCustomProductPages", pages), ("appstoreconnect.apple.com", #"{"data":[]}"#),
        ])
        let told = Mutex<[ReviewReadingStep]>([])
        let snapshot = try await ReviewSnapshotReader(client: client).snapshot(
            appID: "42", platform: "IOS", ledger: PromotedPictureLedger(defaults: nil)
        ) { step in told.withLock { $0.append(step) } }
        #expect(snapshot.pages.map(\.name) == ["Gratitude", "Widgets"], "In Apple's order, whichever answers first")
        #expect(snapshot.pages.map(\.languages) == [2, 2])
        #expect(snapshot.pages.map(\.screenshots) == [2, 2])
        #expect(snapshot.names[ReviewItemPart(kind: .productPage, resourceID: "p1v1")] == "Gratitude")
        let steps = told.withLock { $0 }
        #expect(steps.count == ReviewReadingStep.allCases.count)
        #expect(Set(steps) == Set(ReviewReadingStep.allCases))
    }

    /// Custom pages are the iPhone and iPad app's: a Mac version's sheet
    /// doesn't wait for them.
    @Test func aMacVersionReadsNoPages() async throws {
        let transport = FakeHTTPTransport([], routes: [("appstoreconnect.apple.com", CannedHTTPResponse(statusCode: 200, body: #"{"data":[]}"#))])
        let client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        let told = Mutex<Set<ReviewReadingStep>>([])
        _ = try await ReviewSnapshotReader(client: client).snapshot(
            appID: "42", platform: "MAC_OS", ledger: PromotedPictureLedger(defaults: nil)
        ) { step in told.withLock { _ = $0.insert(step) } }
        #expect(told.withLock { $0 } == Set(ReviewReadingStep.allCases))
        #expect(!transport.requests.contains { $0.url?.path().contains("appCustomProductPages") == true })
    }
}

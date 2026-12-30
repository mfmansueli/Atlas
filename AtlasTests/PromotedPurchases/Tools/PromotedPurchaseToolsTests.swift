//
//  PromotedPurchaseToolsTests.swift
//  AtlasTests
//

#if DEBUG
import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// The six tools: they read what Pricing → Promoted shows, refuse what
/// Apple would refuse with how to fix it, and only ever suggest.
@MainActor
@Suite("Promoted purchase tools")
struct PromotedPurchaseToolsTests {
    private typealias Sample = PromotedPurchasesSampleData

    private let changes = ChangeQueue()
    private let uploads = PromotedPictureUploads(token: "t")
    private let folder = PromotedTestData.folder()
    private let support = PromotedAppSupportStore(defaults: nil)
    private let ledger = PromotedPictureLedger(defaults: nil)

    private func picture(reading lines: [String] = []) -> MCPPromotedPicture {
        MCPPromotedPicture(uploads: uploads, folder: folder, reader: { _ in lines })
    }

    private func upload(_ data: Data = PromotedTestData.png()) throws -> PromotedPictureFile {
        let file = try folder.save(data, fileName: "annual.png", appID: Sample.appID)
        uploads.add(file, appID: Sample.appID)
        return file
    }

    private func call(
        _ tool: some MCPTool, _ arguments: [String: JSONValue], content: PromotedPurchasesContent = PromotedPurchasesContent(),
        extraProducts: [PricingProduct] = [], client: String = "Claude Code"
    ) async throws -> MCPToolOutcome {
        var workspace = MCPTestFixtures.workspace(changes: changes, pricing: SamplePricingServices(extraProducts: extraProducts))
        workspace.services.promotedPurchases = FakePromotedServices(content)
        return try await tool.call(
            MCPToolArguments(["appId": .string(Sample.appID)].merging(arguments) { $1 }), in: MCPToolContext(workspace: workspace, clientName: client)
        )
    }

    private var propose: ProposePromotedPurchaseTool { ProposePromotedPurchaseTool(support: support, ledger: ledger, picture: picture()) }

    @Test func theyAreAllThereAndNoneOfThemPushes() {
        let names: Set = [
            "get_promoted_purchases", "render_promoted_picture", "propose_promoted_purchase", "propose_promoted_picture", "propose_stop_promoting",
            "propose_promoted_order",
        ]
        #expect(MCPToolbox.standard.toolNames.isSuperset(of: names))
    }

    // MARK: - Reading

    @Test func readingSaysWhereEachStands() async throws {
        let outcome = try await call(
            GetPromotedPurchasesTool(support: support, ledger: ledger, uploads: uploads), [:],
            content: Sample.content(Sample.annual, review: .rejected, state: "REJECTED", others: [Sample.lifetime]), extraProducts: [Sample.family]
        )
        let rows = try #require(outcome.result["promoted"]?.arrayValue)
        #expect(rows.map { $0["status"]?.stringValue } == ["rejected", "onAppStore"])
        #expect(rows.first?["means"]?.stringValue?.contains("The API has no reason") == true, "Never a made-up reason")
        let others = try #require(outcome.result["canAdd"]?.arrayValue)
        let family = try #require(others.first { $0["productId"] == "lumen.plus.family" })
        #expect(family["canPromote"] == .bool(false))
        #expect(family["why"] != nil)
        #expect(outcome.result["limit"] == .int(20))
        #expect(outcome.result["appSupport"]?["state"] == "unknown")
        #expect(outcome.result["promotedPictureUploadURL"]?.stringValue?.contains("/promoted-picture/t/") == true)
    }

    // MARK: - Promoting

    @Test func aPurchaseWaitsForThePerson() async throws {
        let file = try upload()
        let outcome = try await call(propose, ["productId": "lumen.plus.annual", "fileId": .string(file.id), "why": "7 of 10 people pick it."])
        #expect(outcome.result["status"] == "suggested")
        let change = try #require(changes.changes.first)
        #expect(change.awaitingAcceptance != nil)
        #expect(change.creation?.detail == "7 of 10 people pick it.")
        #expect(PromotedPurchaseChangeBuilder.picture(in: change)?.checksum == file.checksum)
    }

    @Test func whatAppleWouldRefuseIsRefused() async throws {
        let file = try upload()
        let family = try await call(propose, ["productId": "lumen.plus.family", "fileId": .string(file.id), "why": "Why."], extraProducts: [Sample.family])
        #expect(family.result["status"] == "refused")

        let promoted = try await call(
            propose, ["productId": "lumen.plus.annual", "fileId": .string(file.id), "why": "Why."], content: Sample.live([Sample.annual])
        )
        #expect(promoted.result["status"] == "refused")

        let full = try await call(
            propose, ["productId": "lumen.theme.18", "fileId": .string(file.id), "why": "Why."], content: Sample.full, extraProducts: Sample.themes
        )
        #expect(full.result["reason"]?.stringValue?.contains("propose_stop_promoting") == true, "It says how to fix it")

        let pictureless = try await call(propose, ["productId": "lumen.plus.annual", "why": "Why."])
        #expect(pictureless.result["reason"]?.stringValue?.contains("render_promoted_picture") == true)

        let priced = ProposePromotedPurchaseTool(support: support, ledger: ledger, picture: picture(reading: ["Only $39.99"]))
        let price = try await call(priced, ["productId": "lumen.plus.annual", "fileId": .string(file.id), "why": "Why."])
        #expect(price.result["reason"]?.stringValue?.contains("2.3.7") == true)
        #expect(changes.changes.isEmpty)
    }

    @Test func twoPurchasesCantShareAPicture() async throws {
        let file = try upload()
        changes.upsert(PromotedPurchaseChangeBuilder.add(Sample.purchase(Sample.lifetime), picture: file, appID: Sample.appID, folder: folder))
        let outcome = try await call(propose, ["productId": "lumen.plus.annual", "fileId": .string(file.id), "why": "Why."])
        #expect(outcome.result["status"] == "refused")
        #expect(changes.changes.count == 1)
    }

    // MARK: - Pictures

    @Test func aPictureGoesToTheRunThatAsked() async throws {
        let studio = PromotedPictureStudio()
        let key = PromotedPictureRun.Key(appID: Sample.appID, owner: Sample.annual)
        studio.begin(PromotedPictureRun(
            key: key, purchaseName: "Lumen Plus Annual", productID: "lumen.plus.annual", client: "Claude Code", startedAt: Date(timeIntervalSince1970: 0)
        ))
        let tool = ProposePromotedPictureTool(support: support, ledger: ledger, picture: picture(), studio: studio)
        let outcome = try await call(tool, ["productId": "lumen.plus.annual", "fileId": .string(upload().id), "idea": "A quiet moon"])
        #expect(outcome.result["status"] == "arrived")
        #expect(outcome.result["left"] == .int(PromotedPictureRun.expectedCount - 1))
        #expect(studio.runs[key]?.pictures.map(\.idea) == ["A quiet moon"])
        #expect(changes.changes.isEmpty, "The person picks first")
    }

    @Test func aPictureForAPromotedOneIsSuggested() async throws {
        let tool = ProposePromotedPictureTool(support: support, ledger: ledger, picture: picture(), studio: PromotedPictureStudio())
        let file = try upload()
        let arguments: [String: JSONValue] = ["productId": "lumen.plus.annual", "fileId": .string(file.id), "idea": "A quiet moon"]
        let outcome = try await call(tool, arguments, content: Sample.live([Sample.annual]))
        #expect(outcome.result["status"] == "suggested")
        #expect(changes.changes.first.flatMap(PromotedPurchaseChangeBuilder.kind) == .picture)
        let other = try await call(tool, arguments)
        #expect(other.result["reason"]?.stringValue?.contains("propose_promoted_purchase") == true)
    }

    @Test func renderingRefusesWordsAndShowsBothSizes() async throws {
        let image = try #require(ScreenshotPNG.image(PromotedTestData.png()))
        let tool = RenderPromotedPictureTool(picture: picture(), render: { request in
            #expect(request.canvas == PixelSize(width: 1024, height: 1024))
            return image
        })
        let outcome = try await call(tool, ["html": "<html></html>"])
        #expect(outcome.images.count == 2)
        let id = try #require(outcome.result["fileId"]?.stringValue)
        #expect(uploads.file(id: id, appID: Sample.appID) != nil)

        let free = RenderPromotedPictureTool(picture: picture(reading: ["Free for a week"]), render: { _ in image })
        let refused = try await call(free, ["html": "<html></html>"])
        #expect(refused.result["status"] == "refused")
        let small = try await call(tool, ["imageBase64": .string(PromotedTestData.png(side: 512).base64EncodedString())])
        #expect(small.result["reason"]?.stringValue?.contains("1024 × 1024") == true)
        let none = try await call(tool, [:])
        #expect(none.result["status"] == "refused")
    }

    // MARK: - Stopping and order

    @Test func stoppingNamesThePromotion() async throws {
        let tool = ProposeStopPromotingTool(support: support, ledger: ledger)
        let content = Sample.live([Sample.annual, Sample.lifetime])
        let outcome = try await call(tool, ["productId": "lumen.lifetime", "why": "Nobody bought it here in 90 days."], content: content)
        #expect(outcome.result["status"] == "suggested")
        #expect(changes.changes.first?.requests.first.flatMap(PromotedPurchaseRemoval.init)?.promotionID == "promotion.\(Sample.lifetime.id)")
        let missing = try await call(tool, ["productId": "lumen.plus.monthly", "why": "Why."], content: content)
        #expect(missing.result["status"] == "refused")
    }

    @Test func anOrderNamesThemAllOnce() async throws {
        let tool = ProposePromotedOrderTool(support: support, ledger: ledger)
        let content = Sample.live([Sample.annual, Sample.lifetime])
        let missing = try await call(tool, ["productIds": ["lumen.lifetime"], "why": "Why."], content: content)
        #expect(missing.result["reason"]?.stringValue?.contains("Lumen Plus Annual") == true)
        let same = try await call(tool, ["productIds": ["lumen.plus.annual", "lumen.lifetime"], "why": "Why."], content: content)
        #expect(same.result["status"] == "unchanged")
        let twice = try await call(tool, ["productIds": ["lumen.lifetime", "lumen.lifetime", "lumen.plus.annual"], "why": "Why."], content: content)
        #expect(twice.result["status"] == "refused")
        let outcome = try await call(tool, ["productIds": ["lumen.lifetime", "lumen.plus.annual"], "why": "Lifetime sells most."], content: content)
        #expect(outcome.result["status"] == "suggested")
        #expect(changes.changes.first.flatMap(PromotedPurchaseChangeBuilder.order) == [Sample.lifetime, Sample.annual])
    }

    @Test func anotherAssistantsProposalStays() async throws {
        let file = try upload()
        let arguments: [String: JSONValue] = ["productId": "lumen.plus.annual", "fileId": .string(file.id), "why": "Why."]
        _ = try await call(propose, arguments, client: "Codex")
        let outcome = try await call(propose, arguments)
        #expect(outcome.result["status"] == "refused")
        #expect(changes.changes.first?.source == .assistant(client: "Codex"))
    }
}
#endif

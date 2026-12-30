//
//  PromotedPictureProTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Make the Picture… is Pro's, as event artwork is; the rest of Promoted
/// is free.
@MainActor
@Suite("Make the Picture… and Pro")
struct PromotedPictureProTests {
    private typealias Data = PromotedTestData

    private let changes = ChangeQueue()
    private let studio = PromotedPictureStudio()

    private func model(_ content: PromotedPurchasesContent) async -> PromotedPurchasesModel {
        let model = PromotedPurchasesModel(
            app: Data.app, services: FakePromotedServices(content), queue: changes, support: PromotedAppSupportStore(defaults: nil), studio: studio,
            ledger: PromotedPictureLedger(defaults: nil), folder: Data.folder(), changeApp: ChangeAppStore()
        )
        model.products = { Data.products }
        model.startAsk = { _, _ in .sent }
        await model.load()
        return model
    }

    private func freeGate() -> ProGate { ProGate(entitlements: Entitlements(store: FakeProStore())) }

    /// The paywall opens after the sheet has left.
    private func paywall(of gate: ProGate) async throws -> PaywallModel {
        for _ in 0..<100 where gate.paywall == nil { try await Task.sleep(for: .milliseconds(20)) }
        return try #require(gate.paywall)
    }

    @Test func withProTheAssistantStartsAndTheSheetStays() async {
        let model = await model(PromotedPurchasesContent())
        model.sheet = .promote(nil)
        model.makePicture(for: Data.annual, pro: ProGate(entitlements: Entitlements(store: FakeProStore(), override: true)))
        #expect(model.sheet == .promote(nil))
        #expect(studio.runs(for: Data.app.id).map(\.step) == [.making])
    }

    @Test func inFreeTheSheetLeavesForThePaywallAndComesBackAfterBuying() async throws {
        let model = await model(PromotedPurchasesContent())
        let gate = freeGate()
        model.sheet = .promote(nil)
        model.makePicture(for: Data.annual, pro: gate)
        #expect(model.sheet == nil, "One sheet at a time")
        let paywall = try await paywall(of: gate)
        #expect(paywall.context == .promotedPicture)
        #expect(studio.runs.isEmpty, "Nothing starts before Pro")
        await paywall.load()
        await paywall.buy()
        gate.finish(paywall, continues: true)
        #expect(model.sheet == .promote(Data.annual), "With the purchase that was chosen")
        #expect(studio.runs(for: Data.app.id).map(\.step) == [.making])
    }

    @Test func aPromotedOneComesBackToItsOwnSheet() async throws {
        let model = await model(Data.live([Data.annual]))
        let gate = freeGate()
        model.sheet = .edit(Data.annual)
        model.makePicture(for: Data.annual, pro: gate)
        let paywall = try await paywall(of: gate)
        await paywall.load()
        await paywall.buy()
        gate.finish(paywall, continues: true)
        #expect(model.sheet == .edit(Data.annual))
    }

    @Test func closingThePaywallMakesNothing() async throws {
        let model = await model(PromotedPurchasesContent())
        let gate = freeGate()
        model.makePicture(for: Data.annual, pro: gate)
        try await gate.finish(paywall(of: gate), continues: false)
        #expect(studio.runs.isEmpty)
        #expect(model.sheet == nil)
    }

    /// Pictures that were made before Pro ended can still be chosen.
    @Test func promotingWithYourOwnPictureNeedsNoPro() async {
        let model = await model(PromotedPurchasesContent())
        model.promote(Data.annual, picture: Data.file())
        #expect(changes.changes.count == 1)
    }
}

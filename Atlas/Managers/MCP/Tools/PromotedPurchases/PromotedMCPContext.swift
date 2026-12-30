//
//  PromotedMCPContext.swift
//  Atlas
//

import Foundation

/// One app's promoted purchases as the tools read them: what Pricing →
/// Promoted shows, with Review & Push on top.
@MainActor
struct PromotedMCPContext {
    let prices: MCPPriceCatalog
    let state: PromotedPurchasesState
    let support: PromotedAppSupportState
    let queue: PromotedPurchaseQueue

    var app: StoreApp { prices.app }
    var target: String { "\(app.name) · Pricing · Promoted" }

    func target(_ product: PricingProduct) -> String { "\(app.name) · \(product.name)" }

    static func load(
        app identifier: String, in workspace: MCPWorkspace, support: PromotedAppSupportStore, ledger: PromotedPictureLedger
    ) async throws -> PromotedMCPContext {
        let prices = try await MCPPriceCatalog.load(app: identifier, in: workspace)
        let app = prices.app
        let content: PromotedPurchasesContent
        do {
            content = try await workspace.services.promotedPurchases.content(for: app)
        } catch {
            throw MCPToolError.unavailable("Couldn’t read \(app.name)’s promoted purchases: \(error.localizedDescription)")
        }
        ledger.settle(content.versions.values.joined())
        let queue = PromotedPurchaseQueue(appID: app.id, queue: workspace.changes)
        let live = workspace.versions?.versions(for: app.id).first(where: \.state.isLive)?.versionString
        let supportState = support.state(for: app.id, liveVersion: live)
        return PromotedMCPContext(
            prices: prices,
            state: PromotedPurchasesState(
                content: content, queued: queue.waiting, isAppMissingCode: supportState.isMissing, replacedPictureIDs: ledger.pictureIDs
            ),
            support: supportState,
            queue: queue
        )
    }

    func product(for owner: PromotedPurchaseOwner) -> PricingProduct? {
        prices.catalog.products.first { !$0.isQueuedSubscription && PromotedPurchaseOwner(product: $0) == owner }
    }

    /// "Lumen Plus Annual", also for one the price catalog doesn't have.
    func name(of owner: PromotedPurchaseOwner) -> String {
        product(for: owner)?.name ?? state.content.promotion(of: owner)?.name ?? owner.id
    }

    func purchase(_ owner: PromotedPurchaseOwner) -> PromotedPurchaseChangeBuilder.Purchase {
        PromotedPurchaseChangeBuilder.Purchase(owner: owner, name: name(of: owner))
    }

    /// Someone else's change about the same thing, already waiting: the
    /// person's, or another assistant's. A tool never replaces it.
    func otherChange(_ kind: PromotedPurchaseChangeKind, _ owner: PromotedPurchaseOwner? = nil, source: ChangeSource) -> PendingChange? {
        queue.change(kind, owner).flatMap { $0.source == source ? nil : $0 }
    }
}

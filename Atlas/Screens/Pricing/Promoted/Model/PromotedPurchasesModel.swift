//
//  PromotedPurchasesModel.swift
//  Atlas
//

import Foundation
import Observation

/// Pricing → Promoted for one app: reads the promoted purchases, lays
/// Review & Push on top, and queues what the person does. Nothing reaches
/// App Store Connect from here.
@MainActor
@Observable
final class PromotedPurchasesModel {
    enum Reading: Equatable {
        case loading
        case loaded
        case failed(AppleErrorCopy)
    }

    let app: StoreApp
    let queue: PromotedPurchaseQueue
    let support: PromotedAppSupportStore
    let studio: PromotedPictureStudio
    let folder: PromotedPictureFolder
    let changeApp: ChangeAppStore
    private(set) var reading = Reading.loading
    private(set) var content = PromotedPurchasesContent()
    /// The row the keyboard moves.
    var selection: PromotedPurchaseOwner?
    var sheet: PromotedPurchaseSheet?
    /// Why Make the Picture… didn't start by itself: the prompt was copied,
    /// or the assistant is busy.
    var makeNotice: String?

    /// The app's purchases, as Pricing read them.
    var products: () -> [PricingProduct] = { [] }
    /// "$39.99", when it's known.
    var price: (PricingProduct) -> String? = { $0.basePriceText }
    /// The version on the App Store, "1.4".
    var liveVersion: () -> String? = { nil }
    /// Looks for the code in the app's project; nil without one.
    var scanProject: () async -> PromotedAppSupport.Scan? = { nil }
    /// Asks for the project folder; false when the person cancelled.
    var chooseProject: () -> Bool = { false }
    /// Sends Make the Picture… to the assistant.
    var startAsk: (WorkspaceAutopilotAsk, _ didNotStart: @escaping @MainActor () -> Void) -> AssistantAskStarter.Outcome? = { _, _ in nil }
    var client: () -> String = { MCPClientKind.claudeCode.title }
    /// The picture a sheet starts with: none.
    var makeDraft: () -> PromotedPictureDraft
    var showToast: (ToastMessage, _ undo: @escaping () -> Void) -> Void = { _, _ in }

    @ObservationIgnored private let services: any PromotedPurchasesServices
    @ObservationIgnored private let ledger: PromotedPictureLedger
    @ObservationIgnored private var hasLoaded = false
    /// Versions read for the sheet, by purchase.
    private var extraVersions: [PromotedPurchaseOwner: PurchaseVersionHistory] = [:]

    init(
        app: StoreApp, services: any PromotedPurchasesServices, queue: ChangeQueue, support: PromotedAppSupportStore = .shared,
        studio: PromotedPictureStudio = .shared, ledger: PromotedPictureLedger = .shared, folder: PromotedPictureFolder = .shared,
        changeApp: ChangeAppStore = .shared
    ) {
        self.app = app
        self.services = services
        self.queue = PromotedPurchaseQueue(appID: app.id, queue: queue)
        self.support = support
        self.studio = studio
        self.ledger = ledger
        self.folder = folder
        self.changeApp = changeApp
        makeDraft = { PromotedPictureDraft(app: app, folder: folder) }
    }

    // MARK: - What's there

    var supportState: PromotedAppSupportState { support.state(for: app.id, liveVersion: liveVersion()) }

    /// With the versions read for a purchase that's only added: its texts,
    /// and the picture App Store Connect has.
    var state: PromotedPurchasesState {
        var content = content
        for (owner, history) in extraVersions where content.versions[owner.key] == nil { content.versions[owner.key] = history.versions }
        return PromotedPurchasesState(
            content: content, queued: queue.waiting, isAppMissingCode: supportState.isMissing, replacedPictureIDs: ledger.pictureIDs
        )
    }

    var list: PromotedPurchaseList {
        PromotedPurchaseList(state: state, products: products(), locale: app.primaryLocale ?? "en-US", price: price)
    }

    /// The assistant's proposals waiting under Promoted, for the segment's
    /// count and the cards.
    var suggestions: [PendingChange] { queue.waiting.proposals }

    func product(for owner: PromotedPurchaseOwner) -> PricingProduct? {
        products().first { !$0.isQueuedSubscription && PromotedPurchaseOwner(product: $0) == owner }
    }

    func name(of owner: PromotedPurchaseOwner) -> String {
        product(for: owner)?.name ?? content.promotion(of: owner)?.name ?? owner.id
    }

    func purchase(_ owner: PromotedPurchaseOwner) -> PromotedPurchaseChangeBuilder.Purchase {
        PromotedPurchaseChangeBuilder.Purchase(owner: owner, name: name(of: owner))
    }

    // MARK: - Reading

    func loadIfNeeded() async {
        if !hasLoaded { await load() }
    }

    /// After ⌘R or a push: again, once it has been read.
    func reloadIfLoaded() async {
        if hasLoaded { await load() }
    }

    func load() async {
        if !hasLoaded { reading = .loading }
        do {
            let content = try await services.content(for: app)
            ledger.settle(content.versions.values.joined())
            self.content = content
            extraVersions = [:]
            hasLoaded = true
            reading = .loaded
            queue.dropSettled(content)
            queueDidChange()
            for owner in queue.waiting.added { await readHistory(of: owner) }
            await lookAtProject()
        } catch {
            guard !Task.isCancelled else { return }
            // What was read before stays; the first read says why it failed.
            if !hasLoaded {
                reading = .failed(AppleErrorCopy(String(localized: "Promoted purchases didn’t load.", comment: "kind:error"), error: error))
            }
        }
    }

    /// Something was taken back in Review & Push, or a purchase was added:
    /// the new order lists what there is now, or goes.
    func queueDidChange() {
        guard hasLoaded else { return }
        queue.reconcileOrder(current: content.order, names: name(of:))
    }

    /// The versions of a purchase that isn't promoted, for the picture App
    /// Store Connect may already have.
    func history(of owner: PromotedPurchaseOwner) -> PurchaseVersionHistory? {
        if content.versions[owner.key] != nil { return content.history(of: owner) }
        return extraVersions[owner]
    }

    func readHistory(of owner: PromotedPurchaseOwner) async {
        guard history(of: owner) == nil else { return }
        // Without an answer the sheet asks for a picture, which always works.
        let versions = await (try? services.versions(of: [owner])) ?? [:]
        guard !Task.isCancelled else { return }
        extraVersions[owner] = PurchaseVersionHistory(versions[owner.key] ?? [])
    }
}

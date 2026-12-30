//
//  PromotedPurchasesModel+MakePicture.swift
//  Atlas
//

import Foundation

/// Make the Picture…: asks the assistant for a few, and keeps them until
/// the person picks one.
extension PromotedPurchasesModel {
    func run(for owner: PromotedPurchaseOwner) -> PromotedPictureRun? {
        studio.run(appID: app.id, owner: owner)
    }

    /// The sheets' button. In Free the sheet leaves for Pro's paywall, whose
    /// continue button brings it back with the assistant at work.
    func makePicture(for owner: PromotedPurchaseOwner, pro: ProGate?) {
        guard !SampleGuide.stopsPictures(leave: { self.sheet = nil }) else { return }
        guard pro.isFree else {
            makePicture(for: owner)
            return
        }
        sheet = nil
        Task {
            // One sheet at a time: after this one has left.
            try? await Task.sleep(for: Self.sheetLeaves)
            pro.require(.promotedPicture) {
                self.sheet = self.pictureSheet(for: owner)
                self.makePicture(for: owner)
            }
        }
    }

    private static let sheetLeaves: Duration = .milliseconds(350)

    /// Where a purchase's picture is chosen: Edit… when it's promoted,
    /// Promote a Purchase… when it isn't yet.
    private func pictureSheet(for owner: PromotedPurchaseOwner) -> PromotedPurchaseSheet {
        state.isPromoted(owner) ? .edit(owner) : .promote(owner)
    }

    func makePicture(for owner: PromotedPurchaseOwner) {
        guard let product = product(for: owner) else { return }
        makeNotice = nil
        let client = client()
        let key = PromotedPictureRun.Key(appID: app.id, owner: owner)
        let detail = history(of: owner)?.versions.first?.text(preferring: app.primaryLocale ?? "en-US")?.detail
        let ask = WorkspaceAutopilotAsk(
            purpose: .promotedPicture(productID: product.productID),
            prompt: PromotedPicturePrompt.text(app: app.name, appID: app.id, purchase: product.name, productID: product.productID, detail: detail),
            subject: String(localized: "Picture for \(product.name)", comment: "kind:label · what the assistant is asked for"),
            done: String(localized: "Done. The pictures are in Pricing, under Promoted.", comment: "kind:toast")
        )
        // First, so a picture can't arrive before there's a place for it.
        let earlier = studio.run(appID: app.id, owner: owner)
        studio.begin(PromotedPictureRun(key: key, purchaseName: product.name, productID: product.productID, client: client, startedAt: .now))
        let outcome = startAsk(ask) { [weak self] in self?.studio.remove(key) }
        switch outcome {
        case .sent:
            break
        case .copied:
            studio.begin(PromotedPictureRun(
                key: key, purchaseName: product.name, productID: product.productID, client: client, startedAt: .now, isStartedByAtlas: false
            ))
            makeNotice = AssistantAskStarter.copiedText(client: client)
        case .busy, nil:
            studio.remove(key)
            if let earlier { studio.begin(earlier) }
            makeNotice = AssistantAsk.busyTitle(client: client)
        }
    }

    /// Stop waiting for pictures, or let go of those that arrived.
    func forgetPictures(of owner: PromotedPurchaseOwner) {
        makeNotice = nil
        studio.remove(PromotedPictureRun.Key(appID: app.id, owner: owner))
    }

    /// Choose a Picture… on the page's card: the purchase's own sheet.
    func choosePicture(from run: PromotedPictureRun) {
        sheet = pictureSheet(for: run.key.owner)
    }
}

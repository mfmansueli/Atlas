//
//  PushController+PromotedPurchases.swift
//  Atlas
//

import Foundation

// A promoted purchase's picture, the promotion itself, taking one away and
// the whole order: each is one queued request the push turns into the reads
// and writes it needs.
extension PushController {
    /// Sends `request` when it's one of these steps; false for any other.
    func sendPromotedPurchaseStep(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> Bool {
        if let picture = PromotedPicturePush(request) {
            try await send(picture, at: index, transport: transport)
            return true
        }
        if let create = PromotedPurchaseCreate(request) {
            let id = try await create.send(via: transport) { noteRequest($0) }
            update(index) { item in
                item.createdID = id
                item.createdIDs[PromotedPurchaseCreate.type] = id
            }
            return true
        }
        if let removal = PromotedPurchaseRemoval(request) {
            try await removal.send(via: transport) { noteRequest($0) }
            return true
        }
        guard let order = PromotedOrderWrite(request) else { return false }
        try await order.send(via: transport) { owner in
            queue.change(id: PromotedPurchaseChangeBuilder.changeID(.add, appID: order.appID, owner: owner)) != nil
        } note: { rateLimit in
            noteRequest(rateLimit)
        }
        return true
    }

    private func send(_ picture: PromotedPicturePush, at index: Int, transport: any PushTransport) async throws {
        defer { update(index) { $0.progressNote = nil } }
        let kind = picture.owner.kind
        let versionID = try await purchaseDraft(ownerType: kind.ownerType, ownerID: picture.owner.id, versionType: kind.versionType, transport: transport)
        let upload = PromotedPictureUpload(
            push: picture, transport: transport, reservedID: items[index].createdIDs[kind.imageType],
            note: { self.noteRequest($0) },
            progress: { note in self.update(index) { $0.progressNote = note } },
            reserved: { id in self.update(index) { $0.createdIDs[kind.imageType] = id } }
        )
        let sent = try await upload.send(versionID: versionID)
        update(index) { $0.createdIDs[kind.imageType] = sent.pictureID }
        if sent.wasRejected { PromotedPictureLedger.shared.note(uploaded: sent.pictureID) }
    }

    /// The version of a subscription or in-app purchase that takes edits,
    /// for its picture: the one its In-App Texts go into, found or made once
    /// per push for all of them.
    func purchaseDraft(ownerType: String, ownerID: String, versionType: String, transport: any PushTransport) async throws -> String {
        let write = InAppDraftWrite(ownerType: ownerType, ownerID: ownerID, localizationType: "", versionType: versionType, locale: "", attributes: [:])
        return try await slots.run("inAppDraft:\(write.ownerKey)") {
            if let refusal = inAppDraftRefusals[write.ownerKey] { throw refusal }
            if let known = inAppDrafts[write.ownerKey] { return known }
            do {
                let draft = try await write.editableVersion(via: transport)
                noteRequest(draft.rateLimit)
                inAppDrafts[write.ownerKey] = draft.versionID
                return draft.versionID
            } catch let refusal as InAppDraftRefusal {
                inAppDraftRefusals[write.ownerKey] = refusal
                throw refusal
            }
        }
    }
}

//
//  PriceChangePreviewStore.swift
//  Atlas
//

import Foundation
import Observation

/// What Apple said of the prices waiting in Review & Push, while the sheet
/// is open: one request per subscription for the prices it hasn't asked
/// about. A refusal or no answer leaves the line out, and isn't asked again.
@MainActor
@Observable
final class PriceChangePreviewStore {
    /// What Apple answered; nil for a price its answer leaves out.
    private var answers: [PriceChangeProposal: PriceChangePreviewType?] = [:]
    @ObservationIgnored private var asked: Set<PriceChangeProposal> = []

    /// Asks about the prices Apple hasn't answered for.
    func load(_ proposals: [PriceChangeProposal], via transport: (any PushTransport)?) async {
        guard let transport else { return }
        let missing = Dictionary(grouping: proposals.filter { !asked.contains($0) }, by: \.subscriptionID)
        for (subscriptionID, proposals) in missing.sorted(by: { $0.key < $1.key }) {
            asked.formUnion(proposals)
            let preview = PriceChangePreviewRequest(subscriptionID: subscriptionID, proposals: proposals)
            guard let response = try? await transport.send(preview.request) else {
                // Closed before Apple answered: the next time it opens asks.
                if Task.isCancelled { asked.subtract(proposals) }
                continue
            }
            let types = PriceChangePreviewRequest.types(in: response.data)
            for proposal in proposals {
                answers.updateValue(types[proposal.territoryID], forKey: proposal)
            }
        }
    }

    /// The line for a group's prices; nil until Apple answered for each.
    func line(for proposals: [PriceChangeProposal], keepsCurrentPrice: Bool) -> String? {
        var types: [String: PriceChangePreviewType] = [:]
        for proposal in proposals {
            guard let answer = answers[proposal] else { return nil }
            types[proposal.territoryID] = answer
        }
        return PriceChangePreviewText.line(for: types, keepsCurrentPrice: keepsCurrentPrice)
    }
}

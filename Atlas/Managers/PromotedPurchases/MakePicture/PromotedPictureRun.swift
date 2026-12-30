//
//  PromotedPictureRun.swift
//  Atlas
//

import Foundation

/// Make the Picture… for one purchase: what was asked, and the pictures
/// that arrived. Nothing is added to Review & Push until the person picks
/// one.
struct PromotedPictureRun: Codable, Hashable, Sendable, Identifiable {
    struct Key: Codable, Hashable, Sendable {
        var appID: StoreApp.ID
        var owner: PromotedPurchaseOwner
    }

    enum Step: String, Codable, Hashable, Sendable {
        /// The assistant is drawing.
        case making
        /// Pictures to choose from.
        case ready
        /// It ended without a picture.
        case failed
    }

    /// How many the assistant is asked for.
    static let expectedCount = 3

    var key: Key
    var purchaseName: String
    /// "lumen.plus.annual": how the assistant's session names it.
    var productID: String
    /// "Claude Code".
    var client: String
    var startedAt: Date
    var step: Step = .making
    var pictures: [PromotedPictureProposal] = []
    /// Atlas started the session that draws them, so it knows when it ends;
    /// false when the prompt was pasted somewhere else.
    var isStartedByAtlas = true
    /// How it ended, once the person saw it on the Promoted page; until
    /// then the menu bar has a line for it.
    var seenStep: Step?

    var id: Key { key }

    /// It ended, and the person hasn't seen how.
    var isNews: Bool { step != .making && seenStep != step }

    /// Being drawn as far as Atlas knows. A prompt pasted elsewhere has no
    /// session to end it, so it stops counting once it's quiet too long.
    func isWorking(at date: Date) -> Bool {
        guard step == .making else { return false }
        return isStartedByAtlas || date.timeIntervalSince(pictures.last?.arrivedAt ?? startedAt) < Self.quietLimit
    }

    static let quietLimit: TimeInterval = 20 * 60
}

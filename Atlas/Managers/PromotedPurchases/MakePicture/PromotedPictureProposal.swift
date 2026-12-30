//
//  PromotedPictureProposal.swift
//  Atlas
//

import Foundation

/// One picture the assistant made for a purchase, waiting to be picked. It
/// passed the same check a chosen file does.
struct PromotedPictureProposal: Codable, Hashable, Sendable, Identifiable {
    var file: PromotedPictureFile
    /// What it shows, in a few words: "A journal under a night sky".
    var idea: String
    var arrivedAt: Date

    var id: String { file.id }
}

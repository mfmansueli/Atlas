//
//  QueuedEncryptionDeclaration.swift
//  Atlas
//

import Foundation

/// The new declaration waiting in Review & Push: how the app uses
/// encryption and the document that goes with it.
struct QueuedEncryptionDeclaration: Hashable, Sendable {
    var description: String
    var document: ChosenReviewerFile?
}

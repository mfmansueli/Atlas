//
//  DraftSubmissionProblem.swift
//  Atlas
//

import Foundation

/// Why something couldn't be taken out of a draft submission.
struct DraftSubmissionProblem: Hashable, Sendable {
    var itemID: DraftSubmissionItem.ID
    /// What to read, then Apple's own words under Details.
    var text: String

    init(itemID: DraftSubmissionItem.ID, error: any Error) {
        self.itemID = itemID
        text = AppleErrorCopy(
            String(localized: "It’s still in the draft submission.", comment: "kind:error · Take Out of Draft didn’t work"), error: error
        ).text
    }
}

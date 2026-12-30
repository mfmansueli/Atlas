//
//  SubmitContent+Inside.swift
//  Atlas
//

import Foundation

// What's inside a review Apple has, and Take It Out's question.
extension SubmitContent {
    static func inside(_ submission: VersionSubmission, facts: SubmitFacts) -> SubmitContent {
        SubmitInsideBuilder(facts: facts, submission: submission).content
    }
}

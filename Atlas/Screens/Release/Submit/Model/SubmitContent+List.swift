//
//  SubmitContent+List.swift
//  Atlas
//

import Foundation

// The list: everything ready, checked, with what's missing on top and what
// Apple already has before it (README-DS §21).
extension SubmitContent {
    static func list(_ facts: SubmitFacts) -> SubmitContent {
        SubmitListBuilder(facts: facts).content
    }
}

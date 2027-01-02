//
//  VersionStatusSummary+Preparing.swift
//  Atlas
//

import Foundation

/// The sidebar's version card before submitting (README-DS §19): the same
/// thing the Overview's card says, in two words.
extension VersionStatusSummary {
    /// What the version still needs, as the Overview counts it.
    struct Needs: Hashable, Sendable {
        /// No build is ready.
        var build = false
        /// Apple has one and is still processing it.
        var isProcessingBuild = false
        /// Apple's questions without an answer.
        var answers = 0
        /// Every question is answered and none is saved.
        var hasAnswersToSave = false
        /// What else stops the submission.
        var others = 0
        /// Apple may reject it.
        var hasRisks = false
    }

    func preparing(_ needs: Needs) -> VersionStatusSummary {
        var summary = self
        summary.action = .submit
        summary.tone = .warning
        if needs.build {
            summary.text = needs.isProcessingBuild
                ? String(localized: "Processing build", comment: "kind:status · the sidebar’s version card, Apple has the build and isn’t done with it")
                : String(localized: "Needs a build", comment: "kind:status · the sidebar’s version card")
            summary.tone = .neutral
            summary.action = nil
        } else if needs.answers > 0, needs.others == 0 {
            summary.text = needs.answers == 1
                ? String(localized: "1 answer left", comment: "kind:status · version card, answers that stop the submission")
                : String(localized: "\(needs.answers) answers left", comment: "kind:status · version card, answers that stop the submission")
            summary.action = .answer
        } else if needs.others > 0 {
            let things = needs.others + (needs.answers > 0 || needs.hasAnswersToSave ? 1 : 0)
            summary.text = things == 1
                ? String(localized: "1 thing left", comment: "kind:status · the sidebar’s version card, what stops the submission")
                : String(localized: "\(things) things left", comment: "kind:status · the sidebar’s version card, what stops the submission")
        } else if needs.hasAnswersToSave {
            summary.text = String(localized: "Answers not saved", comment: "kind:status · the sidebar’s version card")
            summary.action = .answer
        } else {
            summary.tone = .active
            summary.text = needs.hasRisks
                ? String(localized: "Can be submitted", comment: "kind:status · the sidebar’s version card, though Apple may reject it")
                : String(localized: "Ready to submit", comment: "kind:status · the sidebar’s version card")
        }
        return summary
    }
}

//
//  OverviewSheets.swift
//  Atlas
//

import Foundation
import Observation

/// The sheets the Overview opens over itself, one at a time.
@MainActor
@Observable
final class OverviewSheets {
    /// Apple's questions, one at a time.
    var questions: OverviewQuestionsModel?
    /// The link App Review can't open.
    var link: OverviewLinkModel?
    /// The earlier screenshots or texts, before they come back.
    var restoring: ResultRestorePlan?
    /// Where App Review's message is pasted.
    var pastesMessage = false
}

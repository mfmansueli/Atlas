//
//  OverviewRowAction.swift
//  Atlas
//

import Foundation

/// What a row of the Overview does: answer Apple's questions, fix it here,
/// or go where it's done.
enum OverviewRowAction: Hashable, Sendable {
    /// Opens the questions, one at a time.
    case answerQuestions
    /// Opens the sheet that fixes a link.
    case editLink(OverviewLinkFix)
    /// The Submit sheet, a section or Review & Push.
    case destination(SubmissionBlocker.Destination)
    /// What the menu bar and the lower list do.
    case effect(NextUpEffect)
    /// A step of the grow plan.
    case planStep(GrowPlanStep.ID, GrowPlanStepAction)
    /// Asks before the earlier screenshots, texts or prices come back.
    case restore(MeasuredChange.ID)
    /// Shows a branch waiting for its build.
    case showChange(ChangeAppLink.ID)
    /// The Submit sheet, on the list or on what's inside a review.
    case submit(SubmitIntent)
    /// Sends a rejected version to Apple again.
    case submitAgain
    /// Opens App Store Connect in the browser.
    case appStoreConnect
}

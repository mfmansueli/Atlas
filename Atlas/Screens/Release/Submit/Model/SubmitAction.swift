//
//  SubmitAction.swift
//  Atlas
//

import Foundation

/// What a button of the Submit sheet does.
enum SubmitAction: Hashable, Sendable {
    /// A row's checkbox.
    case toggle(String)
    /// "Read Them…": Review & Push on the app's changes.
    case readChanges
    case changeBuild
    case changeRelease
    /// A row's one fix, on its page.
    case fix(SubmissionBlocker.Destination)
    /// "Show": the Overview, where what Apple may reject is listed.
    case showRisks
    /// "Finish 1.4": the version's questions, else what it misses.
    case finishVersion
    /// "Open": what's inside one of Apple's reviews.
    case showInside(VersionSubmission.ID)
    case back
    /// "Take It Out…", which asks first.
    case askTakeOut(VersionSubmission.ID, ReviewSubmissionItem.ID)
    case takeOut(VersionSubmission.ID, ReviewSubmissionItem.ID)
    /// "Read the Message": Apple's words are in App Store Connect.
    case readMessage
    case cancelSubmission(VersionSubmission.ID)
    case submitAgain(VersionSubmission.ID)
    case submit
    case close
}

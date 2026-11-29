//
//  WorkspaceNavigator+Submission.swift
//  Atlas
//

import Foundation

// Where a submission blocker is fixed (`SubmissionBlocker.Destination`),
// for the version card and the Submit sheet, in the app that shows.
extension WorkspaceNavigator {
    /// Opens the Submit sheet, the section on the page or language that
    /// fixes it, or Review & Push on the app's changes.
    func open(_ destination: SubmissionBlocker.Destination) {
        switch destination {
        case .submitSheet: isSubmitPresented = true
        case let .section(section, intent): open(section, intent: intent)
        case .reviewPush: isReviewPresented = true
        }
    }
}

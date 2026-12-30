//
//  WorkspaceNavigator+Submission.swift
//  Atlas
//

import Foundation

// The Submit sheet, and where a submission blocker is fixed
// (`SubmissionBlocker.Destination`), in the app that shows.
extension WorkspaceNavigator {
    var isSubmitPresented: Bool {
        get { submitIntent != nil }
        set {
            if !newValue { submitIntent = nil } else if submitIntent == nil { submitIntent = .version }
        }
    }

    /// Every way to submit opens the same sheet; `intent` says where it
    /// starts.
    func openSubmit(_ intent: SubmitIntent = .version) {
        submitIntent = intent
    }

    /// Called when the Submit sheet closed: Fix… opens its page, Show the
    /// Overview's version card, Read Them… Review & Push, which comes back
    /// to the list.
    func submitDidClose() {
        guard let exit = submitExit else { return }
        submitExit = nil
        switch exit {
        case .close: break
        case let .place(destination): open(destination)
        case .changes:
            submitAfterReview = .list
            openReview(on: .toPush)
        case .risks: openVersion(nil)
        }
    }

    /// Opens the Submit sheet, the section on the page or language that
    /// fixes it, or Review & Push on the app's changes.
    func open(_ destination: SubmissionBlocker.Destination) {
        switch destination {
        case .submitSheet: openSubmit()
        case let .section(section, intent): open(section, intent: intent)
        case .reviewPush: isReviewPresented = true
        }
    }
}

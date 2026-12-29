//
//  OverviewVersionButton.swift
//  Atlas
//

import Foundation

/// A button of the version card. One at most is Primary: the page's only
/// filled blue.
struct OverviewVersionButton: Identifiable, Hashable, Sendable {
    enum Action: Hashable, Sendable {
        case answerQuestions
        case submit
        case submitAgain
        case release(ReleaseAction)
        case openAppStoreConnect
        case pasteMessage
        case newVersion
        case openXcode
        case open(SubmissionBlocker.Destination)
    }

    /// The identifier's last part: "overview.version.answer".
    var id: String
    var title: String
    var action: Action
    var isPrimary = false
    var isEnabled = true
}

//
//  SubmitCheck.swift
//  Atlas
//

import Foundation

/// One line of the Submit sheet's "Goes with this submission" that Atlas
/// checks: Screenshots, App Review information, Age Rating, App
/// Compliance. Each has its own mark and opens the page that fixes it.
struct SubmitCheck: Identifiable, Hashable, Sendable {
    enum State: Hashable, Sendable {
        /// There and fine.
        case ready
        /// Missing: Submit stays off until it's there, except for App
        /// Compliance, which stops sales in some countries, not App Review
        /// (`SubmissionBlocker.stopsSubmit`).
        case missing
        /// Not read yet, so Atlas can't say; it stops nothing.
        case notChecked
    }

    var id: String
    var title: String
    var detail: String
    var state: State
    var destination: SubmissionBlocker.Destination

    /// VoiceOver: name, state, then the detail.
    var accessibilityText: String {
        let state = switch state {
        case .ready: String(localized: "ready", comment: "kind:accessibility-label · a Submit sheet check")
        case .missing: String(localized: "missing")
        case .notChecked: String(localized: "not checked", comment: "kind:accessibility-label · a Submit sheet check")
        }
        return "\(title), \(state). \(detail)"
    }
}

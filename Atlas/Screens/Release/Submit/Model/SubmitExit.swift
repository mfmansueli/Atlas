//
//  SubmitExit.swift
//  Atlas
//

import Foundation

/// How the Submit sheet closes: one sheet can't open over another, so what
/// comes next waits until it's gone.
enum SubmitExit: Hashable, Sendable {
    case close
    /// Fix…: the page where it's fixed.
    case place(SubmissionBlocker.Destination)
    /// Read Them…: Review & Push, and the list again after it.
    case changes
    /// Show: the Overview's version card, with what Apple may reject.
    case risks
}

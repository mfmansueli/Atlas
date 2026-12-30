//
//  SubmitIntent.swift
//  Atlas
//

import Foundation

/// Why the Submit sheet opens, which decides where it starts.
enum SubmitIntent: Hashable, Sendable {
    /// Submit… on the version (Overview, the sidebar): the questions that
    /// are still open come first.
    case version
    /// The list as it is: "3 more things can go without 1.4".
    case list
    /// Submit for Review… on a product page or an event: the list, with
    /// that one checked (`ReviewItem.id`).
    case item(String)
    /// See What's Inside: the review with the version, else the one given.
    case inside(VersionSubmission.ID?)
}

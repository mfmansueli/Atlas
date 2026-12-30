//
//  SubmitButton.swift
//  Atlas
//

import Foundation

/// A button of the Submit sheet's footer.
struct SubmitButton: Identifiable, Hashable, Sendable {
    enum Role: Hashable, Sendable {
        /// The one filled blue button.
        case primary
        case secondary
        /// Red text: it takes something back.
        case destructive
    }

    var id: String
    var title: String
    var role: Role
    var action: SubmitAction
    var isEnabled = true
}

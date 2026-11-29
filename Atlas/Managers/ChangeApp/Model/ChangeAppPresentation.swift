//
//  ChangeAppPresentation.swift
//  Atlas
//

import Foundation

/// The Change the App… sheet the workspace shows (board 100): what it asks
/// to change and, once started, the change it follows.
struct ChangeAppPresentation: Identifiable, Hashable, Sendable {
    var request: ChangeAppRequest
    var linkID: ChangeAppLink.ID?

    var id: String {
        request.findingID ?? request.planStepID ?? request.title
    }
}

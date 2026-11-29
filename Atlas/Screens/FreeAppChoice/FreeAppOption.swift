//
//  FreeAppOption.swift
//  Atlas
//

import Foundation

/// One app on “Which app is yours to manage on Free?” (board 102): its
/// icon and name, and how many things wait for the person in it.
struct FreeAppOption: Identifiable, Hashable, Sendable {
    let id: StoreApp.ID
    let name: String
    var icon: AppIcon?
    /// Suggestions, answers and replies waiting, as the app menu counts
    /// them; nil while they're unknown.
    var waitingCount: Int?

    init(app: StoreApp, waitingCount: Int?) {
        id = app.id
        name = app.name
        icon = app.icon
        self.waitingCount = waitingCount
    }
}

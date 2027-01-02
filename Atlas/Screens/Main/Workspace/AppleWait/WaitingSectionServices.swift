//
//  WaitingSectionServices.swift
//  Atlas
//

import Foundation

/// Each section's services that wait for Apple
/// (`WorkspaceServices.waiting(as:)`), made once while the app is open, so
/// the sections aren't handed new ones each time the window draws.
@MainActor
final class WaitingSectionServices {
    private var made: [AppWorkspaceSection: WorkspaceServices] = [:]

    func services(_ services: WorkspaceServices, as section: AppWorkspaceSection) -> WorkspaceServices {
        if let services = made[section] { return services }
        let waiting = services.waiting(as: section)
        made[section] = waiting
        return waiting
    }
}

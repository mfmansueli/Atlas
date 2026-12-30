//
//  NeedsTeamKeyCopy.swift
//  Atlas
//

import Foundation

/// The words around an own key that aren't about one page.
enum NeedsTeamKeyCopy {
    /// Under a view's name in its row, while its content needs one.
    static let status = String(localized: "Needs a team key", comment: "kind:status · a view your own key can’t read")
    static let addTeamKey = String(localized: "Add a Team Key…", comment: "kind:button")
    static let copyMessage = String(localized: "Copy a Message for Your Admin", comment: "kind:button")
    static let copied = String(localized: "Message copied. It says how to make the key.", comment: "kind:toast")
    /// On top of a page after Apple refused a change.
    static func readOnly(_ roles: [AppleRole]) -> String {
        String(
            localized: "Your role can’t change this page. It takes \(AppleRoleNeed(roles: roles, keyKind: .individual).names).",
            comment: "kind:banner · a page where Apple refused a change with your own key; the roles that can, “Admin, App Manager or Marketing”"
        )
    }
}

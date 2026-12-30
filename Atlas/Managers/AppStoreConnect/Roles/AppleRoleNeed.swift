//
//  AppleRoleNeed.swift
//  Atlas
//

import Foundation

/// The roles a refused request takes, and the kind of key it went with: a
/// team key is replaced by one with another role, while a person's own key
/// follows the role they have in App Store Connect.
struct AppleRoleNeed: Hashable, Sendable {
    var roles: [AppleRole]
    var keyKind: AppStoreConnectKeyKind

    init(roles: [AppleRole], keyKind: AppStoreConnectKeyKind) {
        self.roles = roles
        self.keyKind = keyKind
    }

    init(method: String, path: String, keyKind: AppStoreConnectKeyKind) {
        self.init(roles: AppleRole.able(toSend: method, path: path), keyKind: keyKind)
    }

    /// What to do: "This key can’t do that. Use a key with the Admin or
    /// Customer Support role."
    var step: String {
        switch keyKind {
        case .team:
            String(
                localized: "This key can’t do that. Use a key with the \(names) role.",
                comment: "kind:error · Apple refused a team key; the roles that can, “Admin or Customer Support”"
            )
        case .individual:
            String(
                localized: "Your role can’t do that. It takes \(names).",
                comment: "kind:error · Apple refused the person’s own key; the roles that can, “Account Holder, Admin or Customer Support”"
            )
        }
    }

    /// "Admin or Customer Support". A team key can't be the Account
    /// Holder's, so it isn't offered for one.
    var names: String {
        roles.filter { keyKind == .individual || $0 != .accountHolder }.map(\.title).formatted(.list(type: .or))
    }
}

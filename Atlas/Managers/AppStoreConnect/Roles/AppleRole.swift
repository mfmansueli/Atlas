//
//  AppleRole.swift
//  Atlas
//

import Foundation

/// A role in App Store Connect, as Apple's Help names it under "Required
/// role". A team key has one of them, except Account Holder; a person's own
/// key does what the person's roles do.
enum AppleRole: String, CaseIterable, Hashable, Sendable {
    case accountHolder
    case admin
    case appManager
    case customerSupport
    case developer
    case finance
    case marketing
    case sales

    var title: String {
        switch self {
        case .accountHolder: String(localized: "Account Holder", comment: "kind:label · a role in App Store Connect")
        case .admin: String(localized: "Admin", comment: "kind:label · a role in App Store Connect")
        case .appManager: String(localized: "App Manager", comment: "kind:label · a role in App Store Connect")
        case .customerSupport: String(localized: "Customer Support", comment: "kind:label · a role in App Store Connect")
        case .developer: String(localized: "Developer", comment: "kind:label · a role in App Store Connect")
        case .finance: String(localized: "Finance", comment: "kind:label · a role in App Store Connect")
        case .marketing: String(localized: "Marketing", comment: "kind:label · a role in App Store Connect")
        case .sales: String(localized: "Sales", comment: "kind:label · a role in App Store Connect")
        }
    }
}

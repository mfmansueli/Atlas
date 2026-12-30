//
//  DataProtectionKeychain.swift
//  Atlas
//

import Foundation
import Security

/// Whether this build can use the Mac's data protection keychain, and the
/// place its items are kept in.
enum DataProtectionKeychain {
    /// It takes an application identifier authorized by a provisioning
    /// profile, which is also the access group items go to, so no keychain
    /// access group is asked for. TestFlight and App Store builds have one;
    /// a build signed to run on this Mac doesn't and keeps the login
    /// keychain, as does the unit tests' host.
    static let isAvailable: Bool = {
        #if DEBUG
        if UnitTestHost.isRunning { return false }
        #endif
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        let identifier = SecTaskCopyValueForEntitlement(task, "com.apple.application-identifier" as CFString, nil) as? String
        return identifier?.isEmpty == false
    }()

    /// Where a service's items are kept by this build.
    static func place(service: String, label: String) -> any KeychainPlace {
        let login = KeychainItems(service: service, label: label)
        guard isAvailable else { return login }
        return MovingKeychainItems(from: login, to: KeychainItems(service: service, label: label, usesDataProtection: true))
    }
}

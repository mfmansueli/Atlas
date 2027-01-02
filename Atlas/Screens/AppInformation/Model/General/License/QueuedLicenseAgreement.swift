//
//  QueuedLicenseAgreement.swift
//  Atlas
//

import Foundation

/// What a change waiting in Review & Push makes of the license agreement.
enum QueuedLicenseAgreement: Hashable, Sendable {
    /// Back to Apple's standard agreement.
    case standard
    case custom(CustomLicenseAgreement)
}

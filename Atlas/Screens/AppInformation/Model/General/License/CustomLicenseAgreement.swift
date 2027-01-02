//
//  CustomLicenseAgreement.swift
//  Atlas
//

import Foundation

/// The app's own license agreement: its text, one for every language, and
/// the countries it's for. Everywhere else Apple's standard agreement
/// applies.
struct CustomLicenseAgreement: Hashable, Sendable {
    /// Plain text: Apple keeps line breaks and nothing else.
    var text: String
    /// Alpha-3, as App Store Connect lists its territories.
    var territoryIDs: Set<String>

    var hasText: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// Apple takes HTML out of the agreement: "<b>", "</p>", "<br/>".
    var hasHTML: Bool { text.contains(/<\/?[A-Za-z][^<>]*>/) }

    /// Why it can't go to App Store Connect yet.
    var problem: String? {
        if !hasText {
            return String(localized: "Write your agreement, or go back to Apple’s.", comment: "kind:error · App Information, your own license agreement")
        }
        if territoryIDs.isEmpty {
            return String(localized: "Choose at least one country for your agreement.", comment: "kind:error · App Information, your own license agreement")
        }
        return nil
    }

    /// Apple's least an agreement of your own has to say.
    static let minimumTermsURL = "https://www.apple.com/legal/internet-services/itunes/dev/minterms/"
    /// What people agree to without one.
    static let standardAgreementURL = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
}

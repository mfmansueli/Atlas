//
//  AppReviewField.swift
//  Atlas
//

import Foundation

/// A field of the App Review page, with the `appStoreReviewDetails`
/// attribute that stores it.
enum AppReviewField: String, CaseIterable, Identifiable, Hashable, Sendable {
    case firstName
    case lastName
    case phone
    case email
    case signInRequired
    case userName
    case password
    case notes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .firstName: String(localized: "First name")
        case .lastName: String(localized: "Last name")
        case .phone: String(localized: "Phone")
        case .email: String(localized: "Email")
        case .signInRequired: String(localized: "Sign-in required")
        case .userName: String(localized: "User name")
        case .password: String(localized: "Password")
        case .notes: String(localized: "Notes for the reviewer")
        }
    }

    var apiKey: String {
        switch self {
        case .firstName: "contactFirstName"
        case .lastName: "contactLastName"
        case .phone: "contactPhone"
        case .email: "contactEmail"
        case .signInRequired: "demoAccountRequired"
        case .userName: "demoAccountName"
        case .password: "demoAccountPassword"
        case .notes: "notes"
        }
    }

    static func field(apiKey: String) -> AppReviewField? {
        allCases.first { $0.apiKey == apiKey }
    }

    /// The notes' limit in App Store Connect: "The Notes field can contain
    /// up to 4000 bytes", so an accented letter counts twice.
    static let notesLimit = ListingTextLimit(4000, unit: .bytes)

    /// Why App Store Connect wouldn't take `text` in this field; nil when
    /// it would, or when it's empty. The page, a change in Review & Push and
    /// an assistant's suggestion all check with it.
    func problem(in text: String) -> String? {
        switch self {
        case .notes:
            let count = Self.notesLimit.count(text)
            guard count > Self.notesLimit.maximum else { return nil }
            return String(
                localized: "Notes are \(count.formatted()) bytes; App Store Connect takes \(Self.notesLimit.maximum.formatted()). Accented letters count twice.",
                comment: "kind:error · notes for App Review over Apple’s limit"
            )
        case .phone:
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !Self.isInternationalPhone(text) else { return nil }
            return String(
                localized: "Start the phone with + and the country code, like +1 408 555 0100.",
                comment: "kind:error · App Review contact’s phone"
            )
        default:
            return nil
        }
    }

    /// Apple: "Enter the phone number in international format, including a
    /// plus sign (+) followed by the country code — the field doesn't accept
    /// numbers-only entry." The shortest number with its code has 7 digits.
    static func isInternationalPhone(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.wholeMatch(of: /\+[1-9][0-9 ().\-]*/) != nil else { return false }
        return trimmed.count(where: \.isNumber) >= 7
    }
}

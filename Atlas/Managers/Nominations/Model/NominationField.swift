//
//  NominationField.swift
//  Atlas
//

import Foundation

/// A part of a nomination someone can change, for "what changed" lines and
/// suggestions.
enum NominationField: String, CaseIterable, Hashable, Codable, Sendable {
    case type
    case name
    case description
    case dates
    case devices
    case languages
    case countries
    case preOrder
    case events
    case materials
    case notes
    case apps

    /// Apple keeps the type and the apps as they were submitted.
    func isLocked(in state: NominationState) -> Bool {
        switch state {
        case .draft: false
        case .submitted: self == .type || self == .apps
        case .archived: true
        }
    }

    /// The longest text Apple takes (App Store Connect Help, "Nominations
    /// template"); nil for what isn't a text.
    var limit: ListingTextLimit? {
        switch self {
        case .name: ListingTextLimit(60)
        case .description: ListingTextLimit(1000)
        case .notes: ListingTextLimit(500)
        default: nil
        }
    }

    /// The most Apple takes of it: 10 apps with the open one, 25 In-App
    /// Events, 5 links; nil for the rest.
    var maximumCount: Int? {
        switch self {
        case .apps: 10
        case .events: 25
        case .materials: 5
        default: nil
        }
    }

    var title: String {
        switch self {
        case .type: String(localized: "Type", comment: "kind:field-label")
        case .name: String(localized: "Name", comment: "kind:field-label")
        case .description: String(localized: "Description", comment: "kind:field-label")
        case .dates: String(localized: "Dates", comment: "kind:field-label")
        case .devices: String(localized: "Devices", comment: "kind:field-label")
        case .languages: String(localized: "Languages", comment: "kind:field-label")
        case .countries: String(localized: "Countries and regions", comment: "kind:field-label")
        case .preOrder: String(localized: "Pre-order", comment: "kind:field-label")
        case .events: String(localized: "Linked In-App Events", comment: "kind:field-label")
        case .materials: String(localized: "Materials", comment: "kind:field-label")
        case .notes: String(localized: "Notes for the editorial team", comment: "kind:field-label")
        case .apps: String(localized: "Apps", comment: "kind:field-label")
        }
    }
}

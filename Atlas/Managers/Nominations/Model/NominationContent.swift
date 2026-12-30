//
//  NominationContent.swift
//  Atlas
//

import Foundation

/// What a nomination tells Apple's editors: everything `POST` and `PATCH
/// /v1/nominations` send, checked against Apple's limits
/// (`NominationField.limit` and `maximumCount`).
struct NominationContent: Hashable, Codable, Sendable {
    var name = ""
    var type: NominationType?
    var description = ""
    /// The first day it's on the App Store (required).
    var publishStart: Date?
    /// The last day, if it ends.
    var publishEnd: Date?
    var devices: [NominationDevice] = []
    /// App Store Connect locale codes, e.g. `en-US`.
    var locales: [String] = []
    /// App Store Connect territory IDs (`USA`…); empty is every country or
    /// region.
    var territories: [String] = []
    var launchInSelectMarketsFirst = false
    var preOrderEnabled = false
    /// The linked In-App Events' IDs.
    var eventIDs: [String] = []
    /// Links to a video, deck or mockups: Apple takes links, not files.
    var materials: [String] = []
    var notes = ""
    /// The account's apps it covers; the open app always among them.
    var appIDs: [String] = []

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedDescription: String { description.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedNotes: String { notes.trimmingCharacters(in: .whitespacesAndNewlines) }

    var isEverywhere: Bool { territories.isEmpty }

    /// What's missing before it can go to App Store Connect, in the
    /// nomination's order: "a type", "a name"…
    var missing: [String] {
        var missing: [String] = []
        if type == nil { missing.append(String(localized: "a type", comment: "kind:other")) }
        if trimmedName.isEmpty { missing.append(String(localized: "a name", comment: "kind:other")) }
        if trimmedDescription.isEmpty { missing.append(String(localized: "a description", comment: "kind:other")) }
        if publishStart == nil { missing.append(String(localized: "a start date", comment: "kind:other")) }
        if appIDs.isEmpty { missing.append(String(localized: "an app", comment: "kind:other")) }
        return missing
    }

    func text(_ field: NominationField) -> String {
        switch field {
        case .name: trimmedName
        case .description: trimmedDescription
        case .notes: trimmedNotes
        default: ""
        }
    }

    private func count(_ field: NominationField) -> Int {
        switch field {
        case .apps: Set(appIDs).count
        case .events: eventIDs.count
        case .materials: materials.count
        default: 0
        }
    }

    /// Why `field` is over Apple's limit; nil when it isn't.
    func limitProblem(_ field: NominationField) -> String? {
        if let limit = field.limit, limit.isExceeded(by: text(field)) {
            return String(
                localized: "\(field.title): \(limit.count(text(field)).formatted()) characters. Apple takes \(limit.maximum.formatted()) at most.",
                comment: "kind:error · a nomination’s text, e.g. “Name: 74 characters. Apple takes 60 at most.”"
            )
        }
        if let maximum = field.maximumCount, count(field) > maximum {
            return String(
                localized: "\(field.title): \(count(field)). Apple takes \(maximum) at most.",
                comment: "kind:error · a nomination’s links, events or apps, e.g. “Materials: 6. Apple takes 5 at most.”"
            )
        }
        return nil
    }

    /// The fields over Apple's limits, in the nomination's order.
    var overLimit: [NominationField] {
        NominationField.allCases.filter { limitProblem($0) != nil }
    }

    /// Whole days from `now` to the start, in this Mac's calendar; nil
    /// without a start date.
    func daysUntilStart(now: Date, calendar: Calendar = .current) -> Int? {
        guard let publishStart else { return nil }
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: publishStart)).day
    }

    func startHasPassed(now: Date, calendar: Calendar = .current) -> Bool {
        (daysUntilStart(now: now, calendar: calendar) ?? 0) < 0
    }

    /// Why it can't go to App Store Connect, each saying how to fix it;
    /// empty when it can. Used by the page's buttons and by
    /// `propose_nomination`'s refusal. `submitted` is what Apple already
    /// has: a start date that has passed since is no problem there.
    func problems(now: Date, submitted: NominationContent? = nil, calendar: Calendar = .current) -> [String] {
        var problems: [String] = []
        let missing = missing
        if !missing.isEmpty {
            problems.append(String(localized: "Add \(missing.formatted(.list(type: .and))).", comment: "kind:error"))
        }
        if publishStart != submitted?.publishStart, startHasPassed(now: now, calendar: calendar) {
            problems.append(String(localized: "The start date has passed. Pick one that hasn’t.", comment: "kind:error"))
        }
        if let publishStart, let publishEnd, publishEnd < publishStart {
            problems.append(String(localized: "The end date is before the start date.", comment: "kind:error"))
        }
        for link in materials where !NominationLink.isValid(link) {
            problems.append(String(localized: "“\(link)” isn’t a full link. Use one that starts with https://.", comment: "kind:error"))
        }
        problems += overLimit.compactMap(limitProblem)
        return problems
    }

    /// The fields that differ from `other`, in the nomination's order.
    func changedFields(from other: NominationContent) -> [NominationField] {
        let differs: [(NominationField, Bool)] = [
            (.type, type != other.type),
            (.name, trimmedName != other.trimmedName),
            (.description, trimmedDescription != other.trimmedDescription),
            (.dates, publishStart != other.publishStart || publishEnd != other.publishEnd),
            (.devices, Set(devices) != Set(other.devices)),
            (.languages, Set(locales) != Set(other.locales)),
            (.countries, Set(territories) != Set(other.territories) || launchInSelectMarketsFirst != other.launchInSelectMarketsFirst),
            (.preOrder, preOrderEnabled != other.preOrderEnabled),
            (.events, eventIDs != other.eventIDs),
            (.materials, materials != other.materials),
            (.notes, trimmedNotes != other.trimmedNotes),
            (.apps, Set(appIDs) != Set(other.appIDs)),
        ]
        return differs.filter(\.1).map(\.0)
    }
}

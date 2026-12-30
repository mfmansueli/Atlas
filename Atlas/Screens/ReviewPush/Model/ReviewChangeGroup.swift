//
//  ReviewChangeGroup.swift
//  Atlas
//

import Foundation

/// One heading in the review sheet, e.g. "Subscription Pricing · Lumen Plus
/// Annual" or "Store Page · Polish (new)", with its schedule line and its
/// changes in the order made.
struct ReviewChangeGroup: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var section: AppWorkspaceSection
    /// The subscription ID of a price group, for the schedule's "Edit…".
    var groupID: String?
    var note: String?
    var changes: [PendingChange]
    /// The queue's versions that are only created for something else in it:
    /// rows, and not counted (`ChangeCount`).
    var versionSteps: Set<PendingChange.ID> = []

    /// The line under the heading: a price group's says when all its prices
    /// start and what that means for the people subscribed.
    var shownNote: String? { PriceSchedule.groupNote(for: changes) ?? waysToPayNote ?? note }

    /// The line's symbol: most say when; App Tags' and Ways to Pay's say
    /// what may happen.
    var noteSymbol: String { isWaysToPay || changes.contains { $0.appTag != nil } ? "info.circle" : "calendar" }

    /// Whether "Edit…" beside the line opens the day its prices start.
    /// Ways to Pay has its own page for that.
    var editsSchedule: Bool { section == .subscriptionPricing && !isWaysToPay }

    private var isWaysToPay: Bool { changes.contains { $0.waysToPay != nil } }

    /// What every way to pay in it does, each said once: whichever was
    /// queued first may have nothing to say.
    private var waysToPayNote: String? {
        var notes: [String] = []
        for note in changes.filter({ $0.waysToPay != nil }).compactMap(\.groupNote) where !notes.contains(note) {
            notes.append(note)
        }
        return notes.isEmpty ? nil : notes.joined(separator: " ")
    }

    /// What its changes create, one row each with their fields under it:
    /// a new App Store language. A change that needs a decision shows as
    /// its own row instead, where the decision is made.
    var creations: [ReviewCreation] {
        ReviewCreation.group(changes.filter { $0.creation != nil && !$0.needsDecision })
    }

    /// The changes shown one row each.
    var plainChanges: [PendingChange] {
        changes.filter { $0.creation == nil || $0.needsDecision }
    }

    /// The heading's count: "3 changes", or for a new language "New page ·
    /// 8 fields". What other sections create (a subscription, an In-App
    /// Event) count as changes: they aren't pages. A version created for
    /// what goes in it doesn't: "Created first" when that's elsewhere.
    var countText: String {
        let creations = creations
        let createsPages = !creations.contains { $0.id.hasPrefix(NewAppVersionChangeBuilder.idPrefix) }
        guard section == .storePage, !creations.isEmpty, plainChanges.isEmpty, createsPages else {
            let count = changes.count { !versionSteps.contains($0.id) }
            if count == 0 {
                return String(localized: "Created first", comment: "kind:pill · Review & Push heading of a version that’s created for other rows")
            }
            return count == 1 ? String(localized: "1 change") : String(localized: "\(count) changes")
        }
        let fields = creations.reduce(0) { $0 + $1.fields.count }
        let pages = creations.count == 1 ? String(localized: "New page") : String(localized: "\(creations.count) new pages")
        switch fields {
        case 0: return pages
        case 1: return String(localized: "\(pages) · 1 field")
        default: return String(localized: "\(pages) · \(fields) fields")
        }
    }
}

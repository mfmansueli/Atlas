//
//  VersionTabItem.swift
//  Atlas
//

import Foundation

/// What a version tab says (README-DS §20): "On the App Store" over "1.3 ·
/// what people see", or "Next Version" over "1.4 · 3 changes".
struct VersionTabItem: Identifiable, Hashable, Sendable {
    let tab: StoreVersionTab
    let title: String
    let number: String
    /// Where the version is: "what people see", "waiting for Apple".
    let state: String
    let symbol: String

    var id: StoreVersionTab { tab }

    /// "1.4 · 3 changes".
    var line: String { "\(number) · \(state)" }

    /// "On the App Store, 1.3, what people see"; the tab's trait says that
    /// it's selected.
    var accessibilityText: String { "\(title), \(number), \(state)" }

    /// Both tabs, or none for an app whose first version isn't out.
    /// `changes` are the texts the next version changes, `suggestions` the
    /// ones waiting for it, in every language.
    static func items(for context: StoreVersionContext, changes: Int, suggestions: Int) -> [VersionTabItem] {
        guard context.showsTabs, let liveNumber = context.liveNumber else { return [] }
        return [
            VersionTabItem(
                tab: .live, title: title(of: .live), number: liveNumber,
                state: String(localized: "what people see", comment: "kind:tab · Store Page, after the version’s number: “1.3 · what people see”"),
                symbol: "checkmark.circle"
            ),
            VersionTabItem(
                tab: .next, title: title(of: .next), number: context.nextNumber,
                state: state(of: context, changes: changes, suggestions: suggestions),
                symbol: context.stage.isWithApple ? "clock" : "doc.text"
            ),
        ]
    }

    static func title(of tab: StoreVersionTab) -> String {
        switch tab {
        case .live: String(localized: "On the App Store", comment: "kind:tab · Store Page, the version people see")
        case .next: String(localized: "Next Version", comment: "kind:tab · Store Page, the version being written")
        }
    }

    /// Apple's part first; while the version is written here, what changed,
    /// then what waits for it.
    private static func state(of context: StoreVersionContext, changes: Int, suggestions: Int) -> String {
        switch context.stage {
        case .waitingForApple where SampleStage.isOpen:
            return SampleText.waitingShort
        case .waitingForApple:
            return String(localized: "waiting for Apple", comment: "kind:tab · Store Page, after the version’s number")
        case .inReview:
            return String(localized: "Apple is reviewing it", comment: "kind:tab · Store Page, after the version’s number")
        case .approvedWaitingForApple where context.isAccepted:
            return String(localized: "accepted, not out yet", comment: "kind:tab · Store Page, after the version’s number")
        case .approvedWaitingForPerson, .approvedWaitingForApple:
            return String(localized: "approved, not out yet", comment: "kind:tab · Store Page, after the version’s number")
        case .rejected:
            return String(localized: "Apple rejected it", comment: "kind:tab · Store Page, after the version’s number")
        case .notStarted, .writing:
            break
        }
        switch (changes, suggestions) {
        case (1, _): return String(localized: "1 change", comment: "kind:tab · Store Page, after the version’s number")
        case (2..., _): return String(localized: "\(changes) changes", comment: "kind:tab · Store Page, after the version’s number")
        case (_, 1): return String(localized: "1 suggestion", comment: "kind:tab · Store Page, after the version’s number")
        case (_, 2...): return String(localized: "\(suggestions) suggestions", comment: "kind:tab · Store Page, after the version’s number")
        default: return String(localized: "nothing changed yet", comment: "kind:tab · Store Page, after the version’s number")
        }
    }
}

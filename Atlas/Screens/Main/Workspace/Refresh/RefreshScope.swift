//
//  RefreshScope.swift
//  Atlas
//

import Foundation

/// What a Refresh reads again. ⌘R reads everything; after a push only the
/// sections that show what it changed, so the others keep what they have.
/// The selected app's version and its review are read either way.
enum RefreshScope: Hashable, Sendable {
    case everything
    /// These sections of these apps.
    case sections([StoreApp.ID: Set<AppWorkspaceSection>])

    /// After a push that wrote `changed`: those sections and the ones that
    /// show something of theirs (`AppWorkspaceSection.shownIn`).
    static func pushed(_ changed: [StoreApp.ID: Set<AppWorkspaceSection>]) -> RefreshScope {
        .sections(changed.mapValues { sections in sections.reduce(into: []) { $0.formUnion($1.shownIn) } })
    }

    /// After something went to App Review, came back from it or was
    /// released: what can change then differs in every section. What people
    /// wrote in their reviews doesn't.
    static func version(of appID: StoreApp.ID) -> RefreshScope {
        .sections([appID: Set(AppWorkspaceSection.allCases).subtracting([.reviews])])
    }

    /// `section` of `appID` has to read again, now or when it's opened.
    func includes(_ section: AppWorkspaceSection, of appID: StoreApp.ID?) -> Bool {
        switch self {
        case .everything: true
        case let .sections(apps): appID.flatMap { apps[$0] }?.contains(section) == true
        }
    }

    /// `section` of `appID` reads again while it's on screen. Analytics
    /// then asks Apple for its reports, which no push changes: what it
    /// knows from the other sections waits until it's opened again.
    func readsOnScreen(_ section: AppWorkspaceSection, of appID: StoreApp.ID?) -> Bool {
        self == .everything || (section != .analytics && includes(section, of: appID))
    }

    /// The app list has each app's name, which the Store Page writes.
    var includesAppNames: Bool {
        switch self {
        case .everything: true
        case let .sections(apps): apps.values.contains { $0.contains(.storePage) }
        }
    }

    /// Both, when a second change came before the first was read.
    func adding(_ other: RefreshScope) -> RefreshScope {
        guard case let .sections(apps) = self, case let .sections(more) = other else { return .everything }
        return .sections(apps.merging(more) { $0.union($1) })
    }
}

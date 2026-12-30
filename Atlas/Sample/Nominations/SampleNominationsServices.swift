//
//  SampleNominationsServices.swift
//  Atlas
//

import Foundation

/// Lumen's nominations in App Store Connect (`SampleNominationsData`), or
/// none, or a read that fails, for the DEBUG scenes and tests.
@MainActor
struct SampleNominationsServices: NominationsServices {
    var nominations: [Nomination] = SampleNominationsData.remote
    var context: NominationContext = SampleNominationsData.context
    var error: (any Error)?
    /// How long the nominations take to read, for ft-loading.
    var delay: Duration?
    /// What was pushed in the Sample App.
    var ledger: SampleLedger?

    func nominations(for app: StoreApp) async throws -> [Nomination] {
        if let delay { try await Task.sleep(for: delay) }
        if let error { throw error }
        return (ledger?.record.nominations ?? nominations).filter { $0.content.appIDs.contains(app.id) }
    }

    func context(for app: StoreApp) async -> NominationContext {
        app.id == SampleNominationsData.lumen ? context : NominationContext(apps: SampleApps.apps, links: [NominationContext.appStoreLink(for: app)])
    }
}

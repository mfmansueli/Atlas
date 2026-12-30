//
//  SampleInAppEventsServices.swift
//  Atlas
//

import Foundation

/// In-App Events without App Store Connect: Lumen's three sample events;
/// the other apps have none.
@MainActor
struct SampleInAppEventsServices: InAppEventsServices {
    var error: AppStoreConnectError?
    /// No events at all, for the empty scene.
    var isEmpty = false
    /// Lumen's events instead of the sample ones.
    var events: [InAppEvent]?
    /// How long the events take to read, for ev-loading.
    var delay: Duration?
    /// The sample's App Review: its answers are the events' states.
    var review: SampleReleaseState?
    /// What was pushed in the Sample App, laid over the events.
    var ledger: SampleLedger?

    func events(for app: StoreApp) async throws -> [InAppEvent] {
        if let delay { try await Task.sleep(for: delay) }
        if let error { throw error }
        let events = app.id == SampleApps.AppID.lumen && !isEmpty ? events ?? SampleInAppEventsData.events : []
        return (ledger?.applying(to: events, appID: app.id) ?? events).map(reviewed)
    }

    private func reviewed(_ event: InAppEvent) -> InAppEvent {
        var event = event
        switch review?.answer(for: ReviewItemPart(kind: .event, resourceID: event.id)) {
        case .waiting: event.state = .waitingForReview
        case .inReview: event.state = .inReview
        case .approved: event.state = .approved
        case .rejected: event.state = .rejected
        case nil: break
        }
        return event
    }

    func results(for event: InAppEvent, of _: StoreApp) async -> InAppEventResults? {
        event.id == SampleInAppEventsData.gratitudeID ? SampleInAppEventsData.gratitudeResults : nil
    }
}

//
//  ReleaseViewModel+Events.swift
//  Atlas
//

import Foundation

// The In-App Events that could go to App Review: every draft that hasn't
// ended, what each still needs (it can't go until that's fixed), and the
// check of its deep link.
extension ReleaseViewModel {
    /// Drafts (and events ready for review or rejected) that haven't
    /// ended: each can go to App Review once it has what App Store Connect
    /// needs.
    var offeredEvents: [InAppEvent] {
        Self.offeredEvents(in: events, now: now())
    }

    /// The events among `events` that could go with the version at `now`.
    static func offeredEvents(in events: [InAppEvent], now: Date) -> [InAppEvent] {
        events.filter { event in
            event.state.isEditable && (event.schedule?.eventEnd.map { $0 > now } ?? true)
        }
    }

    /// The deep link `event` will have once pushed.
    func eventDeepLink(of event: InAppEvent) -> String? {
        InAppEventChangeBuilder(appID: app.id).value(.deepLink, of: event, in: queue.changes(for: app.id, section: .inAppEvents))
    }

    /// Whether the app's project claims that deep link.
    func eventLinkClaim(of event: InAppEvent) -> InAppEventLinkClaim {
        InAppEventLinkClaim.of(eventDeepLink(of: event), in: linkClaims.state(for: app.id))
    }

    /// What the sheet says under `event`, at the clock: a date that has
    /// passed since the sheet opened blocks it too.
    func preflight(of event: InAppEvent, format: InAppEventDateText = .current) -> EventSubmitPreflight {
        let builder = InAppEventChangeBuilder(appID: app.id)
        let changes = queue.changes(for: app.id, section: .inAppEvents)
        let deepLink = eventDeepLink(of: event)
        let claim = eventLinkClaim(of: event)
        let now = now()
        let items = InAppEventReviewItem.items(for: event, changes: changes, builder: builder, claim: claim, appName: app.name, now: now, format: format)
        let report = eventsStore.deepLinkReport(for: app.id, eventID: event.id, deepLink: deepLink)
        return EventSubmitPreflight.check(
            event, items: items, link: (claim, report), build: selectedBuild, appName: app.name,
            reviewTime: InAppEventReviewWarning.warnings(for: event, queued: builder.queuedDates(for: event.id, in: changes), now: now, format: format)
        )
    }

    /// The event's own name, else its reference name.
    nonisolated static func displayName(of event: InAppEvent) -> String {
        let name = event.primaryLocalization?.name ?? ""
        return name.isEmpty ? event.referenceName : name
    }
}

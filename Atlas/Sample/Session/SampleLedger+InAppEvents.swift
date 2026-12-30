//
//  SampleLedger+InAppEvents.swift
//  Atlas
//

import Foundation

/// The In-App Events made and changed in the sample.
extension SampleLedger {
    func applying(to events: [InAppEvent], appID: StoreApp.ID) -> [InAppEvent] {
        let builder = InAppEventChangeBuilder(appID: appID)
        let changes = record.pushed.filter(builder.owns)
        guard !changes.isEmpty else { return events }
        let made = changes.filter(builder.isNewEvent).compactMap(Self.event(createdBy:))
        return (events + made).map { Self.event($0, with: changes, builder: builder) }
    }

    private static func event(_ event: InAppEvent, with changes: [PendingChange], builder: InAppEventChangeBuilder) -> InAppEvent {
        var event = event
        event.deepLink = builder.value(.deepLink, of: event, in: changes)
        event.purpose = builder.value(.purpose, of: event, in: changes).flatMap(InAppEventPurpose.init(rawValue:))
        event.priority = builder.value(.priority, of: event, in: changes).flatMap(InAppEventPriority.init(rawValue:)) ?? event.priority
        event.primaryLocale = builder.value(.primaryLocale, of: event, in: changes)
        if builder.queuedDates(for: event.id, in: changes) != nil, let dates = builder.dates(of: event, in: changes) {
            for index in event.schedules.indices {
                event.schedules[index].publishStart = dates.publishStart
                event.schedules[index].eventStart = dates.eventStart
                event.schedules[index].eventEnd = dates.eventEnd
            }
        }
        for (locale, texts) in builder.drafts(for: event.id, in: changes).sorted(by: { $0.key < $1.key }) {
            let kept = event.localization(locale) ?? InAppEventLocalization(id: "\(event.id).\(locale)", locale: locale)
            event.localizations.removeAll { $0.locale == locale }
            event.localizations.append(localization(kept, with: texts))
        }
        return event
    }

    private static func localization(_ localization: InAppEventLocalization, with texts: [InAppEventField: String]) -> InAppEventLocalization {
        var localization = localization
        localization.name = texts[.name] ?? localization.name
        localization.shortDescription = texts[.shortDescription] ?? localization.shortDescription
        localization.longDescription = texts[.longDescription] ?? localization.longDescription
        return localization
    }

    private static func event(createdBy change: PendingChange) -> InAppEvent? {
        guard let new = InAppEventChangeBuilder.newEvent(in: change) else { return nil }
        // Without dots, which split a change's ID.
        let id = "sample-\(change.id.split(separator: ".").last ?? "event")"
        let localizations = new.texts.sorted { $0.key < $1.key }.map { locale, texts in
            localization(InAppEventLocalization(id: "\(id)-\(locale)", locale: locale), with: texts)
        }
        return InAppEvent(
            id: id, referenceName: new.referenceName, badge: new.badge, state: .draft, deepLink: new.deepLink,
            purchaseRequirement: new.purchaseRequirement, primaryLocale: new.primaryLocale, priority: new.priority, purpose: new.purpose,
            schedules: [InAppEventSchedule(
                territories: new.territories, publishStart: new.publishStart, eventStart: new.eventStart, eventEnd: new.eventEnd
            )],
            localizations: localizations
        )
    }
}

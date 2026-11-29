//
//  IntroductoryOfferChangeBuilder.swift
//  Atlas
//

import Foundation

/// Turns an introductory offer into Review & Push: for a subscription App
/// Store Connect has, its own change, "Introductory offer" with its terms;
/// for a new subscription waiting in Review & Push, one more step of that
/// subscription's change, after its availability and starting price
/// (`{createdID:subscriptions}`). Either way the push creates the offer in
/// every territory it runs in (`IntroductoryOfferEverywhere`).
///
/// A subscription that has an offer can have it replaced (the push deletes
/// the old one everywhere, then creates the new one, since App Store
/// Connect can't change an offer's terms), ended on a day, or deleted
/// (`IntroductoryOfferRemoval`). All of these are the same change, so the
/// latest one wins.
struct IntroductoryOfferChangeBuilder {
    let app: StoreApp

    static let idPrefix = "introductoryOffer."
    /// The field a new subscription's change lists the offer under.
    static let fieldID = "introductoryOffer"

    /// `introductoryOffer.<appID>.<productID>`: proposing another offer for
    /// the same subscription replaces the change.
    static func changeID(appID: StoreApp.ID, productID: String) -> PendingChange.ID {
        "\(idPrefix)\(appID).\(productID)"
    }

    static func owns(_ change: PendingChange) -> Bool {
        change.id.hasPrefix(idPrefix)
    }

    /// The offer a change sends: its own, or a new subscription's.
    static func offer(in change: PendingChange) -> NewIntroductoryOffer? {
        change.requests.lazy.compactMap(IntroductoryOfferEverywhere.init).first?.offer
    }

    /// The deletion or end a change sends first, if it does.
    static func removal(in change: PendingChange) -> IntroductoryOfferRemoval? {
        change.requests.lazy.compactMap(IntroductoryOfferRemoval.init).first
    }

    /// An offer for `subscription`, which App Store Connect has. With
    /// `replacing`, the summary of the offer it has, the push deletes that
    /// one first.
    func change(
        for offer: NewIntroductoryOffer,
        subscription: PricingProduct,
        replacing existing: String? = nil,
        problems: [IntroductoryOfferProblem] = [],
        source: ChangeSource = .you,
        evidence: [String] = [],
        at date: Date = .now
    ) -> PendingChange {
        let id = Self.changeID(appID: app.id, productID: subscription.productID)
        var change = PendingChange(
            id: id,
            appID: app.id,
            section: .subscriptionPricing,
            group: String(localized: "Subscription Pricing · \(subscription.name)"),
            title: String(localized: "Introductory offer"),
            oldValue: existing ?? String(localized: "None"),
            newValue: offer.summary,
            source: source,
            blockedReason: problems.first?.message,
            requests: (existing == nil ? [] : [IntroductoryOfferRemoval(subscriptionID: subscription.id, action: .delete).request])
                + [IntroductoryOfferEverywhere(subscriptionID: subscription.id, offer: offer).request],
            createdAt: date
        )
        let detail = if let existing {
            String(
                localized: "The push deletes \(existing), then new subscribers of \(subscription.name) get this one in \(offer.territories.title).",
                comment: "kind:sheet-body · an introductory offer that replaces the one a subscription has"
            )
        } else {
            String(localized: "New subscribers of \(subscription.name) get it in \(offer.territories.title).")
        }
        change.creation = PendingCreation(
            id: id,
            title: existing == nil
                ? String(localized: "Add an introductory offer to \(subscription.name)")
                : String(localized: "Replace \(subscription.name)’s introductory offer", comment: "kind:title"),
            detail: detail,
            source: source,
            fields: Self.fields(of: offer, source: source, evidence: evidence)
        )
        return change
    }

    /// Ending the offer `subscription` has (`existing`, its summary) on
    /// `day`: new subscribers get it until then. People already in it keep it.
    func ending(
        _ existing: String,
        on day: Date,
        subscription: PricingProduct,
        source: ChangeSource = .you,
        evidence: [String] = [],
        at date: Date = .now
    ) -> PendingChange {
        removal(.end(day), existing: existing, subscription: subscription, source: source, evidence: evidence, at: date)
    }

    /// Deleting the offer `subscription` has (`existing`, its summary) in
    /// every country or region. People already in it keep it.
    func deletion(
        _ existing: String,
        subscription: PricingProduct,
        source: ChangeSource = .you,
        evidence: [String] = [],
        at date: Date = .now
    ) -> PendingChange {
        removal(.delete, existing: existing, subscription: subscription, source: source, evidence: evidence, at: date)
    }

    private func removal(
        _ action: IntroductoryOfferRemoval.Action,
        existing: String,
        subscription: PricingProduct,
        source: ChangeSource,
        evidence: [String],
        at date: Date
    ) -> PendingChange {
        let newValue = switch action {
        case .delete: String(localized: "Deleted")
        case let .end(day): String(localized: "Ends \(NewIntroductoryOffer.dayString(day))", comment: "kind:label · an introductory offer's last day")
        }
        var change = PendingChange(
            id: Self.changeID(appID: app.id, productID: subscription.productID),
            appID: app.id,
            section: .subscriptionPricing,
            group: String(localized: "Subscription Pricing · \(subscription.name)"),
            title: String(localized: "Introductory offer"),
            oldValue: existing,
            newValue: newValue,
            source: source,
            requests: [IntroductoryOfferRemoval(subscriptionID: subscription.id, action: action).request],
            createdAt: date
        )
        if !evidence.isEmpty { change.groupNote = evidence.joined(separator: " · ") }
        return change
    }

    /// A new subscription's change with `offer` as its last step, in place
    /// of the one it had.
    static func attaching(_ offer: NewIntroductoryOffer, to change: PendingChange, source: ChangeSource) -> PendingChange {
        var change = detaching(from: change)
        change.requests.append(IntroductoryOfferEverywhere(subscriptionID: PushRequest.createdIDPlaceholder(type: "subscriptions"), offer: offer).request)
        change.creation?.fields.append(PendingChangePart(
            id: fieldID,
            title: String(localized: "Introductory offer"),
            oldValue: "",
            newValue: "\(offer.summary) · \(offer.territories.title)",
            source: source
        ))
        return change
    }

    /// The change without its offer step and field.
    static func detaching(from change: PendingChange) -> PendingChange {
        var change = change
        change.requests.removeAll { IntroductoryOfferEverywhere($0) != nil }
        change.creation?.fields.removeAll { $0.id == fieldID }
        return change
    }

    static func fields(of offer: NewIntroductoryOffer, source: ChangeSource, evidence: [String]) -> [PendingChangePart] {
        var fields: [(String, String, String)] = [
            ("mode", String(localized: "Type"), offer.mode.title),
            ("duration", String(localized: "Duration"), offer.mode == .payAsYouGo
                ? String(localized: "\(offer.numberOfPeriods) × \(offer.duration.title)")
                : offer.duration.title),
        ]
        if let price = offer.formattedPrice {
            fields.append(("price", String(localized: "Price"), String(localized: "\(price) in the United States · equalized everywhere else")))
        }
        fields.append(("territories", String(localized: "Countries or regions"), offer.territories.title))
        if let start = offer.startDate { fields.append(("startDate", String(localized: "Starts"), NewIntroductoryOffer.dayString(start))) }
        if let end = offer.endDate { fields.append(("endDate", String(localized: "Ends"), NewIntroductoryOffer.dayString(end))) }
        if !evidence.isEmpty { fields.append(("evidence", String(localized: "Found in"), evidence.joined(separator: "\n"))) }
        return fields.map { PendingChangePart(id: $0.0, title: $0.1, oldValue: "", newValue: $0.2, source: source) }
    }
}

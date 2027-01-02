//
//  AppInformationChangeBuilder+LicenseAgreement.swift
//  Atlas
//

import Foundation

// The app's license agreement: one change that makes your own (`POST
// /v1/endUserLicenseAgreements`), changes its text or countries (`PATCH`)
// or takes it away, back to Apple's standard one
// (`LicenseAgreementRemoval`).
extension AppInformationChangeBuilder {
    var licenseAgreementChangeID: String { changeID(.general, "licenseAgreement") }

    /// The change from App Store Connect's agreement to `new` (nil: Apple's
    /// standard one); nil when they're the same.
    func licenseAgreementChange(
        from live: LicenseAgreementContent,
        to new: CustomLicenseAgreement?,
        everywhere: Int,
        source: ChangeSource = .you
    ) -> PendingChange? {
        guard live.custom != new else { return nil }
        let title = String(localized: "License agreement", comment: "kind:section-title · App Information, General")
        let removal = LicenseAgreementRemoval(appID: appID).request
        var change = PendingChange(
            id: licenseAgreementChangeID,
            appID: appID,
            section: .appInformation,
            group: group(.general),
            title: title,
            oldValue: live.custom.map(\.text) ?? Self.standardAgreementName,
            newValue: new.map { Self.display($0.text) } ?? Self.standardAgreementName,
            source: source,
            blockedReason: new?.problem,
            requests: [],
            conflictCheck: agreementCheck(expected: live.custom?.text)
        )
        if let new { change.title = "\(title) · \(Self.countries(new.territoryIDs.count, of: everywhere))" }
        switch (live.custom, new) {
        case let (old?, new?):
            guard let id = live.id else { return nil }
            change.requests = [LicenseAgreementWriteDocument.update(id, from: old, to: new)]
            change.restoreRequests = [LicenseAgreementWriteDocument.update(id, from: new, to: old)]
            if old.text == new.text {
                change.title = title
                change.oldValue = Self.countries(old.territoryIDs.count, of: everywhere)
                change.newValue = Self.countries(new.territoryIDs.count, of: everywhere)
            }
        case let (nil, new?):
            change.requests = [LicenseAgreementWriteDocument.create(new, appID: appID)]
            change.restoreRequests = [removal]
        case let (old?, nil):
            change.requests = [removal]
            change.restoreRequests = [LicenseAgreementWriteDocument.create(old, appID: appID)]
        case (nil, nil):
            return nil
        }
        return change
    }

    /// App Store Connect's agreement with the queued change on top; nil is
    /// Apple's standard one.
    func licenseAgreement(_ live: CustomLicenseAgreement?, with changes: [PendingChange]) -> CustomLicenseAgreement? {
        switch queuedLicenseAgreement(over: live, in: changes) {
        case .standard?: nil
        case let .custom(agreement)?: agreement
        case nil: live
        }
    }

    /// What the queued change makes of it; nil when none waits. One that
    /// only changes the text, or the countries, leaves the rest as `live`.
    func queuedLicenseAgreement(over live: CustomLicenseAgreement?, in changes: [PendingChange]) -> QueuedLicenseAgreement? {
        guard let request = Self.change(licenseAgreementChangeID, in: changes)?.requests.first else { return nil }
        if LicenseAgreementRemoval(request) != nil { return .standard }
        guard let document = LicenseAgreementWriteDocument(request) else { return nil }
        return .custom(CustomLicenseAgreement(
            text: document.text ?? live?.text ?? "",
            territoryIDs: document.territoryIDs ?? live?.territoryIDs ?? []
        ))
    }

    /// The agreement is still the one read: a 404 is an app without its own.
    private func agreementCheck(expected: String?) -> ConflictCheck {
        var check = Self.attributeCheck(
            "\(LicenseAgreementRemoval.path(appID: appID))?fields%5BendUserLicenseAgreements%5D=agreementText", key: "agreementText", expected: expected
        )
        check.missingIsEmpty = true
        return check
    }

    static var standardAgreementName: String {
        String(localized: "Apple’s standard agreement", comment: "kind:value · App Information, the license agreement")
    }

    /// "Every country", or "12 countries".
    static func countries(_ count: Int, of everywhere: Int) -> String {
        count >= everywhere && everywhere > 0
            ? String(localized: "Every country", comment: "kind:value · where the license agreement applies")
            : WaysToPayText.countries(count)
    }
}

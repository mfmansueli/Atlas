//
//  AppInformationViewModel+LicenseAgreement.swift
//  Atlas
//

import Foundation

// General's license agreement: Apple's standard one, or your own text and
// the countries it's for. It's the app's, so no version changes or locks
// it.
extension AppInformationViewModel {
    /// Reads it the first time General shows.
    func loadLicenseAgreementIfNeeded() async {
        guard case .idle = licenseAgreement else { return }
        await loadLicenseAgreement()
    }

    /// Reads the agreement and the countries; Try Again calls it too. What
    /// was read stays when a reload fails.
    func loadLicenseAgreement() async {
        if licenseAgreement.value == nil { licenseAgreement = .loading }
        do {
            let content = try await services.licenseAgreement(for: app)
            licenseAgreement = try await .loaded(LicenseAgreementState(content: content, territories: services.storeTerritories()))
            licenseAgreementErrorLine = nil
        } catch {
            licenseAgreementErrorLine = AppInformationErrorReporter.requestLine(for: error, request: LicenseAgreementRemoval.path(appID: app.id))
            if licenseAgreement.value == nil {
                licenseAgreement = .failed(String(localized: "Couldn’t load the license agreement.", comment: "kind:error · App Information, General"))
            }
        }
    }

    /// Your own agreement as shown, with what waits in Review & Push on
    /// top; nil is Apple's standard one.
    var customLicense: CustomLicenseAgreement? {
        builder.licenseAgreement(licenseAgreement.value?.content.custom, with: changes)
    }

    var queuedLicenseChange: PendingChange? { queue.change(id: builder.licenseAgreementChangeID) }

    /// The section shows, also under "Only fields with suggestions or
    /// changes" while its change waits.
    var showsLicenseAgreement: Bool { !showsOnlySuggestedFields || queuedLicenseChange != nil }

    /// Your own text: the one App Store Connect has, else an empty one for
    /// every country, which waits for its text.
    func useOwnLicense() {
        guard let state = licenseAgreement.value, customLicense == nil else { return }
        setLicense(state.content.custom ?? CustomLicenseAgreement(text: "", territoryIDs: Set(state.territories.map(\.id))))
    }

    /// Back to Apple's agreement: asks first when there's a text to lose,
    /// in App Store Connect or only here.
    func askForStandardLicense() {
        guard let shown = customLicense else { return }
        guard shown.hasText || licenseAgreement.value?.content.custom != nil else {
            useStandardLicense()
            return
        }
        confirmsStandardAgreement = true
    }

    /// Queues it, or takes your text out of Review & Push when App Store
    /// Connect never had it.
    func useStandardLicense() {
        confirmsStandardAgreement = false
        setLicense(nil)
    }

    func setLicenseText(_ text: String) {
        guard var license = customLicense, license.text != text else { return }
        license.text = text
        setLicense(license)
    }

    func setLicenseCountries(_ territoryIDs: Set<String>) {
        guard var license = customLicense, license.territoryIDs != territoryIDs else { return }
        license.territoryIDs = territoryIDs
        setLicense(license)
    }

    /// An assistant's agreement stays, and can be pushed.
    func acceptLicense() {
        queue.accept(id: builder.licenseAgreementChangeID)
    }

    /// Back to App Store Connect's agreement.
    func revertLicense() {
        queue.discard(id: builder.licenseAgreementChangeID)
    }

    private func setLicense(_ license: CustomLicenseAgreement?) {
        guard let state = licenseAgreement.value else { return }
        apply(
            builder.licenseAgreementChange(from: state.content, to: license, everywhere: state.territories.count),
            id: builder.licenseAgreementChangeID
        )
    }
}

//
//  AppInformationDebugScenes+License.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// General's license agreement and streamlined purchasing on Lumen Journal
/// (Apple's standard agreement, and purchasing on, in `info-general`):
///
/// - `info-license`: its own agreement in three countries, as App Store
///   Connect has it.
/// - `info-license-empty`: Your own just chosen, no text yet.
/// - `info-license-html`: a text with HTML tags, not pushed.
/// - `info-license-suggested`: Claude Code's agreement, waiting for Accept.
/// - `info-license-loading`, `info-license-error`: being read; a 500.
/// - `info-purchasing-off`: streamlined purchasing off, not pushed.
extension AppInformationDebugScenes {
    static let licenseIDs = [
        "info-license", "info-license-empty", "info-license-html", "info-license-suggested", "info-license-loading", "info-license-error",
        "info-purchasing-off",
    ]

    @MainActor
    static func licenseScene(_ id: String) -> AnyView? {
        guard licenseIDs.contains(id) else { return nil }
        var appInformation = SampleAppInformationServices()
        switch id {
        case "info-license": appInformation.lumenLicense = SampleAppInformationContent.license
        case "info-license-loading": appInformation.licenseDelay = .seconds(24 * 60 * 60)
        case "info-license-error":
            appInformation.licenseError = .server(statusCode: 500, code: "UNEXPECTED_ERROR", detail: "An unexpected error occurred.")
        default: break
        }
        appInformation.opening = SampleAppInformationServices.Opening { model in
            model.page = .general
            switch id {
            case "info-license-empty":
                await model.loadLicenseAgreement()
                model.useOwnLicense()
            case "info-license-html":
                await model.loadLicenseAgreement()
                model.useOwnLicense()
                model.setLicenseText("<h1>Terms of Use</h1>\nNorthpier Studio lets you use Lumen Journal on your Apple devices.")
            case "info-license-suggested":
                await model.loadLicenseAgreement()
                suggestLicense(on: model)
            case "info-purchasing-off":
                model.setStreamlinedPurchasing(false)
            default: break
            }
        }
        var services = WorkspaceServices.debug
        services.appInformation = appInformation
        return AnyView(DebugMainScene(services: services, section: .appInformation, pendingChanges: []))
    }

    /// As `propose_license_agreement` leaves it.
    @MainActor
    private static func suggestLicense(on model: AppInformationViewModel) {
        guard let state = model.licenseAgreement.value, var change = model.builder.licenseAgreementChange(
            from: state.content, to: SampleAppInformationContent.license, everywhere: state.territories.count, source: .assistant(client: "Claude Code")
        ) else { return }
        change.awaitingAcceptance = String(
            localized: "Changes what people agree to. Read it, then accept it here or in App Information.",
            comment: "kind:body · Review & Push, an assistant's license agreement"
        )
        model.apply(change, id: change.id)
    }
}
#endif

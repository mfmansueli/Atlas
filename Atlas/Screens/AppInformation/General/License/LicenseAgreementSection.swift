//
//  LicenseAgreementSection.swift
//  Atlas
//

import SwiftUI

/// What people agree to when they get the app: Apple's standard agreement,
/// or your own text in the countries you choose. Going back to Apple's asks
/// first, since the product page then loses the agreement's link.
struct LicenseAgreementSection: View {
    @Bindable var viewModel: AppInformationViewModel

    static let identifier = "appInformation.general.license"

    var body: some View {
        AppInformationFormSection(title: String(localized: "License agreement", comment: "kind:section-title · App Information, General")) {
            switch viewModel.licenseAgreement {
            case .idle, .loading:
                SkeletonTableRows(count: 1, cells: 1, cellWidth: Metrics.skeletonURLCellWidth, showsDividers: false)
                    .padding(Spacing.medium)
                    .loadingSkeleton(LoadingCopy.licenseAgreement, identifier: "\(Self.identifier).loading")
            case let .failed(message):
                AccessibilityLoadErrorView(message: message, requestLine: viewModel.licenseAgreementErrorLine, identifier: Self.identifier) {
                    Task { await viewModel.loadLicenseAgreement() }
                }
                .padding(Spacing.small)
            case let .loaded(state):
                rows(state)
            }
        } trailing: {
            pendingControls
        }
        .task { await viewModel.loadLicenseAgreementIfNeeded() }
        .sheet(isPresented: $viewModel.choosesLicenseCountries) {
            if let state = viewModel.licenseAgreement.value, let license = viewModel.customLicense {
                LicenseCountriesSheet(territories: state.territories, selection: license.territoryIDs) { viewModel.setLicenseCountries($0) }
            }
        }
        .confirmationDialog(
            String(localized: "Use Apple’s standard agreement?", comment: "kind:confirmation-title"),
            isPresented: $viewModel.confirmsStandardAgreement
        ) {
            Button(String(localized: "Use Apple’s Agreement", comment: "kind:button")) { viewModel.useStandardLicense() }
                .accessibilityIdentifier("\(Self.identifier).confirmStandard")
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(standardMessage)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.identifier)
    }

    /// "Not pushed" with Undo for the person's change; Accept and Dismiss
    /// for an assistant's.
    @ViewBuilder
    private var pendingControls: some View {
        if let change = viewModel.queuedLicenseChange {
            if change.awaitingAcceptance != nil {
                // The badge's purple: its text color is for text on the badge.
                Text("Suggested by \(change.source.title.inSentence)")
                    .font(.subheadline)
                    .foregroundStyle(Palette.aiFill)
                Button("Accept") { viewModel.acceptLicense() }
                    .controlSize(.regular)
                    .accessibilityIdentifier("\(Self.identifier).accept")
                Button("Dismiss") { viewModel.revertLicense() }
                    .controlSize(.regular)
                    .accessibilityIdentifier("\(Self.identifier).dismiss")
            } else {
                Text("Not pushed")
                    .font(.subheadline)
                    .foregroundStyle(Palette.unsaved)
                    .accessibilityIdentifier("\(Self.identifier).pending")
                Button {
                    viewModel.revertLicense()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .buttonStyle(.borderless)
                .help(Text("Undo: App Store Connect’s agreement again", comment: "kind:tooltip · App Information, your own license agreement"))
                .accessibilityLabel("Undo")
                .accessibilityIdentifier("\(Self.identifier).undo")
            }
        }
    }

    @ViewBuilder
    private func rows(_ state: LicenseAgreementState) -> some View {
        let license = viewModel.customLicense
        AppInformationFormRow(
            label: String(localized: "What people agree to", comment: "kind:field-label · the license agreement"),
            detail: license == nil ? standardDetail : ownDetail
        ) {
            kindPicker(isOwn: license != nil)
        }
        if let license {
            Divider()
            LicenseAgreementTextRow(license: license, problem: license.hasText ? nil : license.problem) { viewModel.setLicenseText($0) }
            Divider()
            AppInformationFormRow(
                label: String(localized: "Countries and regions"),
                detail: countriesDetail(license, of: state.territories.count)
            ) {
                Button(String(localized: "Choose…", comment: "kind:button")) { viewModel.choosesLicenseCountries = true }
                    .accessibilityLabel(Text("Choose the agreement’s countries", comment: "kind:accessibility-label"))
                    .accessibilityIdentifier("\(Self.identifier).countries")
            }
        }
    }

    /// Segments as wide as their titles, or a pop-up where they don't fit,
    /// as Version Release's.
    private func kindPicker(isOwn: Bool) -> some View {
        let label = String(localized: "License agreement", comment: "kind:section-title · App Information, General")
        let apple = String(localized: "Apple’s", comment: "kind:option · whose license agreement")
        let own = String(localized: "Your own", comment: "kind:option · whose license agreement")
        let selection = Binding(get: { isOwn }, set: { $0 ? viewModel.useOwnLicense() : viewModel.askForStandardLicense() })
        return ViewThatFits(in: .horizontal) {
            FittingSegmentedPicker(label: label, options: [(value: false, title: apple), (value: true, title: own)], selection: selection)
                .fixedSize()
            Picker(label, selection: selection) {
                Text(apple).tag(false)
                Text(own).tag(true)
            }
            .labelsHidden()
            .fixedSize()
        }
        .accessibilityIdentifier("\(Self.identifier).kind")
    }

    private var standardDetail: String {
        String(
            localized: "Apple’s standard agreement. The product page shows no link to it.",
            comment: "kind:hint · App Information, the license agreement is Apple’s"
        )
    }

    private var ownDetail: String {
        String(
            localized: "Your own. The product page links to it as License Agreement.",
            comment: "kind:hint · App Information, the license agreement is the person’s own"
        )
    }

    private func countriesDetail(_ license: CustomLicenseAgreement, of everywhere: Int) -> String {
        if let problem = license.problem, license.hasText { return problem }
        let count = license.territoryIDs.count
        let countries = AppInformationChangeBuilder.countries(count, of: everywhere)
        guard count < everywhere else { return countries }
        return String(
            localized: "\(countries). Elsewhere, Apple’s standard agreement applies.",
            comment: "kind:hint · where your own license agreement applies; the value reads “12 countries”"
        )
    }

    private var standardMessage: String {
        viewModel.licenseAgreement.value?.content.custom == nil
            ? String(
                localized: "The text you wrote here goes. People keep seeing Apple’s standard agreement.",
                comment: "kind:confirmation-text · your own license agreement was never pushed"
            )
            : String(
                localized: "After you push, people agree to Apple’s standard terms, and the product page no longer links to yours.",
                comment: "kind:confirmation-text · your own license agreement is on the App Store"
            )
    }
}

#Preview {
    LicenseAgreementSection(
        viewModel: AppInformationViewModel(app: SampleApps.lumen, services: SampleAppInformationServices(), queue: ChangeQueue())
    )
    .frame(width: 600)
    .padding()
}

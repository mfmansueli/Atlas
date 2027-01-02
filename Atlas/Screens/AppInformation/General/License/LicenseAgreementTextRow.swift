//
//  LicenseAgreementTextRow.swift
//  Atlas
//

import SwiftUI

/// Your own agreement's text, like the notes for the reviewer: a whole-width
/// text area under its label. Apple takes HTML out and keeps one text for
/// every language, so the line under it says so, in amber once there's a
/// tag to lose.
struct LicenseAgreementTextRow: View {
    let license: CustomLicenseAgreement
    /// Why it can't go: there's no text yet.
    let problem: String?
    let onEdit: (String) -> Void

    private static let identifier = "\(LicenseAgreementSection.identifier).text"

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack(spacing: Spacing.small) {
                Text("Your agreement", comment: "kind:field-label · the text of your own license agreement")
                Spacer(minLength: Spacing.medium)
                links
            }
            TextEditor(text: Binding(get: { license.text }, set: { onEdit($0) }))
                .font(.body)
                .scrollContentBackground(.hidden)
                .tabMovesFocus()
                .padding(Spacing.xSmall)
                .frame(height: Metrics.submitTextHeight)
                .background(Palette.content, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.field, style: .continuous).strokeBorder(Palette.separator2, lineWidth: 0.5)
                }
                .accessibilityLabel(Text("Your agreement", comment: "kind:field-label · the text of your own license agreement"))
                .accessibilityIdentifier(Self.identifier)
            if let problem {
                Text(problem)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.warn)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("\(Self.identifier).problem")
            }
            Text(license.hasHTML ? htmlWarning : hint)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(license.hasHTML ? Palette.warn : Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("\(Self.identifier).hint")
        }
        .padding(.horizontal, Spacing.medium + 2)
        .padding(.vertical, Spacing.small + 1)
    }

    private var links: some View {
        HStack(spacing: Spacing.medium) {
            if let url = URL(string: CustomLicenseAgreement.minimumTermsURL) {
                ExternalLinkButton(
                    title: String(localized: "Apple’s minimum terms", comment: "kind:link · what your own license agreement has to say"), url: url, isLink: true
                )
                .accessibilityIdentifier("\(Self.identifier).minimumTerms")
            }
            if let url = URL(string: CustomLicenseAgreement.standardAgreementURL) {
                ExternalLinkButton(
                    title: String(localized: "Apple’s agreement", comment: "kind:link · Apple’s standard license agreement"), url: url, isLink: true
                )
                .accessibilityIdentifier("\(Self.identifier).standardAgreement")
            }
        }
    }

    private var hint: String {
        String(localized: "Plain text with line breaks. Put every language in this one text.", comment: "kind:hint · your own license agreement")
    }

    private var htmlWarning: String {
        String(localized: "Apple removes HTML tags. Only line breaks stay.", comment: "kind:hint · your own license agreement has HTML in it")
    }
}

#Preview {
    LicenseAgreementTextRow(
        license: CustomLicenseAgreement(text: "By using Lumen Journal you agree to these terms.", territoryIDs: ["USA"]), problem: nil
    ) { _ in }
        .frame(width: 600)
}

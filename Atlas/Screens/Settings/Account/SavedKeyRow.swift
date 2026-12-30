//
//  SavedKeyRow.swift
//  Atlas
//

import SwiftUI

/// One saved key in Settings → Account: the team, "In use", issuer and key
/// IDs (an own key has no issuer), what the last check found (role and
/// connection), and Test Connection and Remove….
struct SavedKeyRow: View {
    let credentials: AppStoreConnectCredentials
    let account: TeamAccount
    let isInUse: Bool
    let isTesting: Bool
    let check: KeyAccessCheck?
    let failure: KeyCheckFailure?
    let onTest: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            InitialsTile(initials: account.initials, size: 30)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: Spacing.xSmall) {
                    Text(account.name)
                        .font(.body.weight(.semibold))
                    if isInUse {
                        Pill(text: String(localized: "In use"))
                            .accessibilityIdentifier("settings.inUse")
                    }
                }
                Group {
                    if credentials.kind == .team {
                        Text("Issuer \(credentials.issuerID)", comment: "kind:section-title")
                    }
                    Text("Key \(credentials.keyID) · \(account.role)")
                }
                .font(.subheadline.monospaced())
                .foregroundStyle(Palette.label2)
                .textSelection(.enabled)
                status
                    .padding(.top, 2)
            }
            Spacer(minLength: Spacing.medium)
            HStack(spacing: Spacing.xSmall) {
                Button("Test Connection", action: onTest)
                    .disabled(isTesting)
                    .accessibilityIdentifier("settings.test.\(credentials.keyID)")
                Button(role: .destructive, action: onRemove) {
                    Text("Remove…")
                        .foregroundStyle(Palette.err)
                }
                .accessibilityIdentifier("settings.remove.\(credentials.keyID)")
            }
            .controlSize(.regular)
        }
        .padding(.vertical, Spacing.xSmall)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings.key.\(credentials.keyID)")
    }

    @ViewBuilder
    private var status: some View {
        if isTesting {
            HStack(spacing: Spacing.xSmall) {
                ProgressView()
                    .controlSize(.mini)
                Text("Testing the connection…")
            }
            .font(.subheadline)
            .foregroundStyle(Palette.label2)
        } else if let failure {
            statusLine(failure.title, systemImage: "xmark.circle", tint: Palette.err)
                .help(failure.message(for: credentials.kind))
                .accessibilityIdentifier("settings.failure.\(credentials.keyID)")
        } else if let check {
            VStack(alignment: .leading, spacing: 3) {
                if credentials.kind == .individual {
                    // The API doesn't say which role: what the person can do.
                    statusLine(
                        String(localized: "What you can do in App Store Connect", comment: "kind:note · Settings → Accounts, what your own key does"),
                        systemImage: "checkmark", tint: Palette.label
                    )
                    connectionLine(check)
                    salesLine(check)
                } else {
                    salesLine(check)
                    connectionLine(check)
                }
            }
        } else {
            Text("Not checked yet. Test Connection shows what this key can do.")
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
        }
    }

    private func salesLine(_ check: KeyAccessCheck) -> some View {
        let isReadable = check.salesAccess == .readable && credentials.kind.canReadSales
        return statusLine(
            check.salesSummary(for: credentials.kind),
            systemImage: isReadable ? "checkmark" : "exclamationmark.triangle",
            tint: isReadable ? Palette.label : Palette.warnMark
        )
        .accessibilityIdentifier("settings.sales.\(credentials.keyID)")
    }

    private func connectionLine(_ check: KeyAccessCheck) -> some View {
        // "checked 2 hours ago" keeps up while Settings is open.
        TimelineView(.everyMinute) { context in
            statusLine(check.connectionSummary(now: context.date), systemImage: "checkmark", tint: Palette.label2, isSecondary: true)
        }
        .accessibilityIdentifier("settings.connection.\(credentials.keyID)")
    }

    private func statusLine(_ text: String, systemImage: String, tint: Color, isSecondary: Bool = false) -> some View {
        Label {
            Text(text)
                .foregroundStyle(isSecondary ? Palette.label2 : Palette.label)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(tint)
        }
        .font(.subheadline)
    }
}

//
//  OwnKeyStepsCard.swift
//  Atlas
//

import SwiftUI

/// "No key file in Downloads" for an own key (board 113, `co-mineno`): the
/// three steps that make one in App Store Connect, what to ask an Admin
/// for when the button isn't there, Choose File… and Open App Store
/// Connect.
struct OwnKeyStepsCard: View {
    let onChooseFile: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        Card(padding: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(OwnKeyCopy.missingTitle)
                        .atlasTextStyle(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(OwnKeyCopy.missingMessage)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    ForEach(Array(OwnKeyCopy.steps.enumerated()), id: \.offset) { index, step in
                        ConnectStepRow(number: index + 1, step: Text(step))
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("connect.own.steps")
                Text(OwnKeyCopy.noButton)
                    .atlasTextStyle(.footnote)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                Divider()
                HStack(spacing: Spacing.small) {
                    Spacer(minLength: 0)
                    Button(FoundKeyCopy.chooseFile, action: onChooseFile)
                        .secondaryButton()
                        .accessibilityIdentifier("connect.found.chooseFile")
                    Button(FoundKeyCopy.openAppStoreConnect) { openURL(OwnKeyCopy.appStoreConnectURL) }
                        .secondaryButton()
                        .accessibilityIdentifier("connect.openAppStoreConnect")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("connect.own.missing")
    }
}

#Preview {
    OwnKeyStepsCard {}
        .padding()
        .frame(width: 660)
}

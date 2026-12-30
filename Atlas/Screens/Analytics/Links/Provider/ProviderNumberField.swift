//
//  ProviderNumberField.swift
//  Atlas
//

import SwiftUI

/// The provider number's one field: it takes a whole campaign link or only
/// the number, and says what it found and for which account.
struct ProviderNumberField: View {
    @Binding var text: String
    let reading: ProviderNumberReading
    /// "Northpier Studio".
    let accountName: String?
    var onSubmit: () -> Void = {}

    static let title = String(localized: "Campaign link or number", comment: "kind:label · Provider number field")

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(Self.title)
                .atlasTextStyle(.headline)
                .accessibilityHidden(true)
            TextField(Self.title, text: $text, prompt: Text(verbatim: "https://apps.apple.com/app/…?pt=118834"))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .font(.callout.monospaced())
                .autocorrectionDisabled()
                .environment(\.layoutDirection, .leftToRight)
                .onSubmit(onSubmit)
                .accessibilityIdentifier("links.provider.field")
            line
        }
    }

    @ViewBuilder
    private var line: some View {
        switch reading {
        case .waiting:
            EmptyView()
        case let .found(number):
            Text(Self.foundText(number, accountName: accountName))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.ok)
                .lineLimit(2)
                .accessibilityIdentifier("links.provider.found")
        case let .problem(message):
            Text(message)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.warn)
                .lineLimit(2)
                .accessibilityIdentifier("links.provider.problem")
        }
    }

    static func foundText(_ number: String, accountName: String?) -> String {
        guard let accountName else { return String(localized: "Found \(number).", comment: "kind:status · Provider number field") }
        return String(localized: "Found \(number), for \(accountName).", comment: "kind:status · Provider number field: the number, then the account's name")
    }
}

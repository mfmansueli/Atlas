//
//  AccessibilityURLCard.swift
//  Atlas
//

import SwiftUI

/// The accessibility URL: one optional https address for the app, not
/// localized, on the product page of every device except Apple TV.
struct AccessibilityURLCard: View {
    let url: String
    let problem: String?
    let onChange: @MainActor (String) -> Void

    var body: some View {
        Card(padding: Spacing.medium + 2) {
            Text("\(Text("Accessibility URL").fontWeight(.semibold))\(Text(" · optional · one for the app, not localized").foregroundStyle(Palette.label2))")
                .font(.subheadline)
                .accessibilityHidden(true)
            TextField(String(localized: "Accessibility URL"), text: Binding(get: { url }, set: { onChange($0) }), prompt: Text(verbatim: "https://example.com/accessibility"))
                .textFieldStyle(.roundedBorder)
                .textContentType(.URL)
                .overlay {
                    if problem != nil {
                        RoundedRectangle(cornerRadius: Radius.flag, style: .continuous).strokeBorder(Palette.errMark, lineWidth: 1.5)
                    }
                }
                .accessibilityLabel(Text("Accessibility URL"))
                .accessibilityValue(Text(problem ?? url))
                .accessibilityIdentifier("appInformation.accessibility.url")
            if let problem {
                Text(problem)
                    .font(.subheadline)
                    .foregroundStyle(Palette.err)
                    .accessibilityIdentifier("appInformation.accessibility.urlProblem")
            }
            Text(
                "Shows immediately on the product page, except on Apple TV, once a version is on the App Store.",
                comment: "kind:description · Accessibility URL"
            )
            .font(.footnote)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("appInformation.accessibility.urlCard")
    }
}

#Preview {
    VStack {
        AccessibilityURLCard(url: "https://lumen.example/accessibility", problem: nil) { _ in }
        AccessibilityURLCard(url: "lumen.example/accessibility", problem: AccessibilityURLValidator.problem(in: "lumen.example")) { _ in }
    }
    .frame(width: 700)
    .padding()
}

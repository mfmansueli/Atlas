//
//  SampleNeedsSheet.swift
//  Atlas
//

import SwiftUI

/// What the Sample App shows instead of making it: Autopilot's screenshots
/// or a change to the app's code, made earlier, and what the person's own
/// app needs for it (README-DS §29).
struct SampleNeedsSheet: View {
    let need: SampleNeed

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(need.title)
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                Text(need.detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            switch need {
            case .screenshots: SampleNeedShots()
            case .code: SampleNeedDiff()
            }
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(need.needsTitle)
                    .atlasTextStyle(.headline)
                ForEach(SampleNeed.needs, id: \.self) { line in
                    Label {
                        Text(line)
                    } icon: {
                        Image(systemName: "checkmark").foregroundStyle(Palette.label2)
                    }
                    .atlasTextStyle(.callout)
                }
            }
            HStack(spacing: Spacing.medium) {
                Text(need.footer)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(String(localized: "Done", comment: "kind:button · Primary")) { dismiss() }
                    .primaryButton(isDefault: true)
                    .accessibilityIdentifier("sample.needs.done")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(Spacing.xxLarge)
        .frame(width: Metrics.sampleNeedsWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sample.needs.\(need.rawValue)")
    }
}

#Preview("Screenshots") {
    SampleNeedsSheet(need: .screenshots)
}

#Preview("Code") {
    SampleNeedsSheet(need: .code)
}

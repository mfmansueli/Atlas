//
//  LandscapeLanguagesPopover.swift
//  Atlas
//

import SwiftUI

/// The run's languages: every one the app has on the App Store, only the
/// primary, or some.
struct LandscapeLanguagesPopover: View {
    @Bindable var studio: ScreenshotStudioModel

    var body: some View {
        if let plan = studio.run?.plan {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text("Languages")
                    .atlasTextStyle(.headline)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(AutopilotLanguageMode.allCases, id: \.self) { mode in
                        RadioRow(title: GuidedLanguagesRow.title(mode, plan: plan), isSelected: plan.runChoice.languages == mode) {
                            studio.setLanguageMode(mode)
                        }
                        .accessibilityIdentifier("autopilot.landscape.languages.\(mode.rawValue)")
                    }
                }
                if plan.runChoice.languages == .all, let include = studio.includeNewLanguagesTitle(plan) {
                    Toggle(include, isOn: Binding { plan.includesNewLanguages } set: { studio.setIncludesNewLanguages($0) })
                        .toggleStyle(.checkbox)
                        .help(Text(studio.newLanguagesDetail))
                }
                if plan.runChoice.languages == .chosen { AutopilotLanguageChips(studio: studio, plan: plan) }
            }
            .padding(Spacing.large)
            .frame(width: Metrics.templateLanguagesWidth, alignment: .leading)
        }
    }
}

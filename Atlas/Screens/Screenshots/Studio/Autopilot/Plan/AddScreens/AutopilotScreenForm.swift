//
//  AutopilotScreenForm.swift
//  Atlas
//

import SwiftUI

/// "+ Add a Screen…": name, how to get there (or the assistant works it out
/// and adds it to the UI tests), and the caption in the primary language.
/// Apple Watch's has no caption: its screenshots are the captures.
struct AutopilotScreenForm: View {
    @Bindable var studio: ScreenshotStudioModel
    let client: String

    var body: some View {
        let draft = Binding { studio.screenDraft ?? AutopilotScreenDraft() } set: { studio.screenDraft = $0 }
        let display = draft.wrappedValue.displayType
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(display == .watch ? "New Apple Watch screen" : "New screen").font(.callout.weight(.semibold)).accessibilityAddTraits(.isHeader)
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.small, verticalSpacing: Spacing.xSmall) {
                GridRow {
                    Text("Name").foregroundStyle(Palette.label2)
                    TextField(display == .watch ? String(localized: "e.g. Today’s mood") : String(localized: "e.g. Insights"), text: draft.name)
                        .accessibilityIdentifier("autopilot.plan.form.name")
                }
                GridRow {
                    Text("How to get there").foregroundStyle(Palette.label2)
                    TextField(stepsPlaceholder(display), text: draft.steps)
                        .font(.system(.callout, design: .monospaced))
                        .disabled(draft.wrappedValue.worksOutSteps)
                        .accessibilityIdentifier("autopilot.plan.form.steps")
                }
                GridRow {
                    Color.clear.frame(width: 1, height: 1)
                    Toggle(String(localized: "Let \(client) write steps for \(studio.uiTestsName(on: display))"), isOn: draft.worksOutSteps)
                        .toggleStyle(.checkbox)
                        .accessibilityIdentifier("autopilot.plan.form.worksOutSteps")
                }
                if display.hasCaptions {
                    GridRow {
                        Text("Caption · \(studio.primaryLocale.shortName)").foregroundStyle(Palette.label2)
                        TextField(String(localized: "Optional · empty lets \(client) write it"), text: draft.caption)
                            .accessibilityIdentifier("autopilot.plan.form.caption")
                    }
                }
            }
            .font(.callout)
            .textFieldStyle(.roundedBorder)
            HStack {
                Text(captureNote(display))
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("autopilot.plan.form.note")
                Spacer()
                Button("Cancel") { studio.screenDraft = nil }
                    .accessibilityIdentifier("autopilot.plan.form.cancel")
                Button("Add Screen") { studio.addDraftScreen() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!draft.wrappedValue.canAdd || studio.plansMaximumScreens(on: display))
                    .accessibilityIdentifier("autopilot.plan.form.add")
            }
            .controlSize(.regular)
        }
        .padding(Spacing.medium)
        .background(Palette.fill1.opacity(0.5), in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("autopilot.plan.form")
    }

    private func stepsPlaceholder(_ display: ScreenshotDisplayType) -> String {
        display == .watch
            ? String(localized: "Scroll crown to Today → tap mood ring")
            : String(localized: "Tab “Insights” → wait for the chart")
    }

    /// Where the new screen is captured.
    private func captureNote(_ display: ScreenshotDisplayType) -> String {
        if display == .watch {
            return studio.run?.plan.displayTypes.contains(.iPhone) == false
                ? String(localized: "Captured on Apple Watch. No caption.", comment: "kind:description · Add a Screen… in an app only for Apple Watch")
                : String(localized: "Captured on Apple Watch paired with the iPhone simulator. No caption.")
        }
        if let device = studio.setDeviceWithoutIPhone {
            return String(
                localized: "Captured on \(device), like the rest.",
                comment: "kind:description · Add a Screen… in an app that isn't on iPhone; \"on Mac\""
            )
        }
        return String(localized: "Captured on iPhone and iPad, like the rest.")
    }
}

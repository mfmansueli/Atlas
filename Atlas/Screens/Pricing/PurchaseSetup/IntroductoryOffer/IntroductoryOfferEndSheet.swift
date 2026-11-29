//
//  IntroductoryOfferEndSheet.swift
//  Atlas
//

import SwiftUI

/// End… on a subscription's introductory offer: the last day new
/// subscribers get it, in every country or region it runs in. People
/// already in it keep it. Add to Review & Push queues the change; the push
/// sets each territory's end date (`IntroductoryOfferRemoval`).
struct IntroductoryOfferEndSheet: View {
    let subscriptionName: String
    /// "Free for 1 week · 175 countries or regions".
    let summary: String
    let problems: (Date) -> [IntroductoryOfferProblem]
    let onCancel: () -> Void
    let onAdd: (Date) -> Void

    @State private var day = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    @State private var showsProblems = false

    private var currentProblems: [IntroductoryOfferProblem] {
        problems(day)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Form {
                Section {
                    DatePicker(String(localized: "Last day", comment: "kind:field-label"), selection: $day, displayedComponents: .date)
                        .accessibilityIdentifier("pricing.introductoryOfferEnd.day")
                } footer: {
                    Text("New subscribers get it until the end of this day, in each country or region.", comment: "kind:hint")
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if showsProblems, !currentProblems.isEmpty {
                    Section {
                        ForEach(currentProblems, id: \.self) { problem in
                            Text(problem.message)
                                .font(.subheadline)
                                .foregroundStyle(Palette.err)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityIdentifier("pricing.introductoryOfferEnd.problems")
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            Divider()
            footer
        }
        .frame(width: 460)
        .frame(minHeight: 280, idealHeight: 320, maxHeight: 420)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.introductoryOfferEnd")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text("End introductory offer", comment: "kind:sheet-title")
                .font(.title2.weight(.semibold))
            Text("\(subscriptionName): \(summary). People already in it keep it.", comment: "kind:sheet-body")
                .font(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.top, Spacing.xLarge)
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            Spacer(minLength: 0)
            Button("Cancel", action: onCancel)
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("pricing.introductoryOfferEnd.cancel")
            Button("Add to Review & Push") {
                guard currentProblems.isEmpty else {
                    showsProblems = true
                    return
                }
                onAdd(day)
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .accessibilityIdentifier("pricing.introductoryOfferEnd.add")
        }
        .buttonBorderShape(.capsule)
        .padding(.horizontal, Spacing.xLarge)
        .padding(.vertical, Spacing.medium)
    }
}

//
//  AgeRatingRegionList.swift
//  Atlas
//

import SwiftUI

/// "By region": one row per country with a rating of its own, and one for
/// everywhere else, with what the answers add up to and what Apple shows
/// there now. The one that counts is heavier: Apple's, until something
/// waits in Review & Push.
struct AgeRatingRegionList: View {
    let preview: AgeRatingPreview
    let apple: AgeRatingTerritoryValues?
    let isSaved: Bool

    /// Countries outside the tables whose Apple rating differs; the rest
    /// are counted.
    private static let exceptionLimit = 3

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Grid(alignment: .leading, horizontalSpacing: Spacing.small, verticalSpacing: Spacing.xxSmall + 1) {
                GridRow {
                    Text("By region")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if apple != nil {
                        Text("Answers", comment: "kind:column · age rating by region: what your answers add up to")
                            .gridColumnAlignment(.trailing)
                        Text("Apple now", comment: "kind:column · age rating by region: what Apple shows there")
                            .gridColumnAlignment(.trailing)
                    }
                }
                .atlasTextStyle(.footnote)
                .foregroundStyle(Palette.label2)
                .accessibilityHidden(apple != nil)
                ForEach(AgeRatingRegion.allCases) { region in
                    row(region.title, answers: preview.title(in: region), apple: apple?.title(in: region))
                }
                row(
                    String(localized: "Everywhere else"),
                    answers: preview.effective.title,
                    apple: apple?.everywhereElse.map(AgeRatingTerritoryValues.title)
                )
                ForEach(exceptions, id: \.territoryID) { exception in
                    row(AgeRatingTerritoryValues.name(exception.territoryID), answers: preview.effective.title, apple: exception.title)
                }
            }
            if let others = otherExceptions {
                Text(others)
                    .atlasTextStyle(.footnote)
                    .foregroundStyle(Palette.label2)
            }
            Text(footnote)
                .atlasTextStyle(.footnote)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, Spacing.xxSmall)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appInformation.age.regions")
    }

    private var exceptions: [(territoryID: String, title: String)] {
        Array((apple?.exceptions ?? []).prefix(Self.exceptionLimit))
    }

    /// "4 more countries differ"; nil when the list has them all.
    private var otherExceptions: String? {
        let count = (apple?.exceptions.count ?? 0) - Self.exceptionLimit
        guard count > 0 else { return nil }
        return count == 1
            ? String(localized: "1 more country differs", comment: "kind:footnote · age rating by region: countries left out of the list")
            : String(localized: "\(count) more countries differ", comment: "kind:footnote · age rating by region: countries left out of the list")
    }

    private var footnote: String {
        guard apple != nil else {
            return String(
                localized: "Worked out from Apple’s published tables. Regulators in Australia and Brazil can replace them with an official rating.",
                comment: "kind:footnote · under the age rating by region"
            )
        }
        return String(
            localized: "Answers: from Apple’s published tables. Apple now: what the App Store shows, official ratings included.",
            comment: "kind:footnote · under the age rating by region, for its two columns"
        )
    }

    @ViewBuilder private func row(_ name: String, answers: String, apple: String?) -> some View {
        Divider()
            .gridCellUnsizedAxes(.horizontal)
        GridRow {
            Text(name)
                .fixedSize(horizontal: false, vertical: true)
            Text(answers)
                .fontWeight(self.apple == nil || !isSaved ? .semibold : .regular)
                .foregroundStyle(self.apple == nil || !isSaved ? Palette.label : Palette.label2)
            if self.apple != nil {
                Text(apple ?? "—")
                    .fontWeight(isSaved ? .semibold : .regular)
                    .foregroundStyle(isSaved ? Palette.label : Palette.label2)
            }
        }
        .atlasTextStyle(.subheadline)
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label(name, answers: answers, apple: apple))
    }

    private func label(_ name: String, answers: String, apple: String?) -> Text {
        guard let apple else { return Text("\(name), \(answers)", comment: "kind:accessibility · a country’s age rating") }
        return Text(
            "\(name), your answers \(answers), Apple now \(apple)",
            comment: "kind:accessibility · a country’s age rating: from the answers, then Apple’s"
        )
    }
}

#Preview {
    AgeRatingRegionList(
        preview: AgeRatingCalculator.preview(for: AgeRatingAnswers([.messaging: .affirmative])),
        apple: AgeRatingTerritoryValues(values: ["USA": "FOUR_PLUS", "BRA": "TWELVE_PLUS", "KOR": "ALL", "VNM": "ZERO_ZERO", "AUS": "FOUR_PLUS"]),
        isSaved: true
    )
    .frame(width: 236)
    .padding()
}

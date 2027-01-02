//
//  AppPriceSheet.swift
//  Atlas
//

import SwiftUI

/// Add Pricing… / Change Price…: the base country or region (the United
/// States unless the app's price is set elsewhere) and one of Apple's
/// price points there, Free first, each with its customer price and
/// proceeds, and when it starts: as soon as Apple allows, or on a day, with
/// today's price until then. Add to Review & Push queues the schedule.
struct AppPriceSheet: View {
    @Bindable var model: AppPriceAvailabilityModel

    @State private var territoryID: String
    /// The chosen point's App Store Connect ID.
    @State private var pointID: String?
    @State private var search = ""
    @State private var startsOnDate: Bool
    @State private var day: Date

    init(model: AppPriceAvailabilityModel) {
        self.model = model
        let queued = model.queuedPrice?.requests.first.flatMap(AppPriceAvailabilityRequests.priceSchedule(in:))
        _territoryID = State(initialValue: queued?.baseTerritoryID ?? model.defaultBaseTerritory.id)
        _pointID = State(initialValue: queued?.pricePointID ?? model.price.value?.current?.point?.appStoreConnectID)
        _startsOnDate = State(initialValue: queued?.startDay != nil)
        _day = State(initialValue: PriceStartCard.firstDay(queued?.startDay, today: model.today()))
    }

    private var ladder: PricePointLadder? {
        model.ladder(for: territoryID).value
    }

    private var territory: AppTerritory {
        let listed = model.territories.value?.first { $0.id == territoryID }
        return AppTerritory(id: territoryID, currencyCode: ladder?.currencyCode ?? listed?.currencyCode)
    }

    private var options: [AppTerritory] {
        let listed = model.territories.value ?? []
        return listed.contains { $0.id == territoryID } ? listed : [territory] + listed
    }

    private var selectedPoint: PricePoint? {
        ladder?.points.first { $0.appStoreConnectID == pointID }
    }

    private var canSchedule: Bool { model.canSchedulePrice(in: territoryID) }

    /// The day the new price starts; nil: as soon as Apple allows.
    private var startDay: String? {
        startsOnDate && canSchedule ? PriceSchedule.day(of: day) : nil
    }

    /// Today's price with nothing else scheduled is no change.
    private var isNoChange: Bool {
        selectedPoint.map { model.isTodaysPrice($0, in: territoryID) } ?? true
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                header
                Picker("Base country or region", selection: $territoryID) {
                    ForEach(options) { option in
                        Text(option.name).tag(option.id)
                    }
                }
                .accessibilityIdentifier("pricing.appPriceSheet.territory")
                points
                start
                notes
            }
            .padding(Spacing.xLarge)
            Divider()
            footer
        }
        .frame(width: Metrics.appPriceSheetWidth)
        .task { await model.loadTerritories() }
        .task(id: territoryID) { await model.loadLadder(for: territoryID) }
        .onChange(of: territoryID) { pointID = nil }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.appPriceSheet")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(model.price.value?.current == nil ? String(localized: "Add Pricing") : String(localized: "Change Price"))
                .font(.title2.weight(.semibold))
            Text("\(model.app.name)’s price in the base country or region. Apple prices the rest, following taxes and exchange rates.")
                .font(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var points: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            TextField("Find a price", text: $search, prompt: Text("Find a price, e.g. 2.99"))
                .textFieldStyle(.roundedBorder)
                .controlSize(.regular)
                .accessibilityIdentifier("pricing.appPriceSheet.search")
            Group {
                switch model.ladder(for: territoryID) {
                case .idle, .loading:
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case let .failed(message):
                    VStack(alignment: .leading, spacing: Spacing.small) {
                        InlineMessage.error(message)
                        Button("Try Again") { Task { await model.loadLadder(for: territoryID) } }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(Spacing.small)
                case let .loaded(ladder):
                    list(ladder)
                }
            }
            .frame(height: Metrics.appPricePointsHeight)
            .background(Palette.content, in: RoundedRectangle(cornerRadius: Radius.menuRow, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.menuRow, style: .continuous).strokeBorder(Palette.separator, lineWidth: 0.5))
        }
    }

    private func list(_ ladder: PricePointLadder) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(shown(ladder), id: \.self) { point in
                        RadioRow(
                            title: AppPriceText.price(point.customerPrice, currencyCode: ladder.currencyCode),
                            detail: point.customerPrice == 0
                                ? String(localized: "No proceeds")
                                : AppPriceText.proceeds(point.proceeds, currencyCode: ladder.currencyCode),
                            isSelected: point.appStoreConnectID == pointID
                        ) {
                            pointID = point.appStoreConnectID
                        }
                        .id(point.appStoreConnectID)
                        .accessibilityIdentifier("pricing.appPriceSheet.point.\(NSDecimalNumber(decimal: point.customerPrice).stringValue)")
                    }
                }
                .padding(.vertical, Spacing.xxSmall)
            }
            .onAppear {
                if let pointID { proxy.scrollTo(pointID, anchor: .center) }
            }
        }
    }

    private func shown(_ ladder: PricePointLadder) -> [PricePoint] {
        let wanted = search.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard !wanted.isEmpty else { return ladder.points }
        return ladder.points.filter { NSDecimalNumber(decimal: $0.customerPrice).stringValue.hasPrefix(wanted) }
    }

    private var start: some View {
        PriceStartCard(
            startsOnDate: $startsOnDate,
            day: $day,
            days: ManualPriceDays.range(today: model.today()),
            soonestNote: startNote,
            canSchedule: canSchedule,
            identifier: "pricing.appPriceSheet"
        )
    }

    private var startNote: String {
        if canSchedule { return String(localized: "Once Apple has processed the push.", comment: "kind:sheet-body") }
        return model.price.value?.current?.point == nil
            ? String(localized: "An app’s first price can’t start later.", comment: "kind:sheet-body")
            : String(localized: "A new base country or region can’t start later.", comment: "kind:sheet-body")
    }

    @ViewBuilder
    private var notes: some View {
        if let replaced = model.replacedPriceText(in: territoryID, from: startDay) {
            InlineMessage.warning(String(localized: "It takes the place of \(replaced).", comment: "kind:hint"))
        }
        if keptCount > 0 { note(AppPriceText.kept(keptCount)) }
        if let point = selectedPoint, point.customerPrice > 0 {
            note(String(localized: "A paid price needs an active Paid Applications agreement (App Store Connect → Business)."))
        }
    }

    /// Other countries or regions that keep a price set by hand.
    private var keptCount: Int {
        model.price.value?.current?.otherManualTerritoryIDs.count { $0 != territoryID } ?? 0
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var footer: some View {
        HStack {
            if let point = selectedPoint {
                Text(AppPriceText.newPrice(point.customerPrice, in: territory, from: startDay, keeping: keptCount))
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    // The day comes last.
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button("Cancel") { model.isPriceSheetPresented = false }
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("pricing.appPriceSheet.cancel")
            Button("Add to Review & Push") {
                guard let point = selectedPoint else { return }
                model.queuePrice(point, in: territory, from: startDay)
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .disabled(isNoChange)
            .accessibilityIdentifier("pricing.appPriceSheet.add")
        }
        .buttonBorderShape(.capsule)
        .padding(.horizontal, Spacing.xLarge)
        .padding(.vertical, Spacing.medium)
    }
}

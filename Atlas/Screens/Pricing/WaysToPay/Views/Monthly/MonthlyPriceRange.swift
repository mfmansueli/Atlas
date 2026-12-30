//
//  MonthlyPriceRange.swift
//  Atlas
//

import SwiftUI

/// Apple's range for the monthly price: 12 payments between the yearly price
/// and 1.5 times it. It moves over Apple's own prices and never past either
/// end; arrows and VoiceOver go one price at a time.
struct MonthlyPriceRange: View {
    /// Apple's prices inside its rule, lowest first; never empty.
    let points: [PricePoint]
    let price: Decimal?
    let currency: CurrencyFormat
    let onChange: (Decimal) -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: Spacing.xxSmall) {
            GeometryReader { proxy in
                track(width: proxy.size.width)
            }
            .frame(height: Metrics.payRangeHeight)
            .focusable()
            .focused($isFocused)
            .onMoveCommand { direction in
                switch direction {
                case .left, .down: step(-1)
                case .right, .up: step(1)
                default: break
                }
            }
            .accessibilityElement()
            .accessibilityLabel(rangeLabel)
            .accessibilityValue(price.map(currency.format) ?? "")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: step(1)
                case .decrement: step(-1)
                @unknown default: break
                }
            }
            .accessibilityIdentifier("waysToPay.monthly.range")
            HStack {
                Text("Lowest \(currency.format(lowest)) · \(yearly(lowest)) a year", comment: "kind:hint · the lowest price each month, and a year of it")
                Spacer(minLength: Spacing.small)
                Text("Highest \(currency.format(highest)) · \(yearly(highest)) a year", comment: "kind:hint · the highest price each month, and a year of it")
            }
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .accessibilityHidden(true)
        }
    }

    private func track(width: CGFloat) -> some View {
        let room = max(width - Metrics.payRangeKnob, 1)
        return ZStack(alignment: .leading) {
            Capsule()
                .fill(Palette.accentTint)
                .frame(height: Metrics.payRangeTrack)
            Circle()
                .fill(Palette.accent)
                .strokeBorder(Palette.raised, lineWidth: 1)
                .frame(width: Metrics.payRangeKnob, height: Metrics.payRangeKnob)
                .padding(Spacing.tiny)
                .overlay {
                    if isFocused { Circle().strokeBorder(Palette.accentTint, lineWidth: Spacing.tiny) }
                }
                .offset(x: room * share - Spacing.tiny)
        }
        .frame(maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
            isFocused = true
            move(to: (value.location.x - Metrics.payRangeKnob / 2) / room)
        })
    }

    private var lowest: Decimal { points.first?.customerPrice ?? 0 }
    private var highest: Decimal { points.last?.customerPrice ?? 0 }

    private func yearly(_ price: Decimal) -> String {
        currency.format(MonthlyPlanRule.total(price))
    }

    private var rangeLabel: Text {
        Text("Apple’s range for the monthly price: \(currency.format(lowest)) to \(currency.format(highest))", comment: "kind:accessibility-label")
    }

    /// Where the price is between the ends, 0…1.
    private var share: CGFloat {
        guard let price, highest > lowest else { return 0 }
        return min(max(((price - lowest) / (highest - lowest)).doubleValue, 0), 1)
    }

    private func move(to share: CGFloat) {
        let target = lowest + (highest - lowest) * Decimal(Double(min(max(share, 0), 1)))
        let nearest = points.min { ($0.customerPrice - target).magnitude < ($1.customerPrice - target).magnitude }
        if let nearest, nearest.customerPrice != price { onChange(nearest.customerPrice) }
    }

    private func step(_ offset: Int) {
        let current = price ?? lowest
        let next = offset > 0
            ? points.first { $0.customerPrice > current }
            : points.last { $0.customerPrice < current }
        if let next { onChange(next.customerPrice) }
    }
}

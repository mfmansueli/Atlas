//
//  WaysToPayPriceField.swift
//  Atlas
//

import SwiftUI

/// A price to type, in any of the App Store's currencies: "R$ 12,90" and
/// "12.90" are the same. What's typed goes on as it is; Return or leaving the
/// field settles it on one of Apple's prices.
struct WaysToPayPriceField: View {
    /// What it's for, for VoiceOver.
    let label: String
    let price: Decimal?
    let currency: CurrencyFormat
    var width = Metrics.payTableFieldWidth
    var alignment = TextAlignment.trailing
    var isWrong = false
    let onChange: (Decimal?) -> Void
    let onSettle: () -> Void

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(label, text: $text)
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(alignment)
            .monospacedDigit()
            .foregroundStyle(isWrong ? Palette.err : Palette.label)
            .frame(width: width)
            .focused($isFocused)
            .onChange(of: price, initial: true) { if !isFocused { text = shown } }
            .onChange(of: text) {
                guard isFocused else { return }
                onChange(WaysToPayAmount.price(from: text, currency: currency))
            }
            .onChange(of: isFocused) {
                guard !isFocused else { return }
                settle()
            }
            .onSubmit(settle)
            .accessibilityLabel(label)
    }

    private var shown: String { price.map(currency.format) ?? "" }

    private func settle() {
        onSettle()
        text = shown
    }
}

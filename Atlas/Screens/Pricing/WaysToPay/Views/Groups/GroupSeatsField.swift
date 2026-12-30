//
//  GroupSeatsField.swift
//  Atlas
//

import SwiftUI

/// From how many seats a step's price starts, read as it's typed.
struct GroupSeatsField: View {
    let seats: Int?
    var isWrong = false
    let onChange: (Int?) -> Void

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(String(localized: "From how many seats", comment: "kind:column"), text: $text)
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .fontWeight(.semibold)
            .foregroundStyle(isWrong ? Palette.err : Palette.label)
            .frame(width: Metrics.paySeatsFieldWidth)
            .focused($isFocused)
            .onChange(of: seats, initial: true) { if !isFocused { text = shown } }
            .onChange(of: text) {
                guard isFocused else { return }
                onChange(Int(text.filter(\.isNumber)))
            }
            .onChange(of: isFocused) { if !isFocused { text = shown } }
            .accessibilityLabel(Text("From how many seats", comment: "kind:column"))
    }

    private var shown: String { seats.map(String.init) ?? "" }
}

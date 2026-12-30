//
//  WrappingRowGrowth.swift
//  Atlas
//

import SwiftUI

/// The least width of a child that takes the rest of its line in a
/// `WrappingRow`; nil for one that keeps its own.
struct WrappingRowGrowth: LayoutValueKey {
    static let defaultValue: CGFloat? = nil
}

extension View {
    /// In a `WrappingRow`, takes the rest of its line, and goes to the next
    /// one when it can't have `minWidth`; without one it's never narrower
    /// than its content.
    func growsInRow(minWidth: CGFloat = .infinity, alignment: Alignment = .leading) -> some View {
        frame(maxWidth: .infinity, alignment: alignment)
            .layoutValue(key: WrappingRowGrowth.self, value: minWidth)
    }
}

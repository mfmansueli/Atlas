//
//  View+WaysToPayCell.swift
//  Atlas
//

import SwiftUI

extension View {
    /// A cell of a Ways to Pay table: every column as wide as the others,
    /// the first at the leading edge.
    func waysToPayCell(isFirst: Bool = false) -> some View {
        frame(minWidth: 0, maxWidth: .infinity, alignment: isFirst ? .leading : .trailing)
    }
}

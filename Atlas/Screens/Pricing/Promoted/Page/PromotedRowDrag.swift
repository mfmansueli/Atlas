//
//  PromotedRowDrag.swift
//  Atlas
//

import SwiftUI

/// Drags a promoted purchase's row and takes another one dropped on it;
/// nothing for a row that can't move.
struct PromotedRowDrag: ViewModifier {
    let owner: PromotedPurchaseOwner?
    @Binding var isTargeted: Bool
    let onDrop: (PromotedPurchaseOwner) -> Void

    func body(content: Content) -> some View {
        if let owner {
            content
                .draggable(owner.key)
                .dropDestination(for: String.self) { keys, _ in
                    guard let dropped = keys.first.flatMap(PromotedPurchaseOwner.init(key:)), dropped != owner else { return false }
                    onDrop(dropped)
                    return true
                } isTargeted: { isTargeted = $0 }
        } else {
            content
        }
    }
}

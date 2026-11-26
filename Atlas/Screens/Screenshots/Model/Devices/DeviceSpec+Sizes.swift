//
//  DeviceSpec+Sizes.swift
//  Atlas
//

import Foundation

// The sizes a device takes, as one line, and what's said when a file is
// another size (board 94: "Refuse a wrong size, saying which sizes the
// device takes").
extension DeviceSpec {
    /// "1320 × 2868, 1290 × 2796 or 1260 × 2736".
    var acceptedSizesTitle: String {
        let all = acceptedSizes.map(\.title)
        guard let last = all.last, all.count > 1 else { return all.first ?? mainSize.title }
        return String(
            localized: "\(all.dropLast().joined(separator: ", ")) or \(last)",
            comment: "kind:label · the sizes a device takes, e.g. 1320 × 2868, 1290 × 2796 or 1260 × 2736"
        )
    }

    /// The other spec of the same App Store Connect set that takes `size`
    /// (iPhone Duo's other display); nil when there's none.
    func sibling(taking size: PixelSize) -> DeviceSpec? {
        DeviceSpec.specs(for: displayType).first { $0.id != id && $0.accepts(size) }
    }

    /// "1179 × 2556 doesn’t fit iPhone 6.9″. Use 1320 × 2868, 1290 × 2796 or
    /// 1260 × 2736, upright or turned."; on iPhone Duo a size of the other
    /// display says which one to choose.
    func wrongSizeProblem(_ size: PixelSize) -> String {
        if let sibling = sibling(taking: size) {
            return String(
                localized: "\(size.title) is the size of \(sibling.name). Choose it in the device menu to add this file.",
                comment: "kind:error · a file for iPhone Duo's other display"
            )
        }
        return takesTurned
            ? String(
                localized: "\(size.title) doesn’t fit \(name). Use \(acceptedSizesTitle), upright or turned.",
                comment: "kind:error · a screenshot of a wrong size"
            )
            : String(localized: "\(size.title) doesn’t fit \(name). Use \(acceptedSizesTitle).", comment: "kind:error · a screenshot of a wrong size")
    }
}

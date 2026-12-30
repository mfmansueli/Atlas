//
//  PicturePixels.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// A picture's pixels at a size quick to read, for what its file format
/// doesn't say: whether any of it is see-through, and whether somebody
/// rounded its corners and filled them with a plain color.
struct PicturePixels {
    /// Enough to see a corner; small enough to read in a moment.
    static let side = 256
    /// How different two shades of one plain color can be, out of 255.
    private static let tolerance = 14
    /// A corner's radius, as a share of the side: Apple's own icons are
    /// rounded at about 22%. A run along the whole edge is a background.
    private static let radius = 0.03...0.42

    private let bytes: [UInt8]
    private let side = Self.side

    init?(_ image: CGImage) {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var bytes = [UInt8](repeating: 0, count: Self.side * Self.side * 4)
        let isDrawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: Self.side, height: Self.side, bitsPerComponent: 8, bytesPerRow: Self.side * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: Self.side, height: Self.side))
            return true
        }
        guard isDrawn else { return nil }
        self.bytes = bytes
    }

    /// No pixel lets anything through. The last couple of steps are the
    /// scaling's own rounding.
    var isOpaque: Bool {
        stride(from: 3, to: bytes.count, by: 4).allSatisfy { bytes[$0] >= 253 }
    }

    /// The four corners are the same plain near-white or near-black, cut in
    /// an arc: along both edges the color runs about as far, and much less
    /// far along the diagonal. A plain background runs along the whole edge.
    var hasRoundedCorners: Bool {
        let corners = [(0, 0), (side - 1, 0), (0, side - 1), (side - 1, side - 1)]
        let color = color(0, 0)
        guard Self.isPlain(color) else { return false }
        return corners.allSatisfy { corner in
            isCut(corner, color: color)
        }
    }

    private func isCut(_ corner: (x: Int, y: Int), color: (Int, Int, Int)) -> Bool {
        guard Self.isClose(self.color(corner.x, corner.y), color) else { return false }
        let stepX = corner.x == 0 ? 1 : -1
        let stepY = corner.y == 0 ? 1 : -1
        let across = run(from: corner, stepX: stepX, stepY: 0, color: color)
        let down = run(from: corner, stepX: 0, stepY: stepY, color: color)
        let diagonal = run(from: corner, stepX: stepX, stepY: stepY, color: color)
        let range = Self.radius.lowerBound * Double(side)...Self.radius.upperBound * Double(side)
        guard range.contains(Double(across)), range.contains(Double(down)) else { return false }
        let isEven = Double(min(across, down)) >= Double(max(across, down)) * 0.7
        return isEven && diagonal > 0 && Double(diagonal) <= Double(min(across, down)) * 0.6
    }

    /// How many pixels of `color` follow each other from `start`.
    private func run(from start: (x: Int, y: Int), stepX: Int, stepY: Int, color: (Int, Int, Int)) -> Int {
        var x = start.x
        var y = start.y
        var count = 0
        while (0..<side).contains(x), (0..<side).contains(y), Self.isClose(self.color(x, y), color) {
            count += 1
            x += stepX
            y += stepY
        }
        return count
    }

    private func color(_ x: Int, _ y: Int) -> (Int, Int, Int) {
        let index = (y * side + x) * 4
        return (Int(bytes[index]), Int(bytes[index + 1]), Int(bytes[index + 2]))
    }

    private static func isClose(_ left: (Int, Int, Int), _ right: (Int, Int, Int)) -> Bool {
        abs(left.0 - right.0) <= tolerance && abs(left.1 - right.1) <= tolerance && abs(left.2 - right.2) <= tolerance
    }

    /// Near white or near black: what an editor puts behind rounded corners.
    private static func isPlain(_ color: (Int, Int, Int)) -> Bool {
        let values = [color.0, color.1, color.2]
        return values.allSatisfy { $0 >= 235 } || values.allSatisfy { $0 <= 20 }
    }
}

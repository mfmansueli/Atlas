//
//  MenuBarNextUpBadge.swift
//  Atlas
//

import AppKit
import SwiftUI

/// The menu bar icon's Next up mark (board 97): beside the Atlas glyph, a
/// 6 pt warn dot and the count in tabular digits. Nothing at zero.
enum MenuBarNextUpBadge {
    /// The dot and the number after the glyph; empty at zero.
    static func title(count: Int) -> NSAttributedString {
        guard count > 0 else { return NSAttributedString(string: "") }
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .regular)
        let title = NSMutableAttributedString()
        let attachment = NSTextAttachment()
        attachment.image = dot
        let size = Metrics.menuBarNextUpDot
        attachment.bounds = CGRect(x: 0, y: (font.capHeight - size) / 2, width: size, height: size)
        title.append(NSAttributedString(string: " ", attributes: [.font: font, .kern: Metrics.menuBarNextUpGap]))
        title.append(NSAttributedString(attachment: attachment))
        title.append(NSAttributedString(string: " \(count)", attributes: [.font: font]))
        return title
    }

    private static var dot: NSImage {
        let size = Metrics.menuBarNextUpDot
        return NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            NSColor(Palette.warn).setFill()
            NSBezierPath(ovalIn: rect).fill()
            return true
        }
    }
}

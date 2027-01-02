//
//  DebugSnapshot.swift
//  Atlas
//

#if DEBUG
import AppKit

/// DEBUG-only: a picture of the window without WindowServer, for comparing
/// scenes with the design's PNGs while the screen is locked (when
/// `screencapture` can't read windows).
///
/// `-AtlasDebugSnapshot <seconds>` waits, renders the largest window (and a
/// sheet on it, placed where macOS puts sheets) through `cacheDisplay`, and
/// writes the PNG to file descriptor 3, which the launching shell opened
/// (`3> out.png`): inherited descriptors work inside the App Sandbox.
/// `-AtlasDebugWindowSize 1200x780` sizes the window first, and also works
/// alone, for `screencapture`. Atlas quits once the picture is written.
/// With `-AtlasDebugQuiet`, nothing shows on screen (`DebugQuietWindows`) and
/// the PNG goes to standard output, for `open -g --stdout out.png`.
/// Increase Contrast and Reduce Motion are `DebugSceneSettings`.
@MainActor
enum DebugSnapshot {
    static func startIfRequested(arguments: [String] = ProcessInfo.processInfo.arguments) {
        let delay = value(after: "-AtlasDebugSnapshot", in: arguments).flatMap(Double.init)
        let size = value(after: "-AtlasDebugWindowSize", in: arguments).flatMap(parseSize)
        let appearance = appearance(named: value(after: "-AtlasDebugAppearance", in: arguments))
        guard delay != nil || size != nil || appearance != nil else { return }
        Task { @MainActor in
            await prepareWindow(size: size, appearance: appearance)
            guard let delay else { return }
            try? await Task.sleep(for: .seconds(delay))
            await prepareForPicture(appearance: appearance)
            if let window = mainWindow(), let data = picture(of: window) {
                FileHandle(fileDescriptor: DebugQuietWindows.isRequested ? 1 : 3, closeOnDealloc: false).write(data)
            } else {
                NSLog("DebugSnapshot: no window to render")
            }
            exit(0)
        }
    }

    /// Sizes the window as soon as it exists, so the scene lays out once at
    /// that size.
    private static func prepareWindow(size: CGSize?, appearance: NSAppearance?) async {
        if let appearance { NSApplication.shared.appearance = appearance }
        for _ in 0..<40 {
            if let window = mainWindow() {
                if let size { resize(window, to: size) }
                if let appearance { window.appearance = appearance }
                break
            }
            try? await Task.sleep(for: .milliseconds(100))
        }
        // The window's saved frame can come back after the first one.
        guard let size else { return }
        try? await Task.sleep(for: .seconds(1))
        if let window = mainWindow(), window.frame.size != size { resize(window, to: size) }
    }

    /// Makes the window key, so filled buttons draw in the accent colour,
    /// not the grey of an inactive window (still grey while the screen is
    /// locked), and applies the appearance again to it and its sheet.
    private static func prepareForPicture(appearance: NSAppearance?) async {
        guard let window = mainWindow() else { return }
        if !DebugQuietWindows.isRequested {
            NSApplication.shared.activate()
            window.makeKeyAndOrderFront(nil)
        }
        guard let appearance else { return }
        window.appearance = appearance
        window.attachedSheet?.appearance = appearance
        try? await Task.sleep(for: .seconds(1))
    }

    /// "dark" or "light", with "-contrast" for Increase Contrast; nil keeps
    /// the system's.
    private static func appearance(named name: String?) -> NSAppearance? {
        switch name {
        case "dark": NSAppearance(named: .darkAqua)
        case "light": NSAppearance(named: .aqua)
        case "dark-contrast": NSAppearance(named: .accessibilityHighContrastDarkAqua)
        case "light-contrast": NSAppearance(named: .accessibilityHighContrastAqua)
        default: nil
        }
    }

    private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    private static func parseSize(_ text: String) -> CGSize? {
        let parts = text.split(separator: "x").compactMap { Double($0) }
        return parts.count == 2 ? CGSize(width: parts[0], height: parts[1]) : nil
    }

    private static func mainWindow() -> NSWindow? {
        NSApp.windows
            .filter { ($0.isVisible || DebugQuietWindows.isRequested) && $0.sheetParent == nil && $0.styleMask.contains(.titled) }
            .max { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }
    }

    private static func resize(_ window: NSWindow, to size: CGSize) {
        var frame = window.frame
        frame.origin.y += frame.height - size.height
        frame.size = size
        window.setFrame(frame, display: true)
    }

    /// The window's whole frame (title bar and toolbar included), with its
    /// sheet, and that sheet's own, drawn over it under the toolbar, centred.
    private static func picture(of window: NSWindow) -> Data? {
        guard let frameView = window.contentView?.superview, let base = render(frameView) else { return nil }
        dumpIfRequested(frameView.layer)
        guard window.attachedSheet != nil else { return base.representation(using: .png, properties: [:]) }
        let bounds = frameView.bounds
        let image = NSImage(size: bounds.size)
        image.addRepresentation(base)
        let composed = NSImage(size: bounds.size)
        composed.lockFocus()
        image.draw(in: bounds)
        var top = window.contentLayoutRect.maxY
        var parent = window
        while let sheet = parent.attachedSheet, let sheetView = sheet.contentView?.superview, let rendered = render(sheetView) {
            NSColor.black.withAlphaComponent(0.12).setFill()
            bounds.fill(using: .sourceAtop)
            let sheetImage = NSImage(size: sheetView.bounds.size)
            sheetImage.addRepresentation(rendered)
            let origin = CGPoint(x: (bounds.width - sheet.frame.width) / 2, y: top - sheet.frame.height)
            sheetImage.draw(in: CGRect(origin: origin, size: sheet.frame.size))
            top -= Spacing.xLarge
            parent = sheet
        }
        composed.unlockFocus()
        return png(composed)
    }

    /// `-AtlasDebugLayers YES` writes the layer tree to standard error, to
    /// find what a picture misses.
    private static func dumpIfRequested(_ layer: CALayer?, depth: Int = 0) {
        guard let layer, UserDefaults.standard.bool(forKey: "AtlasDebugLayers"), depth < 30 else { return }
        var facts = ["\(type(of: layer))", "\(layer.frame.integral)"]
        if layer.opacity < 1 { facts.append("opacity \(layer.opacity)") }
        if layer.isHidden { facts.append("hidden") }
        if layer.mask != nil { facts.append("mask") }
        if let filters = layer.filters, !filters.isEmpty { facts.append("filters \(filters)") }
        if let filter = layer.compositingFilter { facts.append("compositing \(filter)") }
        if layer.contents != nil { facts.append("contents") }
        if let view = layer.delegate as? NSView { facts.append("view \(type(of: view))") }
        FileHandle.standardError.write(Data((String(repeating: " ", count: depth) + facts.joined(separator: " · ") + "\n").utf8))
        for sublayer in layer.sublayers ?? [] { dumpIfRequested(sublayer, depth: depth + 1) }
    }

    /// Draws the view's layer tree: tables and lists draw only through
    /// their layers, and `cacheDisplay` misses them. Materials (sidebar,
    /// toolbar glass) can't be drawn offscreen, so the window's background
    /// goes underneath.
    private static func render(_ view: NSView) -> NSBitmapImageRep? {
        view.layoutSubtreeIfNeeded()
        // Tables make their rows only when they draw: draw once.
        view.window?.display()
        view.layoutSubtreeIfNeeded()
        guard let layer = view.layer, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds),
              let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        let cgContext = context.cgContext
        // The window's background is a material, drawn by WindowServer:
        // macOS 26's window grey instead.
        let isDark = (view.window?.appearance ?? view.effectiveAppearance).bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let dark = CGColor(srgbRed: 0.118, green: 0.118, blue: 0.129, alpha: 1)
        let light = CGColor(srgbRed: 0.937, green: 0.937, blue: 0.949, alpha: 1)
        cgContext.setFillColor(isDark ? dark : light)
        cgContext.fill(view.bounds)
        // Tinted glass cuts itself out with a mask that here would clear
        // everything drawn before it.
        let masks = cuttingLayers(in: layer)
        for mask in masks { mask.isHidden = true }
        layer.render(in: cgContext)
        for mask in masks { mask.isHidden = false }
        return rep
    }

    private static func cuttingLayers(in layer: CALayer) -> [CALayer] {
        let isCutting = !layer.isHidden && layer.compositingFilter.map { "\($0)".hasPrefix("dest") } == true
        return (isCutting ? [layer] : []) + (layer.sublayers ?? []).flatMap(cuttingLayers)
    }

    private static func png(_ image: NSImage) -> Data? {
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .png, properties: [:])
    }
}
#endif

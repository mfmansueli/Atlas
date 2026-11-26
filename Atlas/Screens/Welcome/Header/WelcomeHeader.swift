//
//  WelcomeHeader.swift
//  Atlas
//

import AppKit
import SwiftUI

/// The top of the welcome screens (board 45): the icon's own blue with
/// the mark alive in it and, on the large header, languages with their
/// flags (and now and then a price) appearing and changing round the
/// globe. Connect uses the compact header (the mark alone); Reading your
/// apps the large one with the tiles at double speed. With Reduce Motion
/// it's the still icon with eight languages round it: nothing travels,
/// turns or changes. One clock (the timeline) drives it all, and it stops
/// while the window can't be seen.
struct WelcomeHeader: View {
    enum Style: Hashable, Sendable {
        case large
        case compact
    }

    var style: Style = .large
    /// The mark's side, from the window's height.
    var markSize: CGFloat = 300
    /// 2 while Atlas reads the apps.
    var pace: Double = 1
    /// DEBUG scenes show the Reduce Motion header without the setting.
    var forcesStill = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var systemReducesMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    @State private var isWindowVisible = true
    @State private var start = Date.now

    /// The icon's light gradient, top to bottom, in either appearance.
    nonisolated static let gradient = AtlasIconGradient.light

    /// Still with Reduce Motion, read from SwiftUI and from
    /// `NSWorkspace` (whose changes the header follows), or when a DEBUG
    /// scene asks.
    nonisolated static func isStill(reduceMotion: Bool, systemReducesMotion: Bool, forcesStill: Bool) -> Bool {
        reduceMotion || systemReducesMotion || forcesStill
    }

    /// The clock stops while the header is still or its window can't be seen.
    nonisolated static func isPaused(isStill: Bool, isWindowVisible: Bool) -> Bool {
        isStill || !isWindowVisible
    }

    private var isStill: Bool {
        Self.isStill(reduceMotion: reduceMotion, systemReducesMotion: systemReducesMotion, forcesStill: forcesStill)
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: Self.isPaused(isStill: isStill, isWindowVisible: isWindowVisible))) { timeline in
                content(time: isStill ? 0 : timeline.date.timeIntervalSince(start), size: geometry.size)
            }
        }
        .background(LinearGradient(colors: Self.gradient, startPoint: .top, endPoint: .bottom))
        .background(WindowVisibilityReader(isVisible: $isWindowVisible))
        .clipped()
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification)) { _ in
            systemReducesMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("welcome.header")
    }

    private func content(time: TimeInterval, size: CGSize) -> some View {
        let motion = WelcomeMotion(time: time, pace: pace, isStill: isStill)
        return ZStack {
            RadialGradient(
                colors: [.white.opacity(0.32), .white.opacity(0)],
                center: UnitPoint(x: 0.5, y: 0.46), startRadius: 0, endRadius: 380
            )
            if style == .large {
                chips(time: time, size: size)
            }
            WelcomeMark(motion: motion)
                .frame(width: markSize, height: markSize)
                .offset(y: motion.floatOffset)
        }
        .frame(width: size.width, height: size.height)
    }

    private func chips(time: TimeInterval, size: CGSize) -> some View {
        let slots = WelcomeChipSlot.all.filter { !$0.isFar || size.width >= WelcomeChipSlot.farMinimumWidth }
        return ForEach(slots) { slot in
            WelcomeChipSlotView(slot: slot, time: time, pace: pace, isStill: isStill)
                .position(x: size.width * slot.x, y: size.height * slot.y + (isStill ? 0 : slot.drift(at: time)))
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    WelcomeHeader()
        .frame(width: 1200, height: 400)
}

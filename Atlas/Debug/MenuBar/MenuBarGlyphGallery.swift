//
//  MenuBarGlyphGallery.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// `mb-glyphs`: the menu bar icon in each state, large and at 16 and 18
/// points on light and dark bars, then a strip of the working loop's
/// frames and the moves between states, frame by frame.
struct MenuBarGlyphGallery: View {
    private static let states: [(MenuBarIconState, String)] = [
        (.idle, "Idle"), (.working, "Working"), (.needsYou, "Needs you"), (.paused, "Paused"), (.cantConnect, "Can’t connect"),
    ]
    /// Every sixth frame of the 84.
    private static let loopFrames = Array(stride(from: 0, to: MenuBarWorkingLoop.frameCount, by: 6))

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xLarge) {
                HStack(alignment: .top, spacing: Spacing.xLarge) {
                    ForEach(Self.states, id: \.1) { state, title in
                        stateCell(state, title: title)
                    }
                }
                Text(verbatim: "Working loop · one lap in 2.8 s · every 6th of 84 frames")
                    .font(.headline)
                HStack(spacing: Spacing.medium) {
                    ForEach(Self.loopFrames, id: \.self) { frame in
                        frameCell(.loop(frame: frame), caption: "\(frame)")
                    }
                }
                moves
            }
            .padding(Spacing.xxLarge)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle("Atlas")
    }

    private func stateCell(_ state: MenuBarIconState, title: String) -> some View {
        VStack(spacing: Spacing.small) {
            glyph(.still(state), size: 96)
                .foregroundStyle(Palette.label)
            bar(state, dark: false)
            bar(state, dark: true)
            Text(verbatim: title)
                .font(.callout.weight(.semibold))
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("glyph.\(title)")
    }

    /// A stretch of menu bar with the glyph at 16 and 18 points.
    private func bar(_ state: MenuBarIconState, dark: Bool) -> some View {
        HStack(spacing: Spacing.medium) {
            ForEach([CGFloat(16), 18], id: \.self) { size in
                glyph(.still(state), size: size)
                    .foregroundStyle(dark ? Color.white : Color.black)
            }
        }
        .padding(.horizontal, Spacing.medium)
        .frame(height: 24)
        .background(dark ? Color(white: 0.14) : Color(white: 0.93))
    }

    private var moves: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Text(verbatim: "Moves · frame by frame at 30 fps")
                .font(.headline)
            moveRow("Work starts", frames: Self.frames(from: .idle, to: .working, times: [0, 0.07, 0.14, 0.21, 0.28, 0.6]))
            moveRow("Work ends (after the lap)", frames: Self.frames(
                from: .working, to: .idle, times: [2.7, 2.8, 2.87, 2.94, 3.01, 3.08]
            ))
            moveRow("Needs you", frames: Self.frames(from: .idle, to: .needsYou, times: [0, 0.04, 0.1, 0.2, 0.3, 0.4, 0.5, 0.62]))
        }
    }

    private func moveRow(_ title: String, frames: [(TimeInterval, MenuBarGlyphFrame)]) -> some View {
        HStack(spacing: Spacing.medium) {
            Text(verbatim: title)
                .font(.callout)
                .frame(width: 180, alignment: .leading)
            ForEach(frames, id: \.0) { time, frame in
                frameCell(frame, caption: String(format: "%.2f s", time))
            }
        }
    }

    private func frameCell(_ frame: MenuBarGlyphFrame, caption: String) -> some View {
        VStack(spacing: Spacing.xSmall) {
            glyph(frame, size: 44)
                .foregroundStyle(Palette.label)
            HStack(spacing: Spacing.xSmall) {
                glyph(frame, size: 18).foregroundStyle(Color.black)
                    .padding(3).background(Color(white: 0.93))
                glyph(frame, size: 18).foregroundStyle(Color.white)
                    .padding(3).background(Color(white: 0.14))
            }
            Text(verbatim: caption)
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
        }
    }

    /// The player's frames at `times` after `from` turns into `target` at 0;
    /// from Working the loop starts a lap earlier, so work ends at 0.
    private static func frames(
        from: MenuBarIconState, to target: MenuBarIconState, times: [TimeInterval]
    ) -> [(TimeInterval, MenuBarGlyphFrame)] {
        var player = MenuBarGlyphPlayer(state: .idle)
        if from == .working {
            // A lap ago, so the one running when work ends finishes at 2.8 s.
            player.show(.working, animated: true, at: -AtlasMarkGeometry.MenuBar.Loop.period)
            player.show(target, animated: true, at: 0.1)
        } else {
            player.show(target, animated: true, at: 0)
        }
        return times.map { time in
            var copy = player
            return (time, copy.frame(at: time))
        }
    }

    private func glyph(_ frame: MenuBarGlyphFrame, size: CGFloat) -> some View {
        Image(nsImage: MenuBarGlyph.image(for: frame, size: size))
            .renderingMode(.template)
    }
}
#endif

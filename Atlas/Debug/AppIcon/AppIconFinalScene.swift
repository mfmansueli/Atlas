//
//  AppIconFinalScene.swift
//  Atlas
//

#if DEBUG
import AppKit
import SwiftUI

/// `icon-final`: the icon as Atlas draws it (flat, from
/// `AtlasMarkGeometry`, light and dark) next to the icon the build
/// compiled from `Atlas.icon` (with Icon Composer's glass, on the macOS
/// tile), at each of `AtlasMarkGeometry.AppIcon.previewSides`. The built
/// icon comes twice: `Atlas.icns` (the default, light rendition) and as
/// Finder and the Dock show it now, which follows the system's icon style
/// (System Settings → Appearance), not the window's appearance. The drawn
/// icon fills its square; the built one sits inside the system's icon
/// margins, so it looks smaller at the same size.
struct AppIconFinalScene: View {
    private enum Column: CaseIterable {
        case drawnLight, drawnDark, builtDefault, builtNow
    }

    /// `Atlas.icns`: the compiled icon's default rendition.
    private let builtDefault = Bundle.main.image(forResource: "Atlas")
    /// What Finder and the Dock show for this build.
    private let builtNow = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)

    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            VStack(alignment: .leading, spacing: Spacing.xxxLarge) {
                // The smaller sizes side by side in one grid, so they fit
                // the window together; full size (1024) below, a row each.
                Grid(alignment: .topLeading, horizontalSpacing: Spacing.xxLarge, verticalSpacing: Spacing.xxLarge) {
                    GridRow {
                        Text(verbatim: "")
                        ForEach(Column.allCases, id: \.self) { column in
                            Text(title(column))
                                .font(.headline)
                        }
                    }
                    ForEach(Self.sides.filter { $0 < AtlasMarkGeometry.canvas }, id: \.self) { side in
                        GridRow(alignment: .center) {
                            sideLabel(side)
                            ForEach(Column.allCases, id: \.self) { column in
                                cell(column, side: side)
                            }
                        }
                    }
                }
                ForEach(Self.sides.filter { $0 >= AtlasMarkGeometry.canvas }, id: \.self) { side in
                    ForEach(Column.allCases, id: \.self) { column in
                        VStack(alignment: .leading, spacing: Spacing.small) {
                            HStack(spacing: Spacing.small) {
                                sideLabel(side)
                                Text(title(column)).font(.headline)
                            }
                            cell(column, side: side)
                        }
                    }
                }
            }
            .padding(Spacing.xxLarge)
        }
        .navigationTitle("Atlas icon")
    }

    private static let sides = AtlasMarkGeometry.AppIcon.previewSides

    private func sideLabel(_ side: CGFloat) -> some View {
        Text(verbatim: "\(Int(side)) pt")
            .font(.callout.monospacedDigit())
            .foregroundStyle(Palette.label2)
    }

    private func title(_ column: Column) -> LocalizedStringKey {
        switch column {
        case .drawnLight: "Drawn · light"
        case .drawnDark: "Drawn · dark"
        case .builtDefault: "Built · Atlas.icns"
        case .builtNow: "Built · as Finder shows it"
        }
    }

    @ViewBuilder
    private func cell(_ column: Column, side: CGFloat) -> some View {
        switch column {
        case .drawnLight:
            AtlasIconPreview()
                .frame(width: side, height: side)
                .environment(\.colorScheme, .light)
                .accessibilityIdentifier("icon.drawn.light.\(Int(side))")
        case .drawnDark:
            AtlasIconPreview()
                .frame(width: side, height: side)
                .environment(\.colorScheme, .dark)
                .accessibilityIdentifier("icon.drawn.dark.\(Int(side))")
        case .builtDefault:
            built(builtDefault, side: side)
                .accessibilityIdentifier("icon.built.icns.\(Int(side))")
        case .builtNow:
            built(builtNow, side: side)
                .accessibilityIdentifier("icon.built.now.\(Int(side))")
        }
    }

    private func built(_ image: NSImage?, side: CGFloat) -> some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
            } else {
                Text("No icon in the bundle")
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
            }
        }
        .frame(width: side, height: side)
        .accessibilityLabel(Text("Atlas icon, as built"))
    }
}
#endif

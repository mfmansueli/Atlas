//
//  AtlasIconFileTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The app icon, `Atlas/SupportFiles/Atlas.icon` (the icon board, 26 Nov):
/// the source's eight layers as sent in `design/Atlas-icon-final`, and
/// its fill blue in light and dark, the same blues `AtlasMarkGeometry`
/// draws with. Read from the sources next to this file.
@Suite("Atlas.icon")
struct AtlasIconFileTests {
    /// The repository: three folders up from this file.
    private static let root = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private static let icon = root.appending(path: "Atlas/SupportFiles/Atlas.icon")
    private static let source = root.appending(path: "design/Atlas-icon-final/Atlas.icon")

    private static func json() throws -> [String: Any] {
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: icon.appending(path: "icon.json")))
        return try #require(object as? [String: Any])
    }

    private static func pngs(in folder: URL) throws -> Set<String> {
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.appending(path: "Assets").path)
        return Set(names.filter { $0.hasSuffix(".png") })
    }

    @Test func everyLayerIsTheSourcesAndNoOldOneIsLeft() throws {
        let json = try Self.json()
        let groups = try #require(json["groups"] as? [[String: Any]])
        let layers = groups.flatMap { ($0["layers"] as? [[String: Any]]) ?? [] }
        let named = Set(layers.compactMap { $0["image-name"] as? String })
        #expect(named.count == 8)
        #expect(named.contains("0-orbita-fina-tras.png"))
        #expect(named.contains("1-faixa-tras.png"))
        #expect(!named.contains("1-orbitas-tras.png"))
        let files = try Self.pngs(in: Self.icon)
        #expect(files == named, "Assets holds exactly the layers icon.json names")
        let sourceFiles = try Self.pngs(in: Self.source)
        #expect(files == sourceFiles)
        for name in files {
            let ours = try Data(contentsOf: Self.icon.appending(path: "Assets/\(name)"))
            let theirs = try Data(contentsOf: Self.source.appending(path: "Assets/\(name)"))
            #expect(ours == theirs, "\(name) is the source's")
        }
    }

    @Test func theGroupsAreTheSources() throws {
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: Self.source.appending(path: "icon.json")))
        let source = try #require(object as? [String: Any])
        let ours = try Self.json()
        for key in ["groups", "supported-platforms"] {
            let mineValue = try #require(ours[key], "\(key)")
            let theirsValue = try #require(source[key], "\(key)")
            let mine = try JSONSerialization.data(withJSONObject: mineValue, options: .sortedKeys)
            let theirs = try JSONSerialization.data(withJSONObject: theirsValue, options: .sortedKeys)
            #expect(mine == theirs, "\(key)")
        }
    }

    /// The new source has only a light fill; Atlas.icon adds the dark one
    /// as the old icon did, so the icon stays blue in Dark.
    @Test func theFillIsTheBoardsBlueInLightAndDark() throws {
        let json = try Self.json()
        #expect(!json.keys.contains("fill"), "one fill: the specializations")
        let fills = try #require(json["fill-specializations"] as? [[String: Any]])
        #expect(fills.count == 2)
        let lightFill = fills.first { !$0.keys.contains("appearance") }
        let darkFill = fills.first { ($0["appearance"] as? String) == "dark" }
        let light = try #require(lightFill)
        let dark = try #require(darkFill)
        try expect(light, toBe: AtlasMarkGeometry.backgroundLight)
        try expect(dark, toBe: AtlasMarkGeometry.backgroundDark)
    }

    private func expect(
        _ fill: [String: Any], toBe colors: (top: AtlasMarkGeometry.RGB, bottom: AtlasMarkGeometry.RGB),
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let value = try #require(fill["value"] as? [String: Any], sourceLocation: sourceLocation)
        let stops = try #require(value["linear-gradient"] as? [String], sourceLocation: sourceLocation)
        #expect(stops.count == 2, sourceLocation: sourceLocation)
        for (stop, rgb) in zip(stops, [colors.top, colors.bottom]) {
            #expect(stop.hasPrefix("srgb:"), sourceLocation: sourceLocation)
            let components = stop.dropFirst("srgb:".count).split(separator: ",").compactMap { Double($0) }
            let expected: [Double] = [rgb.red, rgb.green, rgb.blue, 1].map { Double($0) }
            #expect(components.count == 4, sourceLocation: sourceLocation)
            for (actual, want) in zip(components, expected) {
                #expect(abs(actual - want) < 0.001, "\(stop)", sourceLocation: sourceLocation)
            }
        }
    }
}

//
//  MCPStorePlatform.swift
//  Atlas
//

import Foundation

/// The listing tools' `platform` (ios, macos, visionos, tvos) and older
/// versions: which of the app's versions a call reads or writes
/// (`MCPVersionTarget`).
enum MCPStorePlatform {
    /// Argument names and App Store Connect's platforms.
    static let codes: [String: String] = ["ios": "IOS", "macos": "MAC_OS", "visionos": "VISION_OS", "tvos": "TV_OS"]

    static let schema = MCPToolDefinition.string("""
    ios, macos, visionos or tvos, when the app has several platforms: their versions and texts are separate. Leave it \
    out for the version the Store Page opens on (iOS first).
    """)

    /// "MAC_OS" for "macos" (or "MAC_OS"); throws for an unknown name.
    static func code(_ name: String) throws -> String {
        let lowered = name.lowercased().replacingOccurrences(of: "_", with: "")
        if let code = codes[lowered] { return code }
        throw MCPToolError.invalidArgument(name: "platform", expected: "ios, macos, visionos or tvos")
    }

    /// "macos" for `MAC_OS`.
    static func name(of platform: String) -> String? {
        codes.first { $0.value == platform }?.key
    }

    /// The platform `name` asks for, one the app has a version on; nil
    /// when none is asked for. Throws for a platform the app doesn't have.
    static func code(_ name: String?, among versions: [StorePageVersion], app: StoreApp) throws -> String? {
        guard let name else { return nil }
        let code = try code(name)
        guard !versions.contains(where: { $0.platformOrIOS == code }) else { return code }
        let names = Set(versions.compactMap(\.platformTitle)).sorted().formatted(.list(type: .and))
        let wanted = StorePageVersion.title(ofPlatform: code) ?? code
        throw MCPToolError.notFound("\(app.name) has no \(wanted) version in App Store Connect. Its platforms: \(names).")
    }

    /// Every version the picker lists, for `get_listing`'s `versions`.
    static func versionsJSON(_ content: StorePageContent) -> JSONValue {
        .array(content.versions.filter { !$0.isQueued }.map { version in
            var entry: [String: JSONValue] = [
                "versionString": .string(version.versionString),
                "state": .string(version.state.title),
                "editable": .bool(version.isEditable),
                "shown": .bool(version.id == content.version.id),
            ]
            if let platform = version.platform, let name = name(of: platform) { entry["platform"] = .string(name) }
            return .object(entry)
        })
    }
}

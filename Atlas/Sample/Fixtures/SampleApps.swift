//
//  SampleApps.swift
//  Atlas
//

import Foundation

/// The made-up apps: Lumen Journal, which the Sample App shows (README-DS
/// §29), and the others DEBUG scenes and tests list with it. Their IDs
/// start with 0, which no Apple ID does, so no link or request made with
/// one can reach a real app.
enum SampleApps {
    enum AppID {
        static let lumen = "0450000001"
        static let habitat = "0450000002"
        static let tempo = "0450000003"
        static let fieldnote = "0450000004"
        static let parcel = "0450000005"
        static let quiet = "0450000006"
    }

    /// Sorted by name, as `GET /v1/apps?sort=name` returns them.
    static let apps: [StoreApp] = [
        StoreApp(id: AppID.fieldnote, name: "Fieldnote Scanner", bundleID: "dev.northpier.fieldnote", sku: "FNOTE", primaryLocale: "en-US"),
        StoreApp(
            id: AppID.habitat,
            name: "Habitat — Plant Care",
            bundleID: "dev.northpier.habitat",
            sku: "HABITAT",
            primaryLocale: "en-US",
            icon: .symbol("leaf.fill", top: 0x63D891, bottom: 0x1E8C4E)
        ),
        StoreApp(
            id: AppID.lumen,
            name: "Lumen Journal",
            bundleID: "dev.northpier.lumen",
            sku: "LUMEN-01",
            primaryLocale: "en-US",
            icon: .symbol("moon.fill", top: 0x7C86FF, bottom: 0x3A2FB8)
        ),
        StoreApp(id: AppID.parcel, name: "Parcel Pal", bundleID: "dev.northpier.parcel", sku: "PARCEL", primaryLocale: "en-US"),
        StoreApp(id: AppID.quiet, name: "Quiet Timer", bundleID: "dev.northpier.quiet", sku: "QUIET", primaryLocale: "en-US"),
        StoreApp(
            id: AppID.tempo,
            name: "Tempo Metronome",
            bundleID: "dev.northpier.tempo",
            sku: "TEMPO-2",
            primaryLocale: "en-US",
            icon: .symbol("metronome.fill", top: 0xFFB65E, bottom: 0xE0602A)
        ),
    ]

    static var lumen: StoreApp { apps.first { $0.id == AppID.lumen }! }
}

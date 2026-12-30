//
//  AppInfoAttributes.swift
//  Atlas
//

import Foundation

/// The `appInfos` attributes the Store Page reads: which app info is the one
/// being prepared and which is live. `state` replaced `appStoreState`.
struct AppInfoAttributes: Decodable, Sendable {
    var appStoreState: String?
    var state: String?

    /// The newer state when Apple sends it, else the older one.
    var currentState: String? { state ?? appStoreState }

    /// The same, as Atlas reads it: `.unknown` when Apple's is missing or new.
    var infoState: AppInfoState { AppInfoState(apiValue: currentState) }
}

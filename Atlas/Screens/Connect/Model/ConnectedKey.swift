//
//  ConnectedKey.swift
//  Atlas
//

import Foundation

/// A key Connect just checked and saved: what the first run's next step
/// goes by (README-DS §27.3 for an own key, §27.1 for the rest).
struct ConnectedKey: Equatable, Sendable {
    var kind: AppStoreConnectKeyKind
    var check: KeyAccessCheck
}

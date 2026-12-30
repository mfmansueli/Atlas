//
//  EnvironmentValues+AppStoreConnectKeyKind.swift
//  Atlas
//

import SwiftUI

extension EnvironmentValues {
    /// The kind of key the window reads App Store Connect with: a view an
    /// own key can't read says "Needs a team key" in its place.
    @Entry var appStoreConnectKeyKind: AppStoreConnectKeyKind = .team
}

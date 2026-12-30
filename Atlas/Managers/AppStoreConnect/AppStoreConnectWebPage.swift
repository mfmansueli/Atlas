//
//  AppStoreConnectWebPage.swift
//  Atlas
//

import Foundation

/// App Store Connect's own pages, for what can only be done there.
enum AppStoreConnectWebPage {
    /// The app's versions and their texts.
    static func distribution(appID: StoreApp.ID) -> URL {
        URL(string: "https://appstoreconnect.apple.com/apps/\(appID)/distribution") ?? URL(filePath: "/")
    }

    /// The app's App Analytics, where Campaigns is.
    static func analytics(appID: StoreApp.ID) -> URL {
        URL(string: "https://appstoreconnect.apple.com/analytics/app/d30/\(appID)") ?? URL(filePath: "/")
    }
}

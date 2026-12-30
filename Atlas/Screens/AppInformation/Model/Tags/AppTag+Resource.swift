//
//  AppTag+Resource.swift
//  Atlas
//

import Foundation

extension AppTag {
    /// Apple shows a tag unless someone hid it.
    init(_ resource: AppStoreConnectResource<AppTagAttributes>) {
        self.init(id: resource.id, name: resource.attributes.name ?? resource.id, isShown: resource.attributes.visibleInAppStore ?? true)
    }
}

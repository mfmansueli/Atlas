//
//  PageSkeletonKey.swift
//  Atlas
//

import SwiftUI

/// Whether grey rows stand for a whole section, before its first read
/// (`LoadingMessage.isWholePage`).
struct PageSkeletonKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

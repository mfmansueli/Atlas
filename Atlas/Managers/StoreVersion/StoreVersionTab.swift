//
//  StoreVersionTab.swift
//  Atlas
//

import Foundation

/// The Store Page's two tabs, each with its own version's texts.
enum StoreVersionTab: String, Hashable, Sendable, CaseIterable {
    /// "On the App Store": what people see now.
    case live
    /// "Next Version": what's being written.
    case next
}

//
//  ChangeAppKeyValue.swift
//  Atlas
//

import Foundation

/// One row of Change the App…'s key-value box: “Branch · atlas/free-week
/// (new, from main)”, monospaced for paths and branches.
struct ChangeAppKeyValue: Identifiable, Hashable {
    var key: String
    var value: String
    var isMonospaced = false

    var id: String { key }
}

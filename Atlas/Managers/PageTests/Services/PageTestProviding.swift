//
//  PageTestProviding.swift
//  Atlas
//

import Foundation

/// Screenshots services that also know the app's page test. Without it (a
/// preview, a scene about something else) Screenshots doesn't offer one.
@MainActor
protocol PageTestProviding {
    var pageTests: any PageTestServices { get }
}

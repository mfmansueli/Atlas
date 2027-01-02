//
//  AppleWaitDebugLaunch.swift
//  Atlas
//

#if DEBUG
import Foundation

/// How a wait's DEBUG scene opens the page.
@MainActor
enum AppleWaitDebugLaunch {
    /// Why This Happens was clicked already (`wt-why`).
    static var explains = false
    /// Refresh was clicked already (`wt-open`).
    static var refreshes = false
}
#endif

//
//  OverviewDebugLaunch.swift
//  Atlas
//

#if DEBUG
import Foundation

/// What an `ov-` scene does once the page is there: open a sheet or a row,
/// or refresh into an error.
struct OverviewDebugLaunch {
    enum Opening {
        case questions
        case link
        case message
        case submit
        /// Asks for a grow plan, as the Autopilot bar does.
        case growPlan
    }

    /// Taken by the Overview once.
    @MainActor static var pending: OverviewDebugLaunch?

    var opens: Opening?
    /// The row that's open: its id, or how it starts.
    var row: String?
    var refreshes = false
    var showsEveryRow = false
}
#endif

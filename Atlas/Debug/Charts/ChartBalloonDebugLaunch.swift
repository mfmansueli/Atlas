//
//  ChartBalloonDebugLaunch.swift
//  Atlas
//

#if DEBUG
import Foundation

/// The balloon a DEBUG scene opens: the chart's accessibility identifier,
/// and which of its marks, counted from the last (0).
struct ChartBalloonDebugLaunch: Hashable {
    /// Read by the chart when it appears; nil opens none.
    @MainActor static var pending: ChartBalloonDebugLaunch?

    var chart: String
    var back: Int
}
#endif

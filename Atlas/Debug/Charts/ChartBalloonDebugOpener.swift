//
//  ChartBalloonDebugOpener.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Opens a chart's balloon in the scene that asks for it, with the chart
/// scrolled into view.
struct ChartBalloonDebugOpener: ViewModifier {
    let chart: String
    /// How many marks the chart has: none until its data arrives.
    let count: Int
    /// Opens the balloon of a mark, counted from the last.
    let open: (Int) -> Void

    private var launch: ChartBalloonDebugLaunch? {
        ChartBalloonDebugLaunch.pending.flatMap { $0.chart == chart ? $0 : nil }
    }

    func body(content: Content) -> some View {
        content
            .background { if launch != nil { ChartBalloonDebugReveal() } }
            .onChange(of: count, initial: true) { if count > 0, let launch { open(launch.back) } }
    }
}
#endif

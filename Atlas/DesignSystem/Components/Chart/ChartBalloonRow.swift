//
//  ChartBalloonRow.swift
//  Atlas
//

import SwiftUI

/// One series in a chart's balloon: its colour, its name in the legend and
/// its value, with the unit when the name doesn't say it.
struct ChartBalloonRow: Hashable, Identifiable {
    let name: String
    let value: String
    let fill: Color

    var id: String { name }
}

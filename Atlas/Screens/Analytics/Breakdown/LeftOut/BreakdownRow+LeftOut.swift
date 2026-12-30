//
//  BreakdownRow+LeftOut.swift
//  Atlas
//

extension BreakdownRow {
    /// A left-out territory's row in the list: never the identity it has
    /// among the territories that count.
    var leftOutID: String { "leftOut.\(id)" }
}

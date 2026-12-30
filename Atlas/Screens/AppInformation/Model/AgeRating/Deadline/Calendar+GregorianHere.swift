//
//  Calendar+GregorianHere.swift
//  Atlas
//

import Foundation

extension Calendar {
    /// Apple's dates are Gregorian, whatever calendar the Mac shows, and
    /// a day ends where the person is.
    static var gregorianHere: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }
}

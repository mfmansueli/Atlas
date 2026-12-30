//
//  AgeRatingDeadline+MCP.swift
//  Atlas
//

import Foundation

extension AgeRatingDeadline {
    /// For assistants: the questions by id, Apple's day and whether it went
    /// by.
    var mcpJSON: JSONValue {
        [
            "questions": .array(open.map { .string($0.rawValue) }),
            "by": .string(Self.lastDayISO),
            "isPast": .bool(isPast),
        ]
    }
}

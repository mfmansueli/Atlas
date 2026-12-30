//
//  ListingTextLimit+MCP.swift
//  Atlas
//

import Foundation

extension ListingTextLimit {
    /// `{"max": 30, "unit": "characters"}`.
    var mcpJSON: JSONValue {
        ["max": .int(maximum), "unit": .string(unit == .bytes ? "bytes" : "characters")]
    }
}

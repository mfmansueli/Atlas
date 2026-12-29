//
//  ConcurrentReads.swift
//  Atlas
//

import Foundation

/// Reads the same thing for several products, languages or countries, a few
/// at once instead of one after the other: App Store Connect takes about
/// half a second for each, and a page can need dozens.
enum ConcurrentReads {
    /// Fewer than a push sends at once: other sections may be reading too.
    static let width = 4

    /// What `read` returns for each item, in the items' order. The first
    /// error stops the rest. `arrived` hears of each as it comes in.
    static func map<Item: Sendable, Output: Sendable>(
        _ items: [Item],
        width: Int = Self.width,
        isolation: isolated (any Actor)? = #isolation,
        _ read: @escaping @Sendable (Item) async throws -> Output,
        arrived: (Item, Output) -> Void = { _, _ in }
    ) async throws -> [Output] {
        try await withThrowingTaskGroup(of: (Int, Output).self, isolation: isolation) { group in
            _ = isolation
            var outputs = [Output?](repeating: nil, count: items.count)
            var waiting = items.indices.makeIterator()
            for _ in 0..<max(width, 1) {
                guard let index = waiting.next() else { break }
                group.addTask { try await (index, read(items[index])) }
            }
            while let (index, output) = try await group.next() {
                outputs[index] = output
                arrived(items[index], output)
                guard let next = waiting.next() else { continue }
                group.addTask { try await (next, read(items[next])) }
            }
            return outputs.compactMap(\.self)
        }
    }
}

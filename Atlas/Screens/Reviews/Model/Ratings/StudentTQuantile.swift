//
//  StudentTQuantile.swift
//  Atlas
//

import Foundation

/// Student's t at the same tail as a normal value, for comparisons of a
/// few reviews, where the normal curve is too sure: with 10 reviews a
/// side, 99% needs about 3.25, not 2.58.
enum StudentTQuantile {
    /// The t value with `freedom` degrees of freedom whose tail matches the
    /// normal `normal`'s (Cornish–Fisher, Abramowitz & Stegun 26.7.5),
    /// within 0.01 from 3 degrees on; the normal value itself for infinite
    /// freedom.
    static func value(matching normal: Double, freedom: Double) -> Double {
        guard freedom.isFinite, freedom > 0 else { return normal }
        let square = normal * normal
        let first = (square + 1) * normal / 4
        let second = ((5 * square + 16) * square + 3) * normal / 96
        let third = (((3 * square + 19) * square + 17) * square - 15) * normal / 384
        let fourth = ((((79 * square + 776) * square + 1482) * square - 1920) * square - 945) * normal / 92160
        return normal + first / freedom + second / pow(freedom, 2) + third / pow(freedom, 3) + fourth / pow(freedom, 4)
    }

    /// Welch–Satterthwaite's degrees of freedom for two samples' means,
    /// from each one's variance and size.
    static func welchFreedom(variance: Double, count: Int, otherVariance: Double, otherCount: Int) -> Double {
        let left = variance / Double(count)
        let right = otherVariance / Double(otherCount)
        let denominator = left * left / Double(max(count - 1, 1)) + right * right / Double(max(otherCount - 1, 1))
        guard denominator > 0 else { return Double(max(min(count, otherCount) - 1, 1)) }
        return (left + right) * (left + right) / denominator
    }
}

//
//  TestSwitch.swift
//  AtlasTests
//

/// A value a test changes after it handed a closure that reads it.
@MainActor
final class TestSwitch {
    var isOn: Bool

    init(_ isOn: Bool) {
        self.isOn = isOn
    }
}

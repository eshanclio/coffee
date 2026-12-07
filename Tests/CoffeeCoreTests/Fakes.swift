import Foundation

@testable import CoffeeCore

@MainActor
final class FakePowerAssertion: PowerAsserting {
    private(set) var isHeld = false
    private(set) var acquireCalls = 0
    private(set) var lastKeepDisplayOn: Bool?
    var failNext = false

    func acquire(keepDisplayOn: Bool) throws {
        acquireCalls += 1
        lastKeepDisplayOn = keepDisplayOn
        if failNext {
            failNext = false
            throw PowerAssertionError.createFailed(-1)
        }
        isHeld = true
    }

    func release() {
        isHeld = false
    }
}

@MainActor
final class FakeTicker: Ticking {
    private(set) var isRunning = false
    private var onTick: (@MainActor () -> Void)?

    func start(_ onTick: @escaping @MainActor () -> Void) {
        self.onTick = onTick
        isRunning = true
    }

    func stop() {
        onTick = nil
        isRunning = false
    }

    func fire() {
        onTick?()
    }
}

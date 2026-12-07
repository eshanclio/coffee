import Foundation
import Testing

@testable import CoffeeCore

@MainActor
private final class Harness {
    var clock = Date(timeIntervalSince1970: 1_000_000)
    let assertion = FakePowerAssertion()
    let ticker = FakeTicker()
    let defaults = UserDefaults(suiteName: UUID().uuidString)!
    var controller: KeepAwakeController!

    init(seed: ((UserDefaults) -> Void)? = nil) {
        seed?(defaults)
        controller = KeepAwakeController(
            assertion: assertion,
            ticker: ticker,
            defaults: defaults,
            now: { [unowned self] in self.clock }
        )
    }
}

@MainActor @Test func startsOffAndRestoresSettings() throws {
    let h = Harness { d in
        d.set(false, forKey: "keepDisplayOn")
        d.set(try! JSONEncoder().encode(AwakeDuration.minutes(60)), forKey: "lastDuration")
    }
    #expect(!h.controller.isOn)
    #expect(!h.controller.keepDisplayOn)
    #expect(h.controller.lastDuration == .minutes(60))
    #expect(h.assertion.acquireCalls == 0)
}

@MainActor @Test func defaultsWhenNothingStored() {
    let h = Harness()
    #expect(h.controller.keepDisplayOn == true)
    #expect(h.controller.lastDuration == .indefinite)
}

@MainActor @Test func turnOnForDurationAcquiresAndSchedules() throws {
    let h = Harness()
    h.controller.turnOn(for: .minutes(30))
    #expect(h.controller.isOn)
    #expect(h.assertion.isHeld)
    #expect(h.controller.endDate == h.clock + 1800)
    #expect(h.ticker.isRunning)
    let data = try #require(h.defaults.data(forKey: "lastDuration"))
    #expect(try JSONDecoder().decode(AwakeDuration.self, from: data) == .minutes(30))
}

@MainActor @Test func indefiniteDoesNotRunTicker() {
    let h = Harness()
    h.controller.turnOn(for: .indefinite)
    #expect(h.controller.isOn)
    #expect(h.controller.endDate == nil)
    #expect(h.controller.remaining == nil)
    #expect(!h.ticker.isRunning)
}

@MainActor @Test func turnOnUntilDoesNotChangeLastDuration() {
    let h = Harness()
    h.controller.turnOn(for: .minutes(60))
    h.controller.turnOff()
    h.controller.turnOn(until: h.clock + 500)
    #expect(h.controller.endDate == h.clock + 500)
    #expect(h.controller.lastDuration == .minutes(60))
}

@MainActor @Test func toggleUsesLastDuration() {
    let h = Harness()
    h.controller.turnOn(for: .minutes(120))
    h.controller.toggle()
    #expect(!h.controller.isOn)
    #expect(!h.assertion.isHeld)
    #expect(!h.ticker.isRunning)
    h.controller.toggle()
    #expect(h.controller.isOn)
    #expect(h.controller.endDate == h.clock + 7200)
}

@MainActor @Test func tickUpdatesRemaining() {
    let h = Harness()
    h.controller.turnOn(for: .minutes(30))
    h.clock += 100
    h.ticker.fire()
    #expect(h.controller.remaining == 1700)
}

@MainActor @Test func tickAfterEndDateTurnsOff() {
    let h = Harness()
    h.controller.turnOn(for: .minutes(30))
    h.clock += 4000
    h.controller.tick()
    #expect(!h.controller.isOn)
    #expect(!h.assertion.isHeld)
    #expect(h.controller.endDate == nil)
}

@MainActor @Test func changingDisplayOptionWhileOnReacquires() {
    let h = Harness()
    h.controller.turnOn(for: .minutes(30))
    h.controller.keepDisplayOn = false
    #expect(h.assertion.acquireCalls == 2)
    #expect(h.assertion.lastKeepDisplayOn == false)
    #expect(h.controller.isOn)
}

@MainActor @Test func changingDisplayOptionWhileOffDoesNotAcquire() {
    let h = Harness()
    h.controller.keepDisplayOn = false
    #expect(h.assertion.acquireCalls == 0)
    #expect(h.defaults.bool(forKey: "keepDisplayOn") == false)
}

@MainActor @Test func acquireFailureLeavesControllerOff() {
    let h = Harness()
    h.assertion.failNext = true
    h.controller.turnOn(for: .minutes(30))
    #expect(!h.controller.isOn)
    #expect(h.controller.endDate == nil)
    #expect(h.controller.lastError != nil)
    #expect(!h.ticker.isRunning)
}

@MainActor @Test func successfulTurnOnClearsLastError() {
    let h = Harness()
    h.assertion.failNext = true
    h.controller.turnOn(for: .minutes(30))
    #expect(h.controller.lastError != nil)
    h.controller.turnOn(for: .minutes(30))
    #expect(h.controller.lastError == nil)
    h.assertion.failNext = true
    h.controller.turnOn(until: h.clock + 60)
    #expect(h.controller.lastError != nil)
    h.controller.turnOn(until: h.clock + 60)
    #expect(h.controller.lastError == nil)
}

@MainActor @Test func turnOnWhileOnReplacesSession() {
    let h = Harness()
    h.controller.turnOn(for: .minutes(30))
    h.controller.turnOn(for: .minutes(240))
    #expect(h.controller.endDate == h.clock + 14400)
    #expect(h.assertion.isHeld)
    #expect(h.assertion.acquireCalls == 2)
}

@MainActor @Test func displayOptionReacquireFailureTurnsOff() {
    let h = Harness()
    h.controller.turnOn(for: .minutes(30))
    h.assertion.failNext = true
    h.controller.keepDisplayOn = false
    #expect(!h.controller.isOn)
    #expect(!h.assertion.isHeld)
    #expect(h.controller.endDate == nil)
    #expect(h.controller.lastError != nil)
    #expect(!h.ticker.isRunning)
}

@MainActor @Test func turnOnUntilPastDateIsIgnored() {
    let h = Harness()
    h.controller.turnOn(until: h.clock - 10)
    h.controller.turnOn(until: h.clock)
    #expect(!h.controller.isOn)
    #expect(h.assertion.acquireCalls == 0)
    #expect(!h.ticker.isRunning)
    #expect(h.controller.endDate == nil)
}

@MainActor @Test func tickWhileOffRefreshesCurrentDate() {
    let h = Harness()
    let start = h.controller.currentDate
    h.clock += 3600
    h.controller.tick()
    #expect(!h.controller.isOn)
    #expect(h.controller.currentDate == start + 3600)
}

@MainActor @Test func successfulDisplayReacquireKeepsErrorClear() {
    let h = Harness()
    h.controller.turnOn(for: .minutes(30))
    h.controller.keepDisplayOn = false
    #expect(h.controller.isOn)
    #expect(h.controller.lastError == nil)
    #expect(h.assertion.acquireCalls == 2)
}

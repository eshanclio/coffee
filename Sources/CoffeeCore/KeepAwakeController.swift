import Foundation
import Observation

@MainActor @Observable
public final class KeepAwakeController {
    private enum Key {
        static let keepDisplayOn = "keepDisplayOn"
        static let lastDuration = "lastDuration"
    }

    @ObservationIgnored private let assertion: PowerAsserting
    @ObservationIgnored private let ticker: Ticking
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: @MainActor () -> Date

    public private(set) var isOn = false
    public private(set) var endDate: Date?
    public private(set) var currentDate: Date
    public private(set) var lastDuration: AwakeDuration
    public private(set) var lastError: PowerAssertionError?

    public var keepDisplayOn: Bool {
        didSet {
            defaults.set(keepDisplayOn, forKey: Key.keepDisplayOn)
            guard isOn, keepDisplayOn != oldValue else { return }
            do {
                try assertion.acquire(keepDisplayOn: keepDisplayOn)
                lastError = nil
            } catch {
                fail(error)
            }
        }
    }

    public var remaining: TimeInterval? {
        guard isOn, let endDate else { return nil }
        return endDate.timeIntervalSince(currentDate)
    }

    public init(
        assertion: PowerAsserting,
        ticker: Ticking,
        defaults: UserDefaults = .standard,
        now: @escaping @MainActor () -> Date = Date.init
    ) {
        self.assertion = assertion
        self.ticker = ticker
        self.defaults = defaults
        self.now = now
        self.currentDate = now()
        self.keepDisplayOn = defaults.object(forKey: Key.keepDisplayOn) as? Bool ?? true
        if let data = defaults.data(forKey: Key.lastDuration),
            let stored = try? JSONDecoder().decode(AwakeDuration.self, from: data)
        {
            self.lastDuration = stored
        } else {
            self.lastDuration = .indefinite
        }
    }

    public func turnOn(for duration: AwakeDuration) {
        lastDuration = duration
        if let data = try? JSONEncoder().encode(duration) {
            defaults.set(data, forKey: Key.lastDuration)
        }
        activate(endDate: duration.endDate(from: now()))
    }

    public func turnOn(until date: Date) {
        guard date > now() else { return }
        activate(endDate: date)
    }

    public func toggle() {
        if isOn {
            turnOff()
        } else {
            turnOn(for: lastDuration)
        }
    }

    public func turnOff() {
        ticker.stop()
        assertion.release()
        isOn = false
        endDate = nil
    }

    public func tick() {
        currentDate = now()
        if isOn, let endDate, endDate <= currentDate {
            turnOff()
        }
    }

    private func activate(endDate: Date?) {
        currentDate = now()
        do {
            // acquire replaces any session already held, so there is never more than one.
            try assertion.acquire(keepDisplayOn: keepDisplayOn)
        } catch {
            fail(error)
            return
        }
        lastError = nil
        isOn = true
        self.endDate = endDate
        if endDate != nil {
            ticker.start { [weak self] in self?.tick() }
        } else {
            ticker.stop()
        }
    }

    private func fail(_ error: Error) {
        lastError = error as? PowerAssertionError ?? .createFailed(-1)
        turnOff()
    }
}

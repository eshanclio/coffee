import Foundation

@MainActor
public protocol Ticking: AnyObject {
    func start(_ onTick: @escaping @MainActor () -> Void)
    func stop()
}

/// Fires once a second on the main run loop in `.common` mode, so it keeps
/// firing while a menu is open (menu tracking uses a non-default mode).
@MainActor
public final class RunLoopTicker: Ticking {
    private var timer: Timer?

    public init() {}

    public func start(_ onTick: @escaping @MainActor () -> Void) {
        stop()
        let timer = Timer(timeInterval: 1, repeats: true) { _ in
            MainActor.assumeIsolated { onTick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    isolated deinit {
        timer?.invalidate()
    }
}

import IOKit.pwr_mgt

public enum PowerAssertionError: Error, Equatable {
    case createFailed(Int32)
}

@MainActor
public protocol PowerAsserting: AnyObject {
    var isHeld: Bool { get }
    func acquire(keepDisplayOn: Bool) throws
    func release()
}

@MainActor
public final class IOKitPowerAssertion: PowerAsserting {
    private let name: String
    private var assertionID: IOPMAssertionID = IOPMAssertionID(kIOPMNullAssertionID)
    private var held = false

    public var isHeld: Bool { held }

    public init(name: String = "Coffee: Keep Awake") {
        self.name = name
    }

    public func acquire(keepDisplayOn: Bool) throws {
        release()
        // The kIOPMAssertionType macros are CFSTR and don't import into Swift.
        let type = keepDisplayOn ? "PreventUserIdleDisplaySleep" : "PreventUserIdleSystemSleep"
        var id = IOPMAssertionID(kIOPMNullAssertionID)
        let result = IOPMAssertionCreateWithName(
            type as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            name as CFString,
            &id
        )
        guard result == kIOReturnSuccess else {
            throw PowerAssertionError.createFailed(result)
        }
        assertionID = id
        held = true
    }

    public func release() {
        guard held else { return }
        IOPMAssertionRelease(assertionID)
        assertionID = IOPMAssertionID(kIOPMNullAssertionID)
        held = false
    }

    isolated deinit {
        release()
    }
}

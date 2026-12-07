import Foundation
import IOKit.pwr_mgt
import Testing

@testable import CoffeeCore

/// Returns the AssertType values this process currently holds whose AssertName matches `name`.
private func liveAssertions(named name: String) -> [String] {
    var dict: Unmanaged<CFDictionary>?
    guard IOPMCopyAssertionsByProcess(&dict) == kIOReturnSuccess,
        let byPID = dict?.takeRetainedValue() as? [Int: [[String: Any]]]
    else { return [] }
    let entries = byPID[Int(ProcessInfo.processInfo.processIdentifier)] ?? []
    return entries.filter { ($0["AssertName"] as? String) == name }.compactMap { $0["AssertType"] as? String }
}

@MainActor @Test func acquireCreatesDisplayAssertion() throws {
    let a = IOKitPowerAssertion(name: "CoffeeTest-1")
    try a.acquire(keepDisplayOn: true)
    #expect(a.isHeld)
    #expect(liveAssertions(named: "CoffeeTest-1") == ["PreventUserIdleDisplaySleep"])
    a.release()
    #expect(!a.isHeld)
    #expect(liveAssertions(named: "CoffeeTest-1").isEmpty)
}

@MainActor @Test func reacquireReplacesPreviousAssertion() throws {
    let a = IOKitPowerAssertion(name: "CoffeeTest-2")
    try a.acquire(keepDisplayOn: true)
    try a.acquire(keepDisplayOn: false)
    #expect(liveAssertions(named: "CoffeeTest-2") == ["PreventUserIdleSystemSleep"])
    a.release()
    a.release()  // double release is safe
    #expect(liveAssertions(named: "CoffeeTest-2").isEmpty)
}

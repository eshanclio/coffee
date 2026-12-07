import AppKit
import CoffeeCore
import SwiftUI

/// App-lifetime observers. On wake it re-checks the timed session (so an end
/// date that passed during sleep turns the app off) and the login item; when a
/// menu opens it refreshes the clock and login item so the menu is never stale.
@MainActor
final class AppEvents {
    // Held for the app's lifetime (owned by @State), so they are never removed.
    private let tokens: [NSObjectProtocol]

    init(controller: KeepAwakeController, loginItem: LoginItem) {
        let wake = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                controller.tick()
                loginItem.refresh()
            }
        }
        let menu = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification,
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                controller.tick()
                loginItem.refresh()
            }
        }
        tokens = [wake, menu]
    }
}

@main
struct CoffeeApp: App {
    @State private var controller: KeepAwakeController
    @State private var loginItem: LoginItem
    @State private var appEvents: AppEvents

    init() {
        let controller = KeepAwakeController(
            assertion: IOKitPowerAssertion(),
            ticker: RunLoopTicker()
        )
        _controller = State(initialValue: controller)
        let loginItem = LoginItem()
        _loginItem = State(initialValue: loginItem)
        _appEvents = State(initialValue: AppEvents(controller: controller, loginItem: loginItem))
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(controller: controller, loginItem: loginItem)
        } label: {
            Image(systemName: controller.isOn ? "cup.and.heat.waves.fill" : "cup.and.saucer")
        }
        .menuBarExtraStyle(.menu)
    }
}

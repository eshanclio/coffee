import CoffeeCore
import ServiceManagement
import SwiftUI

struct MenuContent: View {
    @Bindable var controller: KeepAwakeController
    let loginItem: LoginItem

    var body: some View {
        Toggle(
            "Keep Awake",
            isOn: Binding(
                get: { controller.isOn },
                set: { _ in controller.toggle() }
            ))

        if let remaining = controller.remaining {
            Text("Remaining: \(formatRemaining(remaining))")
        }

        if controller.lastError != nil {
            Text("Couldn't keep awake")
                .disabled(true)
        }

        Divider()

        Menu("Keep Awake For") {
            ForEach(AwakeDuration.presets, id: \.self) { preset in
                Toggle(
                    preset.title,
                    isOn: Binding(
                        get: { preset == controller.lastDuration },
                        set: { _ in controller.turnOn(for: preset) }
                    ))
            }

            Divider()

            Menu("Until…") {
                let hours = upcomingFullHours(from: controller.currentDate)
                if hours.isEmpty {
                    Text("No times left today")
                        .disabled(true)
                } else {
                    ForEach(hours, id: \.self) { hour in
                        Button(hour.formatted(date: .omitted, time: .shortened)) {
                            controller.turnOn(until: hour)
                        }
                    }
                }
            }
        }

        Divider()

        Toggle("Keep display on", isOn: $controller.keepDisplayOn)

        Toggle(
            "Launch at login",
            isOn: Binding(
                get: { loginItem.isEnabled },
                set: { loginItem.setEnabled($0) }
            ))

        if loginItem.lastError != nil || loginItem.needsApproval {
            Text(loginItem.needsApproval ? "Login item needs approval" : "Couldn't change login item")
                .disabled(true)
            Button("Open Login Items Settings…") {
                SMAppService.openSystemSettingsLoginItems()
            }
        }

        Divider()

        Button("Quit Coffee") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}

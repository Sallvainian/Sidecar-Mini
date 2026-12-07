import SidecarKit
import SwiftUI

@main
struct SidecarHostApp: App {
    @StateObject private var host = HostController()

    var body: some Scene {
        MenuBarExtra {
            HostMenu(host: host)
        } label: {
            Image(systemName: host.isStreaming ? "rectangle.on.rectangle.circle.fill" : "rectangle.on.rectangle")
        }

        Window("Arrange Displays", id: "arrange") {
            ArrangeView(arranger: host.arranger)
        }
        .windowResizability(.contentMinSize)
    }
}

private struct HostMenu: View {
    @ObservedObject var host: HostController
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(host.status)
        if let detail = host.detail {
            Text(detail)
        }
        Divider()
        PhoneList(host: host, browser: host.phones)
        if host.isStreaming {
            // The same choice as the phone's Displays sheet: the item shown is the one that
            // goes with the Mac's current choice, and picking an item picks its choice.
            Picker("Use As", selection: Binding(get: { DisplayChoiceRule.menuItem(for: host.displayChoice) },
                                                set: { item in
                                                    if let item { host.pickDisplayChoice(DisplayChoiceRule.choice(for: item)) }
                                                })) {
                ForEach(DisplayChoiceRule.MenuItem.allCases, id: \.self) { item in
                    Text(item.title).tag(Optional(item))
                }
            }
            .pickerStyle(.inline)
        }
        // Always shown, streaming or not: the choice holds for every session.
        Toggle("Share sound", isOn: Binding(get: { host.shareSound }, set: { host.setShareSound($0) }))
        Divider()
        Button("Arrange Displays…") {
            openWindow(id: "arrange")
            // A menu-bar-only app isn't frontmost by default; bring the window forward.
            NSApplication.shared.activate()
        }
        if !host.hasScreenRecording {
            Button("Allow Screen Recording…") { host.openScreenRecordingSettings() }
        }
        if !host.hasAccessibility {
            Button("Allow Accessibility (for touch input)…") { host.openAccessibilitySettings() }
        }
        if host.isStreaming {
            Button("Disconnect") { host.disconnect() }
        }
        Divider()
        Button("Reset Wi-Fi Security Key") { host.resetSecurityKey() }
        Button("Quit Sidecar Mini") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }
}

/// Phones with Sidecar Mini open, like the device list under Screen Mirroring in Control Center.
private struct PhoneList: View {
    @ObservedObject var host: HostController
    @ObservedObject var browser: HostBrowser

    var body: some View {
        Text("Phones")
        if browser.hosts.isEmpty {
            Text("Open Sidecar Mini on your iPhone")
        }
        ForEach(browser.hosts) { phone in
            if host.isStreaming, host.connectedDeviceName == phone.name {
                Text("✓ \(phone.name)")
            } else {
                Button("Connect to \(phone.name)") { host.connect(to: phone) }
            }
        }
    }
}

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
        Text("Wi-Fi pairing code: \(host.pairingCode)")
        Button("Copy Pairing Code") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(host.pairingCode, forType: .string)
        }
        Button("New Pairing Code") { host.resetPairingCode() }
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
        Button("Quit Sidecar Mini") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }
}

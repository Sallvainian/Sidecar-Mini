import Network
import SidecarKit
import SwiftUI

/// Mac stand-in for the phone app: proves the whole loop on one machine over localhost.
@main
struct SidecarViewerApp: App {
    init() {
        #if DEBUG
        // `Sidecar Mini Viewer -exportKey <hostID>` prints that Mac's key as JSON and quits. The
        // local simulator check (DeviceCheck/run.py) hands it to the phone app in the iPhone Duo
        // simulator, which has no iCloud Keychain to bring it. The Viewer already reads this key
        // to connect; debug builds only, so a release Viewer never prints a key.
        if let hostID = UserDefaults.standard.string(forKey: "exportKey") {
            let key = Trust.allHostKeys().first { $0.hostID == hostID }
            if let key, let json = try? JSONEncoder().encode(key) {
                FileHandle.standardOutput.write(json)
                exit(0)
            }
            FileHandle.standardError.write(Data("No key for the Mac with ID \(hostID) in the shared Keychain group.\n".utf8))
            exit(1)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup("Sidecar Mini Viewer") {
            ViewerRoot()
        }
        // iPhone Duo inner screen in points, so the first test matches the real target's shape.
        .defaultSize(width: 626, height: 890)
    }
}

@MainActor
final class ViewerModel: ObservableObject {
    @Published private(set) var session: ClientSession?
    @Published private(set) var state: ClientSession.State = .closed(nil)
    let browser = HostBrowser()

    private var screen: ScreenInfo?
    private var resizeTask: Task<Void, Never>?

    /// `open Viewer.app --args -connect 127.0.0.1` connects on launch (used for testing).
    var autoConnectHost: String? { UserDefaults.standard.string(forKey: "connect") }

    /// Uses the Mac's key from the shared Keychain group: the host with `hostID`, or for a bare
    /// address, the key this Mac created itself.
    func connect(to endpoint: NWEndpoint, hostID: String?) {
        let keys = Trust.allHostKeys()
        let thisMac = Host.current().localizedName
        guard let screen,
              let key = keys.first(where: { $0.hostID == hostID }) ?? keys.first(where: { $0.hostName == thisMac }) else {
            state = .closed("No key for this Mac yet. Open Sidecar Mini on the Mac first.")
            return
        }
        session?.stop()
        let session = ClientSession(endpoint: endpoint, key: key, screen: screen)
        session.onStateChange = { [weak self] state in
            MainActor.assumeIsolated {
                self?.state = state
                switch state {
                case .authenticationFailed, .refused, .closed: self?.session = nil
                default: break
                }
            }
        }
        self.session = session
        state = .connecting
        session.start()
    }

    func connect(toHost host: String) {
        connect(to: .hostPort(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: Wire.defaultPort)!), hostID: nil)
    }

    func disconnect() {
        session?.stop()
    }

    /// Window resizes arrive continuously; only tell the host once the size settles.
    func sizeChanged(_ size: CGSize, scale: CGFloat) {
        let info = ScreenInfo(deviceName: Host.current().localizedName ?? "Mac",
                              widthPixels: Int(size.width * scale), heightPixels: Int(size.height * scale),
                              scale: scale, maxRefreshRate: NSScreen.main?.maximumFramesPerSecond ?? 60)
        let isFirst = screen == nil
        screen = info
        if isFirst, let host = autoConnectHost {
            connect(toHost: host)
            return
        }
        resizeTask?.cancel()
        resizeTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            session?.updateScreen(info)
        }
    }
}

struct ViewerRoot: View {
    @StateObject private var model = ViewerModel()
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if let session = model.session {
                    VideoSurface(session: session)
                    if model.state != .streaming {
                        StatusPill(text: model.state == .connecting ? "Connecting…" : "Waiting for video…")
                    }
                } else {
                    HostList(model: model)
                }
            }
            .onAppear { model.sizeChanged(geometry.size, scale: displayScale) }
            .onChange(of: geometry.size) { _, size in model.sizeChanged(size, scale: displayScale) }
        }
        .background(Color.black)
        .onAppear { model.browser.start() }
    }
}

private struct HostList: View {
    @ObservedObject var model: ViewerModel
    @ObservedObject private var browser: HostBrowser

    init(model: ViewerModel) {
        self.model = model
        browser = model.browser
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Sidecar Mini").font(.largeTitle.bold())
            if case .closed(let error?) = model.state {
                Text(error).foregroundStyle(.red).font(.callout)
            }
            if case .refused(let refusal) = model.state {
                Text(refusal.message(thisDevice: "this viewer")).foregroundStyle(.red).font(.callout)
            }
            if model.state == .authenticationFailed {
                Text("The Mac didn't accept this viewer's key.").foregroundStyle(.red).font(.callout)
            }
            if browser.hosts.isEmpty {
                Text("Looking for Macs running Sidecar Mini…").foregroundStyle(.secondary)
            }
            ForEach(browser.hosts) { host in
                Button(host.name) { model.connect(to: host.endpoint, hostID: host.deviceID) }
                    .controlSize(.large)
            }
            Button("Connect to this Mac (localhost)") { model.connect(toHost: "127.0.0.1") }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}

private struct StatusPill: View {
    let text: String

    var body: some View {
        Text(text)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
    }
}

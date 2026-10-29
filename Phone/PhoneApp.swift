import Network
import SidecarKit
import SwiftUI
import UIKit

@main
struct SidecarPhoneApp: App {
    var body: some Scene {
        WindowGroup {
            PhoneRoot()
        }
    }
}

@MainActor
final class PhoneModel: ObservableObject {
    /// A Wi-Fi connection waiting for the user to type the Mac's pairing code.
    struct CodeRequest: Identifiable {
        let id = UUID()
        let hostName: String
        let endpoint: NWEndpoint
        let previousCodeFailed: Bool
    }

    @Published private(set) var session: ClientSession?
    @Published private(set) var state: ClientSession.State = .closed(nil)
    @Published var showsControls = false
    @Published var codeRequest: CodeRequest?
    /// While true, the Mac can start streaming as soon as the cable is plugged in.
    @Published private(set) var usbEnabled = true
    let browser = HostBrowser()

    private var usbListener: NWListener?
    private var resizeTask: Task<Void, Never>?
    private var currentHostName: String?

    private static let codesKey = "pairingCodes"
    static let edgeMarginKey = "edgeMargin"
    /// Enough to keep content clear of a ~55 pt corner radius.
    static let defaultEdgeMargin = 16.0

    init() {
        startUSBListener()
    }

    // MARK: - Wi-Fi

    func connect(to host: DiscoveredHost) {
        connect(hostName: host.name, endpoint: host.endpoint)
    }

    func connect(toAddress address: String) {
        let trimmed = address.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        connect(hostName: trimmed,
                endpoint: .hostPort(host: NWEndpoint.Host(trimmed), port: NWEndpoint.Port(rawValue: Wire.defaultPort)!))
    }

    func submitCode(_ code: String, for request: CodeRequest) {
        guard Pairing.isPlausible(code) else { return }
        var codes = savedCodes
        codes[request.hostName] = Pairing.normalize(code)
        UserDefaults.standard.set(codes, forKey: Self.codesKey)
        codeRequest = nil
        connect(hostName: request.hostName, endpoint: request.endpoint)
    }

    private var savedCodes: [String: String] {
        UserDefaults.standard.dictionary(forKey: Self.codesKey) as? [String: String] ?? [:]
    }

    private func connect(hostName: String, endpoint: NWEndpoint, previousCodeFailed: Bool = false) {
        guard let code = savedCodes[hostName] else {
            codeRequest = CodeRequest(hostName: hostName, endpoint: endpoint, previousCodeFailed: previousCodeFailed)
            return
        }
        currentHostName = hostName
        begin(ClientSession(endpoint: endpoint, pairingCode: code, screen: currentScreen()), endpoint: endpoint)
    }

    // MARK: - USB

    /// The Mac reaches this loopback-only port through the cable (usbmuxd), never over the network.
    private func startUSBListener() {
        guard usbListener == nil else { return }
        let parameters = FramedConnection.parameters()
        parameters.requiredInterfaceType = .loopback
        guard let listener = try? NWListener(using: parameters, on: NWEndpoint.Port(rawValue: Wire.usbPort)!) else { return }
        listener.newConnectionHandler = { [weak self] connection in
            MainActor.assumeIsolated { self?.acceptUSB(connection) }
        }
        listener.stateUpdateHandler = { [weak self, weak listener] state in
            guard case .failed = state else { return }
            MainActor.assumeIsolated {
                // Listeners can die while the app is suspended; bring it back.
                guard let self, listener === self.usbListener else { return }
                self.usbListener = nil
                if self.usbEnabled { self.startUSBListener() }
            }
        }
        listener.start(queue: .main)
        usbListener = listener
    }

    private func acceptUSB(_ connection: NWConnection) {
        guard usbEnabled else {
            connection.cancel()
            return
        }
        currentHostName = nil
        begin(ClientSession(incomingUSB: connection, screen: currentScreen()), endpoint: nil)
    }

    func enableUSB() {
        usbEnabled = true
        startUSBListener()
    }

    // MARK: - Session

    private func begin(_ newSession: ClientSession, endpoint: NWEndpoint?) {
        session?.stop()
        newSession.onStateChange = { [weak self, weak newSession] state in
            MainActor.assumeIsolated {
                guard let self, let newSession, newSession === self.session else { return }
                self.stateChanged(state, endpoint: endpoint)
            }
        }
        session = newSession
        state = .connecting
        showsControls = false
        UIApplication.shared.isIdleTimerDisabled = true
        newSession.start()
    }

    func disconnect() {
        // Don't let the cable immediately reconnect what the user just closed.
        usbEnabled = false
        usbListener?.cancel()
        usbListener = nil
        session?.stop()
    }

    /// Called by the stream view whenever its size changes — rotation, or folding/unfolding.
    func drawableChanged(points: CGSize, scale: CGFloat) {
        let info = screenInfo(points: points, scale: scale)
        resizeTask?.cancel()
        resizeTask = Task {
            // Rotation reports its final size at once; this only collapses rapid bursts (fold animation).
            try? await Task.sleep(for: .milliseconds(60))
            guard !Task.isCancelled else { return }
            session?.updateScreen(info)
        }
    }

    private func stateChanged(_ newState: ClientSession.State, endpoint: NWEndpoint?) {
        state = newState
        switch newState {
        case .authenticationFailed:
            if let hostName = currentHostName, let endpoint {
                var codes = savedCodes
                codes[hostName] = nil
                UserDefaults.standard.set(codes, forKey: Self.codesKey)
                codeRequest = CodeRequest(hostName: hostName, endpoint: endpoint, previousCodeFailed: true)
            }
            fallthrough
        case .closed:
            session = nil
            UIApplication.shared.isIdleTimerDisabled = false
        default:
            break
        }
    }

    /// The area the stream will occupy: the window minus its safe-area insets, so nothing
    /// lands under the rounded corners, camera cutout or home indicator.
    private func currentScreen() -> ScreenInfo {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = scene?.windows.first { $0.isKeyWindow } ?? scene?.windows.first
        let margin = CGFloat(UserDefaults.standard.object(forKey: Self.edgeMarginKey) as? Double ?? Self.defaultEdgeMargin)
        let bounds = window.map { window -> CGRect in
            let safe = window.safeAreaInsets
            return window.bounds.inset(by: UIEdgeInsets(top: max(safe.top, margin), left: max(safe.left, margin),
                                                        bottom: max(safe.bottom, margin), right: max(safe.right, margin)))
        } ?? scene?.screen.bounds ?? CGRect(x: 0, y: 0, width: 466, height: 678)
        return screenInfo(points: bounds.size, scale: scene?.screen.scale ?? 3)
    }

    private func screenInfo(points: CGSize, scale: CGFloat) -> ScreenInfo {
        ScreenInfo(deviceName: UIDevice.current.name,
                   widthPixels: Int((points.width * scale).rounded()),
                   heightPixels: Int((points.height * scale).rounded()),
                   scale: scale,
                   maxRefreshRate: UIScreen.main.maximumFramesPerSecond)
    }
}

struct PhoneRoot: View {
    @StateObject private var model = PhoneModel()

    var body: some View {
        Group {
            if let session = model.session {
                StreamScreen(model: model, session: session)
            } else {
                HostPicker(model: model)
            }
        }
        .onAppear { model.browser.start() }
        .sheet(item: $model.codeRequest) { request in
            PairingCodeSheet(request: request) { model.submitCode($0, for: request) }
                .presentationDetents([.medium])
        }
    }
}

private struct StreamScreen: View {
    @ObservedObject var model: PhoneModel
    let session: ClientSession
    @StateObject private var hinge = HingeMonitor()
    @AppStorage("laptopMode") private var laptopSetting = LaptopSetting.auto
    @AppStorage(PhoneModel.edgeMarginKey) private var edgeMargin = PhoneModel.defaultEdgeMargin
    /// Follows the slider while dragging; only applied on release, since each change resizes the Mac display.
    @State private var draftMargin: Double?

    /// iOS reports no side insets on some screens even though the rounded corners still clip
    /// there, so every side gets at least the user's edge margin.
    private func padded(_ insets: EdgeInsets) -> EdgeInsets {
        let margin = CGFloat(edgeMargin)
        return EdgeInsets(top: max(insets.top, margin), leading: max(insets.leading, margin),
                          bottom: max(insets.bottom, margin), trailing: max(insets.trailing, margin))
    }

    var body: some View {
        // The outer reader stays inside the safe area, so it can report the insets; the inner one
        // covers the whole screen so the split can sit exactly on the hinge.
        GeometryReader { safeArea in
            fullScreen(insets: padded(safeArea.safeAreaInsets))
        }
        .background(HingeReader(monitor: hinge))
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func fullScreen(insets: EdgeInsets) -> some View {
        GeometryReader { geometry in
            let laptop = isLaptop(geometry.size)
            // The hinge is at the physical middle of the screen, so split there rather than at
            // the middle of the safe area.
            let half = geometry.size.height / 2
            ZStack {
                VStack(spacing: 0) {
                    // Inset by the safe area so the Mac's menu bar and corners aren't hidden by the
                    // screen's rounded corners or camera. The Mac display is sized to exactly this area.
                    StreamView(session: session,
                               onResize: { model.drawableChanged(points: $0, scale: $1) },
                               onThreeFingerTap: { withAnimation { model.showsControls.toggle() } })
                        .padding(.top, insets.top)
                        .padding(.leading, insets.leading)
                        .padding(.trailing, insets.trailing)
                        .padding(.bottom, laptop ? 0 : insets.bottom)
                        .frame(height: laptop ? half : geometry.size.height)

                    if laptop {
                        InputDeck(session: session)
                            .padding(.leading, insets.leading)
                            .padding(.trailing, insets.trailing)
                            .padding(.bottom, insets.bottom)
                            .frame(height: half)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }

                if model.state != .streaming || model.showsControls {
                    controls
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(Color.black)
            .animation(.easeInOut(duration: 0.25), value: laptop)
        }
        .ignoresSafeArea()
    }

    /// Laptop layout needs the fold running across the screen (taller than wide), plus either
    /// the "On" setting or, on "Auto", a roughly right-angle bend.
    private func isLaptop(_ size: CGSize) -> Bool {
        switch laptopSetting {
        case .on: true
        case .off: false
        case .auto: size.height > size.width && hinge.isLaptopAngle
        }
    }

    private var controls: some View {
        VStack(spacing: 12) {
            Text(statusText).font(.headline)
            VStack(spacing: 6) {
                Picker("Laptop layout", selection: $laptopSetting) {
                    ForEach(LaptopSetting.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 240)
                Text(hingeText).font(.footnote).foregroundStyle(.secondary)
            }
            VStack(spacing: 2) {
                Slider(value: Binding(get: { draftMargin ?? edgeMargin }, set: { draftMargin = $0 }),
                       in: 0...48, step: 2) { editing in
                    if !editing, let draftMargin {
                        edgeMargin = draftMargin
                        self.draftMargin = nil
                    }
                }
                .frame(width: 240)
                Text("Edge margin: \(Int(draftMargin ?? edgeMargin)) pt — raise it if the edges are cut off")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if model.state == .streaming {
                Text("Tap with three fingers to hide").font(.footnote).foregroundStyle(.secondary)
            }
            Button("Disconnect", role: .destructive) { model.disconnect() }
                .buttonStyle(.borderedProminent)
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .transition(.opacity)
    }

    private var hingeText: String {
        guard let angle = hinge.angle else { return "Laptop layout · no hinge reported" }
        return "Laptop layout · hinge \(Int(angle.rounded()))°"
    }

    private var statusText: String {
        switch model.state {
        case .connecting: "Connecting…"
        case .waitingForVideo: "Waiting for the Mac…"
        case .streaming: "Connected over \(session.transport.rawValue)"
        case .authenticationFailed, .closed: "Disconnected"
        }
    }
}

/// Works on both iPhone Duo screens: the folded 466-pt-wide cover screen and the wider
/// unfolded inner screen. Content sits in one centered column capped at 440 pt.
private struct HostPicker: View {
    @ObservedObject var model: PhoneModel
    @ObservedObject private var browser: HostBrowser
    @State private var address = ""

    init(model: PhoneModel) {
        self.model = model
        browser = model.browser
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "rectangle.on.rectangle")
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(.tint)
                    Text("Sidecar Mini").font(.largeTitle.bold())
                    Text("Use this phone as an extra display for your Mac.")
                        .foregroundStyle(.secondary)
                }

                if case .closed(let error?) = model.state {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.callout)
                        .foregroundStyle(.red)
                }

                usbSection

                VStack(alignment: .leading, spacing: 10) {
                    Text("Macs on this Wi-Fi").font(.headline)
                    if browser.hosts.isEmpty {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Looking… open Sidecar Mini on your Mac.")
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 8)
                    }
                    ForEach(browser.hosts) { host in
                        Button { model.connect(to: host) } label: {
                            HStack {
                                Image(systemName: "laptopcomputer")
                                Text(host.name).lineLimit(1)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }
                            .padding(14)
                            .background(.quaternary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Or enter the Mac's address").font(.headline)
                    HStack {
                        TextField("192.168.1.20", text: $address)
                            .keyboardType(.numbersAndPunctuation)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { model.connect(toAddress: address) }
                        Button("Connect") { model.connect(toAddress: address) }
                            .buttonStyle(.borderedProminent)
                            .disabled(address.isEmpty)
                    }
                }
            }
            .frame(maxWidth: 440, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var usbSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("USB cable", systemImage: "cable.connector").font(.headline)
            if model.usbEnabled {
                Text("Plug into your Mac and it connects automatically — lower latency than Wi-Fi, no code needed.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                Button("Connect over USB Again") { model.enableUSB() }
                    .buttonStyle(.bordered)
            }
        }
    }
}

private struct PairingCodeSheet: View {
    let request: PhoneModel.CodeRequest
    let onSubmit: (String) -> Void
    @State private var code = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pair with \(request.hostName)").font(.title2.bold())
            Text("Enter the Wi-Fi pairing code from the Sidecar Mini menu on your Mac. You only need to do this once.")
                .foregroundStyle(.secondary)
            if request.previousCodeFailed {
                Label("That code didn't match. Check the Mac's menu for the current code.", systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .foregroundStyle(.red)
            }
            TextField("XXXX-XXXX", text: $code)
                .font(.title3.monospaced())
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .onSubmit { onSubmit(code) }
            Button("Connect") { onSubmit(code) }
                .buttonStyle(.borderedProminent)
                .disabled(!Pairing.isPlausible(code))
                .frame(maxWidth: .infinity)
        }
        .padding(24)
        .frame(maxWidth: 440)
        .onAppear { focused = true }
    }
}

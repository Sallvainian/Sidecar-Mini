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
    @Published private(set) var session: ClientSession?
    @Published private(set) var state: ClientSession.State = .closed(nil)
    /// The desktops of the screen this phone shows, as the Mac of the session on screen last
    /// reported them; nil until it has, and again when the session ends.
    @Published private(set) var desktops: DesktopList?
    /// What this phone's screen shows on the Mac (a copy of its main display, an extra screen,
    /// or every screen at once), as the Mac of the session on screen last reported it; nil
    /// until it has, and again when the session ends. The Displays sheet marks this choice
    /// and no other: a tap in the sheet only asks the Mac.
    @Published private(set) var displayChoice: DisplayChoice?
    /// The Displays sheet's pictures, as the Mac of the session on screen last sent them, by
    /// the choice each belongs under; empty until it has, and again when the session ends.
    @Published private(set) var displayPictures: [DisplayChoice: UIImage] = [:]
    @Published var showsControls = false
    /// Whether the laptop deck shows its six extra keys. Not saved: it lasts as long as the app
    /// runs, through the deck going away and coming back, and starts false at each launch.
    @Published var extraKeysOpen = false
    /// Explains why a Mac can't be reached yet (its key hasn't synced here).
    @Published var trustProblem: String?
    /// How many Macs' keys have arrived through iCloud Keychain.
    @Published private(set) var trustedMacCount = 0
    /// While true, the Mac can start streaming as soon as the cable is plugged in.
    @Published private(set) var usbEnabled = true
    let browser = HostBrowser()

    private var usbListener: NWListener?
    private var wifiListener: NWListener?
    /// Connections a Mac opened that are still in the encrypted handshake, oldest first. Until one
    /// finishes it hasn't shown that it holds a key this iPhone trusts, so it must not disturb
    /// the session on screen.
    private var incoming: [ClientSession] = []
    /// A device that connects and then says nothing would otherwise wait here for good.
    private static let maxIncoming = 4
    private var keys: [HostKey] = []
    /// The Mac being dialled and the keys not yet tried for it, while its list entry didn't say
    /// which key is its own (see `Trust.candidateKeys`).
    private var keysLeftToTry: (host: DiscoveredHost, keys: [HostKey])?
    private var resizeTask: Task<Void, Never>?
    private let backgroundAudio = BackgroundAudio()
    /// Plays the Mac's sound for the session on screen, while the Mac sends any.
    let macSound = MacSoundPlayer()

    /// iOS tells apps only "iPhone", so the user types the name they gave this phone; the Mac
    /// shows it in its phone list and as the display's name.
    @Published private(set) var deviceName = UserDefaults.standard.string(forKey: PhoneModel.deviceNameKey)
        ?? UIDevice.current.name
    static let deviceNameKey = "deviceName"

    /// New key: the old "edgeMargin" was added on top of the safe area and defaulted to 16 pt.
    static let edgeMarginKey = "streamEdgeMargin"
    /// Enough that the Mac's menu bar clears the screen's rounded corners.
    static let defaultEdgeMargin = 16.0
    /// The keyboard and trackpad stay clear of the rounded corners and home indicator.
    static let deckMargin = 16.0
    /// The More panel's switch "Three-finger swipe for Undo and Redo"; off until the user turns it on.
    static let threeFingerSwipeKey = "threeFingerSwipe"

    init() {
        #if targetEnvironment(simulator)
        // The simulator check (PhoneSimTests) plays the Mac and hands over its key here, and the
        // local simulator check (DeviceCheck/run.py) hands over the real Mac app's key: the
        // simulator has no iCloud Keychain to bring one, and Xcode gives the test no access to
        // this app's Keychain. Never compiled for a real phone.
        if let json = ProcessInfo.processInfo.environment["SIDECAR_TEST_MAC_KEY"]?.data(using: .utf8),
           let key = try? JSONDecoder().decode(HostKey.self, from: json) {
            Trust.save(key)
        }
        // The same check starts each test from a fresh install's settings; the test that
        // restarts the app leaves this out, so what was saved is read back.
        if ProcessInfo.processInfo.environment["SIDECAR_TEST_RESET"] != nil {
            for key in ["laptopMode", "deckMode", DeckLayoutChoice.storageKey, Self.threeFingerSwipeKey] {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
        #endif
        refreshKeys()
        startUSBListener()
        startWiFiListener()
        UIDevice.current.isBatteryMonitoringEnabled = true
        NotificationCenter.default.addObserver(forName: UIDevice.batteryStateDidChangeNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.cableStateChanged() }
        }
    }

    /// iOS doesn't say whether a cable to a Mac is attached, but such a cable always charges the
    /// phone, so "not charging" means it is out. Disconnect turned USB off so the cable wouldn't
    /// reconnect at once; with the cable gone that has done its job, and the next plug-in should
    /// connect by itself again.
    private func cableStateChanged() {
        if UIDevice.current.batteryState == .unplugged, !usbEnabled { enableUSB() }
    }

    /// Called when the app comes to the foreground: listeners may have been torn down while
    /// suspended, and iCloud Keychain may have delivered a new Mac's key.
    func appBecameActive() {
        // Only the silence stops: the Mac's sound, if it plays, goes on.
        backgroundAudio.stop(keepSessionActive: macSound.isPlaying)
        session?.setPaused(false)
        refreshKeys()
        if usbEnabled { startUSBListener() }
        startWiFiListener()
    }

    /// Keeps a live session connected while the app is out of sight.
    func appEnteredBackground() {
        guard let session else { return }
        session.setPaused(true)
        backgroundAudio.start()
    }

    /// Re-reads the Mac keys iCloud Keychain has synced; the Wi-Fi listener reloads if they changed.
    func refreshKeys() {
        let latest = Trust.allHostKeys()
        trustedMacCount = latest.count
        guard latest != keys else { return }
        keys = latest
        // Both listeners check these keys during the TLS handshake, so restart them.
        wifiListener?.cancel()
        wifiListener = nil
        startWiFiListener()
        usbListener?.cancel()
        usbListener = nil
        if usbEnabled { startUSBListener() }
    }

    // MARK: - Connecting from the phone

    func connect(to host: DiscoveredHost) {
        refreshKeys()
        var candidates = Trust.candidateKeys(forHostID: host.deviceID, in: keys)
        guard !candidates.isEmpty else {
            trustProblem = Self.missingKeyMessage(host.name)
            return
        }
        let first = candidates.removeFirst()
        begin(ClientSession(endpoint: host.endpoint, key: first, screen: currentScreen()))
        keysLeftToTry = candidates.isEmpty ? nil : (host, candidates)
    }

    func connect(toAddress address: String) {
        let trimmed = address.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        refreshKeys()
        // An address doesn't say which Mac it is, so this only works with exactly one known Mac.
        guard keys.count == 1, let key = keys.first else {
            trustProblem = keys.isEmpty ? Self.missingKeyMessage(trimmed)
                : "Several Macs trust this iPhone, so pick yours from the list instead of typing an address."
            return
        }
        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(trimmed), port: NWEndpoint.Port(rawValue: Wire.defaultPort)!)
        begin(ClientSession(endpoint: endpoint, key: key, screen: currentScreen()))
    }

    private static func missingKeyMessage(_ macName: String) -> String {
        "This iPhone doesn't have \(macName)'s key yet. Both devices need the same Apple Account with "
            + "iCloud Keychain turned on (Settings → your name → iCloud → Passwords & Keychain). "
            + "Open Sidecar Mini on the Mac, then try again in a moment."
    }

    // MARK: - Connections from the Mac

    /// The Mac reaches this loopback-only port through the cable (usbmuxd), never over the network.
    /// It requires the same key as Wi-Fi: other apps on this phone can't get it, so whatever is
    /// at the other end of the cable has to be a Mac that this Apple Account trusts.
    private func startUSBListener() {
        guard usbListener == nil else { return }
        let parameters = Trust.serverParameters(keys)
        parameters.requiredInterfaceType = .loopback
        guard let listener = try? NWListener(using: parameters, on: NWEndpoint.Port(rawValue: Wire.usbPort)!) else { return }
        listener.newConnectionHandler = { [weak self] connection in
            MainActor.assumeIsolated { self?.accept(connection, transport: .usb) }
        }
        listener.stateUpdateHandler = { [weak self, weak listener] state in
            guard case .failed = state else { return }
            MainActor.assumeIsolated {
                // Listeners can die while the app is suspended; appBecameActive restarts them.
                if let self, listener === self.usbListener { self.usbListener = nil }
            }
        }
        listener.start(queue: .main)
        usbListener = listener
    }

    /// While the app is open, the Mac's menu lists this phone and can connect to it. Only Macs whose
    /// key synced here (same Apple Account) get through the TLS handshake.
    private func startWiFiListener() {
        guard wifiListener == nil, let listener = try? NWListener(using: Trust.serverParameters(keys)) else { return }
        listener.service = NWListener.Service(name: deviceName, type: Wire.phoneServiceType)
        listener.newConnectionHandler = { [weak self] connection in
            MainActor.assumeIsolated { self?.accept(connection, transport: .wifi) }
        }
        listener.stateUpdateHandler = { [weak self, weak listener] state in
            guard case .failed = state else { return }
            MainActor.assumeIsolated {
                if let self, listener === self.wifiListener { self.wifiListener = nil }
            }
        }
        listener.start(queue: .main)
        wifiListener = listener
    }

    private func accept(_ connection: NWConnection, transport: ClientSession.Transport) {
        guard transport == .wifi || usbEnabled else {
            connection.cancel()
            return
        }
        let candidate = ClientSession(incoming: connection, transport: transport, screen: currentScreen())
        candidate.onStateChange = { [weak self, weak candidate] state in
            MainActor.assumeIsolated {
                guard let self, let candidate else { return }
                self.incomingStateChanged(state, of: candidate)
            }
        }
        candidate.onDesktops = { [weak self, weak candidate] list in
            MainActor.assumeIsolated {
                // Until it is the session on screen, its list waits in `candidate.desktops`.
                guard let self, let candidate, candidate === self.session else { return }
                self.desktops = list
            }
        }
        followDisplays(of: candidate)
        // Both are called on the session's own queue. The player takes them only from the
        // session it was told is on screen (`follow`).
        let macSound = macSound
        let id = ObjectIdentifier(candidate)
        candidate.onSound = { frame in macSound.sound(frame, from: id) }
        candidate.onPicture = { captureTime in macSound.picture(captureTime: captureTime, from: id) }
        if incoming.count >= Self.maxIncoming { incoming.removeFirst().stop() }
        incoming.append(candidate)
        candidate.start()
    }

    /// A connection from the Mac becomes the session only when its handshake has succeeded; one
    /// that fails first leaves the session on screen alone.
    private func incomingStateChanged(_ newState: ClientSession.State, of candidate: ClientSession) {
        guard let index = incoming.firstIndex(where: { $0 === candidate }) else {
            // Already the session on screen: from here on it reports like any other.
            if candidate === session { stateChanged(newState) }
            return
        }
        switch newState {
        case .connecting:
            break
        case .waitingForVideo, .streaming:
            incoming.remove(at: index)
            // The user may have turned USB off (Disconnect) while this one was in the handshake.
            guard candidate.transport == .wifi || usbEnabled else {
                candidate.stop()
                return
            }
            session?.stop()
            session = candidate
            macSound.follow(ObjectIdentifier(candidate))
            desktops = candidate.desktops
            // The choice its Mac reported during the handshake, if any; pictures come only
            // once the sheet asks this Mac for them.
            displayChoice = candidate.displayChoice
            displayPictures = [:]
            state = newState
            showsControls = false
            trustProblem = nil
            UIApplication.shared.isIdleTimerDisabled = true
        case .authenticationFailed, .refused, .closed:
            incoming.remove(at: index)
            // With no session to protect, show why it failed.
            if session == nil { stateChanged(newState) }
        }
    }

    func enableUSB() {
        usbEnabled = true
        startUSBListener()
    }

    /// Takes effect on the next connection; the Mac's phone list updates right away.
    func setDeviceName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let newName = trimmed.isEmpty ? UIDevice.current.name : trimmed
        guard newName != deviceName else { return }
        deviceName = newName
        UserDefaults.standard.set(trimmed.isEmpty ? nil : newName, forKey: Self.deviceNameKey)
        // Re-advertise under the new name.
        wifiListener?.cancel()
        wifiListener = nil
        startWiFiListener()
    }

    // MARK: - Session

    private func begin(_ newSession: ClientSession) {
        keysLeftToTry = nil
        session?.stop()
        newSession.onStateChange = { [weak self, weak newSession] state in
            MainActor.assumeIsolated {
                guard let self, let newSession, newSession === self.session else { return }
                self.stateChanged(state)
            }
        }
        newSession.onDesktops = { [weak self, weak newSession] list in
            MainActor.assumeIsolated {
                guard let self, let newSession, newSession === self.session else { return }
                self.desktops = list
            }
        }
        followDisplays(of: newSession)
        // Both are called on the session's own queue, as in `accept`.
        let macSound = macSound
        let id = ObjectIdentifier(newSession)
        newSession.onSound = { frame in macSound.sound(frame, from: id) }
        newSession.onPicture = { captureTime in macSound.picture(captureTime: captureTime, from: id) }
        session = newSession
        macSound.follow(id)
        desktops = nil
        displayChoice = nil
        displayPictures = [:]
        state = .connecting
        showsControls = false
        trustProblem = nil
        UIApplication.shared.isIdleTimerDisabled = true
        newSession.start()
    }

    /// Takes the choice and the sheet pictures a session's Mac sends, once that session is the
    /// one on screen. Until then a choice waits in `ClientSession.displayChoice`.
    private func followDisplays(of followed: ClientSession) {
        followed.onDisplayChoice = { [weak self, weak followed] choice in
            MainActor.assumeIsolated {
                guard let self, let followed, followed === self.session else { return }
                self.displayChoice = choice
            }
        }
        followed.onDisplayPicture = { [weak self, weak followed] picture in
            MainActor.assumeIsolated {
                guard let self, let followed, followed === self.session else { return }
                // Bytes that are no picture leave the last picture in place.
                guard let image = UIImage(data: picture.jpeg) else { return }
                self.displayPictures[picture.which] = image
            }
        }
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

    private func stateChanged(_ newState: ClientSession.State) {
        // That key wasn't this Mac's. Its list entry didn't say which is, so try the next one.
        if newState == .authenticationFailed, let (host, rest) = keysLeftToTry, let next = rest.first {
            begin(ClientSession(endpoint: host.endpoint, key: next, screen: currentScreen()))
            keysLeftToTry = rest.count > 1 ? (host, Array(rest.dropFirst())) : nil
            return
        }
        if newState != .connecting { keysLeftToTry = nil }
        state = newState
        switch newState {
        case .authenticationFailed:
            trustProblem = Self.missingKeyMessage("this Mac")
            fallthrough
        case .closed:
            session = nil
            desktops = nil
            displayChoice = nil
            displayPictures = [:]
            macSound.stop()
            backgroundAudio.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        case .refused(let refusal):
            // The Mac said why it ended the session; the alert shows it.
            trustProblem = refusal.message(thisDevice: "this iPhone")
            session = nil
            desktops = nil
            displayChoice = nil
            displayPictures = [:]
            macSound.stop()
            backgroundAudio.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        default:
            break
        }
    }

    /// The area the stream will occupy: the whole window minus the edge margin
    /// (`defaultEdgeMargin` unless the user changed it).
    private func currentScreen() -> ScreenInfo {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = scene?.windows.first { $0.isKeyWindow } ?? scene?.windows.first
        let margin = CGFloat(UserDefaults.standard.object(forKey: Self.edgeMarginKey) as? Double ?? Self.defaultEdgeMargin)
        let bounds = (window?.bounds ?? scene?.screen.bounds ?? CGRect(x: 0, y: 0, width: 466, height: 678))
            .insetBy(dx: margin, dy: margin)
        return screenInfo(points: bounds.size, scale: scene?.screen.scale ?? 3)
    }

    private func screenInfo(points: CGSize, scale: CGFloat) -> ScreenInfo {
        ScreenInfo(deviceName: deviceName,
                   widthPixels: Int((points.width * scale).rounded()),
                   heightPixels: Int((points.height * scale).rounded()),
                   scale: scale,
                   maxRefreshRate: UIScreen.main.maximumFramesPerSecond)
    }
}

struct PhoneRoot: View {
    @StateObject private var model = PhoneModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if let session = model.session {
                StreamScreen(model: model, session: session)
            } else {
                HostPicker(model: model)
            }
        }
        .onAppear { model.browser.start() }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: model.appBecameActive()
            case .background: model.appEnteredBackground()
            default: break
            }
        }
        .alert("Can't connect yet", isPresented: Binding(get: { model.trustProblem != nil },
                                                         set: { if !$0 { model.trustProblem = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.trustProblem ?? "")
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
    /// The deck's More panel (layout picker, "Connection and screen") is open.
    @State private var showsMore = false
    /// The Displays sheet is open: the deck's Displays button opened it.
    @State private var showsDisplays = false
    /// How far the picture is magnified, and which part of it shows. The deck's zoom out and
    /// zoom in step it, each step putting the Mac's pointer in the part that shows, and the
    /// stream view moves that part after the pointer when the pointer leaves it. It goes back
    /// to 1x when the deck goes away, when another session takes this one's place and when the
    /// Mac reports another display choice. A new connection from the list of Macs makes a new
    /// screen, which starts at 1x.
    @State private var zoom = PictureZoom()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The keyboard and trackpad keep clear of the safe area; iOS reports no side insets on some
    /// screens even though the rounded corners still clip there, so every side gets at least `deckMargin`.
    private func deckInsets(_ insets: EdgeInsets) -> EdgeInsets {
        let margin = CGFloat(PhoneModel.deckMargin)
        return EdgeInsets(top: max(insets.top, margin), leading: max(insets.leading, margin),
                          bottom: max(insets.bottom, margin), trailing: max(insets.trailing, margin))
    }

    var body: some View {
        // The outer reader stays inside the safe area, so it can report the insets; the inner one
        // covers the whole screen so the split can sit exactly on the hinge.
        GeometryReader { safeArea in
            fullScreen(deck: deckInsets(safeArea.safeAreaInsets))
        }
        .background(HingeReader(monitor: hinge))
        #if targetEnvironment(simulator)
        // Only when the simulator check asked for it; see `MacSoundPlayer.isMeasured`.
        .background { if MacSoundPlayer.isMeasured { SoundReadingView(player: model.macSound) } }
        #endif
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func fullScreen(deck: EdgeInsets) -> some View {
        GeometryReader { geometry in
            let laptop = isLaptop(geometry.size)
            // The hinge is at the physical middle of the screen, so split there rather than at
            // the middle of the safe area.
            let half = geometry.size.height / 2
            let margin = CGFloat(edgeMargin)
            let rowFits = geometry.size.width - deck.leading - deck.trailing
                >= DeckButton.allCases.reduce(0) { $0 + $1.slotWidth }
            ZStack {
                VStack(spacing: 0) {
                    // The margin keeps the Mac's corners clear of the screen's rounded corners.
                    // The Mac display is sized to exactly this area, at every zoom level: the
                    // picture is magnified inside it. The view writes the zoom too: it moves
                    // the part that shows after the Mac's pointer.
                    StreamView(session: session, zoom: $zoom,
                               onResize: { model.drawableChanged(points: $0, scale: $1) },
                               onThreeFingerTap: { withAnimation { model.showsControls.toggle() } })
                        .padding(.top, margin)
                        .padding(.horizontal, margin)
                        .padding(.bottom, laptop ? 0 : margin)
                        .frame(height: laptop ? half : geometry.size.height)

                    if laptop {
                        InputDeck(session: session, desktops: model.desktops, showsMore: $showsMore,
                                  showsDisplays: $showsDisplays, extraKeysOpen: $model.extraKeysOpen, zoom: $zoom)
                            .overlay {
                                if showsDisplays {
                                    // Over the deck only: the Mac picture above stays live, and
                                    // touches on it go to the Mac as always.
                                    DisplaysSheet(current: model.displayChoice, pictures: model.displayPictures,
                                                  onPick: { session.send(DisplayChoiceRequest(choice: $0)) },
                                                  onClose: { showsDisplays = false })
                                        .transition(slideUp)
                                }
                                if showsMore {
                                    MorePanel(onClose: { showsMore = false },
                                              onConnection: {
                                                  showsMore = false
                                                  withAnimation { model.showsControls = true }
                                              })
                                        .transition(slideUp)
                                }
                            }
                            // The panel slides inside the deck, not over the margin below it.
                            .clipped()
                            .padding(.leading, deck.leading)
                            .padding(.trailing, deck.trailing)
                            .padding(.bottom, deck.bottom)
                            .frame(height: half)
                            .transition(slideUp)
                    }
                }

                if laptop, showsMore {
                    // While the More panel is open, a tap on the Mac picture closes it and goes
                    // no further: the Mac gets no click.
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { showsMore = false }
                        .accessibilityHidden(true)
                        .frame(maxWidth: .infinity, maxHeight: half)
                        .frame(maxHeight: .infinity, alignment: .top)
                }

                // The deck has its own More button, so the floating one shows only without the
                // deck, or on a phone too narrow for the deck's button row, where More is cut off.
                if model.state == .streaming, !model.showsControls, !laptop || !rowFits {
                    // Half-way down the picture's right edge, clear of the Mac's menu bar and Dock.
                    controlsButton
                        .frame(maxWidth: .infinity, maxHeight: laptop ? half : .infinity, alignment: .trailing)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .padding(.trailing, 6)
                }

                if model.state != .streaming || model.showsControls {
                    controls
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(Color.black)
            // With Reduce Motion the deck and the More panel appear without sliding.
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: laptop)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: showsMore)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: showsDisplays)
            // The More panel and the Displays sheet close when the deck goes away, and the
            // picture goes back to 1x: the zoom buttons went with the deck.
            .onChange(of: laptop) { _, shown in
                if !shown {
                    showsMore = false
                    showsDisplays = false
                    zoom.reset()
                }
            }
            // The Displays sheet and the zoom belong to the session they were set in: the
            // sheet closes and the picture is at 1x when another session takes this one's place.
            .onChange(of: ObjectIdentifier(session)) {
                showsDisplays = false
                zoom.reset()
            }
            // Another display choice is another picture: it starts at 1x.
            .onChange(of: model.displayChoice) { zoom.reset() }
            // The Mac sends the sheet's pictures only while the sheet is open: opening asks
            // for them, and closing, whatever closed it, asks it to stop.
            .onChange(of: showsDisplays) { _, open in
                session.send(DisplayPicturesRequest(on: open))
            }
        }
        .ignoresSafeArea()
    }

    private var slideUp: AnyTransition {
        reduceMotion ? .identity : .move(edge: .bottom).combined(with: .opacity)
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

    /// A visible way to the controls. The three-finger tap still works as a shortcut.
    private var controlsButton: some View {
        Button { withAnimation { model.showsControls = true } } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(.black.opacity(0.45), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.35)))
        }
        .accessibilityLabel("Show controls")
        .transition(.opacity)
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
                Button("Hide") { withAnimation { model.showsControls = false } }
                    .buttonStyle(.bordered)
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
        case .authenticationFailed, .refused, .closed: "Disconnected"
        }
    }
}

/// Works on both iPhone Duo screens: the folded 466-pt-wide cover screen and the wider
/// unfolded inner screen. Content sits in one centered column capped at 440 pt.
private struct HostPicker: View {
    @ObservedObject var model: PhoneModel
    @ObservedObject private var browser: HostBrowser
    @State private var address = ""
    @State private var name = ""
    @FocusState private var editingName: Bool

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
                    Text("Ready. On your Mac, choose this iPhone from the Sidecar Mini menu — or pick your Mac below.")
                        .foregroundStyle(.secondary)
                }

                if case .closed(let error?) = model.state {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.callout)
                        .foregroundStyle(.red)
                }

                if model.trustedMacCount == 0 {
                    Label("Waiting for your Mac's key from iCloud Keychain. Both devices need the same Apple Account "
                          + "with iCloud Keychain on, and Sidecar Mini opened once on the Mac.",
                          systemImage: "key.icloud")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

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

                VStack(alignment: .leading, spacing: 8) {
                    Label("USB cable", systemImage: "cable.connector").font(.headline)
                    if model.usbEnabled {
                        Text("Plug into your Mac and it connects automatically, with lower latency than Wi-Fi.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    } else {
                        Button("Connect over USB Again") { model.enableUSB() }
                            .buttonStyle(.bordered)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("This iPhone's name").font(.headline)
                    TextField("iPhone", text: $name)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($editingName)
                        .onSubmit { model.setDeviceName(name) }
                        .onChange(of: editingName) { _, editing in
                            if !editing { model.setDeviceName(name) }
                        }
                    Text("What your Mac calls this phone. iOS doesn't let apps read the name from Settings.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .onAppear { name = model.deviceName }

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
        .refreshable { model.refreshKeys() }
    }
}

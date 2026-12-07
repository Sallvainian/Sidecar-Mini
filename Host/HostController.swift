import AppKit
import Combine
import Network
import OSLog
import ScreenCaptureKit
import SidecarKit

let log = Logger(subsystem: "com.frankcottone.sidecarmini", category: "host")

/// Streams to one phone at a time — over USB (preferred) or encrypted Wi-Fi — and keeps a
/// pipeline sized to that phone's screen. Wi-Fi trust comes from a key shared with the user's
/// devices through iCloud Keychain, so phones on the same Apple Account need no pairing.
@MainActor
final class HostController: ObservableObject {
    typealias Transport = SessionRules.Transport

    @Published private(set) var status = "Starting…"
    @Published private(set) var detail: String?
    @Published private(set) var isStreaming = false
    @Published private(set) var hasScreenRecording = CGPreflightScreenCaptureAccess()
    /// Set when ScreenCaptureKit refuses us. macOS often only applies a new grant after the app
    /// restarts, so stop trying (each attempt can pop up a permission prompt) until then.
    @Published private(set) var captureDenied = false
    @Published private(set) var hasAccessibility = InputInjector.isTrusted(prompt: false)

    /// Name of the phone currently streaming, for the menu.
    @Published private(set) var connectedDeviceName: String?
    /// What the phone's screen shows: a copy of the main display (Built-in Display), an extra
    /// screen (External Display) or every Mac screen at once (All Displays). The one truth for
    /// the Mac menu's "Use As" and the phone's Displays sheet: while the phone has a display it
    /// is what macOS says of that display, together with whether this app is drawing every
    /// screen into the phone's picture, so it also changes when the user picks Mirror or
    /// Extend in System Settings → Displays. With no display it is the saved choice.
    /// `choiceRule` decides it.
    @Published private(set) var displayChoice = DisplayChoiceRule.saved(in: UserDefaults.standard)

    let arranger = DisplayArranger()
    /// Phones with the app open, listed in the menu so the Mac can start the connection.
    let phones = HostBrowser(serviceType: Wire.phoneServiceType)

    private var listener: NWListener?
    private let usb = USBDeviceWatcher()
    private var client: MessageChannel?
    private var clientTransport: Transport?
    /// Connections still in the encrypted handshake, oldest first. Until one finishes it hasn't
    /// shown that it holds this Mac's key, so it must not disturb the session that is streaming.
    private var pending: [(channel: MessageChannel, transport: Transport)] = []
    /// Why the last session was ended from this side. Stays on the status line until the next
    /// connection attempt; without it, the connection closing would put "Waiting for a device" there at once.
    private var failure: String?
    /// Which USB device each open USB channel leads to.
    private var usbDevices: [ObjectIdentifier: Int] = [:]
    /// Channels this Mac is closing because the phone speaks a different format version.
    private var versionRefusals: Set<ObjectIdentifier> = []
    private var pipeline: Pipeline?
    /// Bumped on every reconfigure so a slow, outdated setup can tell it lost the race.
    private var generation = 0
    /// Setups and teardowns run one after another: two virtual displays with the same
    /// serial can't exist at once, so a new one may only be created after the last is gone.
    private var setupTask: Task<Void, Never>?
    private var timers: [Timer] = []
    /// Which desktop list the phone has, and so whether it needs a new one. Each new client
    /// gets a new rule, and with it the list as it stands.
    private var desktopRule = DesktopSendRule()
    /// The Control-arrow presses of the last desktop request that are not due yet, one timer
    /// each. Dropped when another request arrives, when the session ends and when a new client
    /// takes over.
    private var desktopPresses: [Timer] = []
    private var spaceObserver: NSObjectProtocol?
    private let hostID: String
    private var hostKey: HostKey
    /// Names the current choice from what macOS says, and keeps the last choice between
    /// launches; each new display gets the saved one.
    private var choiceRule = DisplayChoiceRule(store: UserDefaults.standard)
    /// Which choice the phone was last told. Each new client gets a new rule, and with it the
    /// choice as it stands.
    private var choiceSendRule = DisplayChoiceSendRule()
    /// Whether the phone's Displays sheet is open and wants pictures, and when the next round
    /// of them is due. Each new client gets a new rule, and with it pictures off.
    private var pictureRule = DisplayPictureRule()
    /// Whether a pick or the saved choice is being applied right now. Half-way through, macOS
    /// and the pipeline describe neither the choice before nor the choice after, so the look
    /// every second waits.
    private var isApplyingChoice = false
    /// All Displays: the screen layout the phone was last sent (code 18); nil when it was sent
    /// none since the Mac last began drawing every screen. Each new client starts with nil.
    private var layoutSent: AllDisplaysLayout?
    /// All Displays: whether a stop, or a new layout, found by the look every second is
    /// waiting its turn among the setups.
    private var isFollowingScreens = false
    /// Which position of the Mac's pointer the phone was last sent (code 19), and so whether it
    /// needs a new one. Each new client gets a new rule, and with it the position as it stands.
    private var pointerRule = PointerPositionSendRule()
    /// Looks where the Mac's pointer is, 60 times a second, while a phone's display is
    /// streaming; nil between sessions.
    private var pointerTimer: Timer?
    /// The launcher: which apps this phone was last sent, and which icons have gone to it this
    /// session and which still wait. Each new client gets a new rule: no list sent, so nothing
    /// may be opened until it asks for one.
    private var appRule = AppListSendRule()
    /// Sends the launcher's waiting icons one at a time; nil while none waits.
    private var iconTask: Task<Void, Never>?
    /// Watches the clipboard after the ⌘C pressed for the phone's Copy; nil while no Copy
    /// waits for its answer.
    private var copyTask: Task<Void, Never>?
    /// The Share sound switch: whether the Mac's sound goes to the phone. On until the user
    /// turns it off, and kept between launches. The Mac's own speakers play either way.
    @Published private(set) var shareSound = ShareSoundSetting(store: UserDefaults.standard).isOn
    /// The status line of the session that is streaming, without sound's part.
    private var streamingStatus = ""

    private var hostName: String { Host.current().localizedName ?? "Mac" }

    init() {
        if let saved = UserDefaults.standard.string(forKey: "hostID") {
            hostID = saved
        } else {
            hostID = UUID().uuidString
            UserDefaults.standard.set(hostID, forKey: "hostID")
        }
        hostKey = Trust.hostKey(hostID: hostID, hostName: Host.current().localizedName ?? "Mac")
        // Left over from the short pairing code, which is no longer used.
        UserDefaults.standard.removeObject(forKey: "pairingCode")

        log.notice("permissions at launch: screen recording \(self.hasScreenRecording), accessibility \(self.hasAccessibility)")
        if !hasScreenRecording { CGRequestScreenCaptureAccess() }
        if !hasAccessibility { _ = InputInjector.isTrusted(prompt: true) }

        timers.append(Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshPermissions() }
        })
        timers.append(Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.logStats() }
        })
        timers.append(Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshMirroring() }
        })
        // The phone's Displays sheet: while it is open, a round of pictures when one is due.
        timers.append(Timer.scheduledTimer(withTimeInterval: DisplayPictureRule.checkEvery, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.takeDisplayPicturesIfDue() }
        })
        // The phone's desktop strip: a look every half second finds a desktop added, moved or
        // removed, and macOS's own notice of a new active desktop is passed on at once.
        timers.append(Timer.scheduledTimer(withTimeInterval: DesktopSendRule.checkEvery, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sendDesktopsIfChanged() }
        })
        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.sendDesktopsIfChanged() }
        }

        startListening()
        phones.start()
        usb.wantsConnection = { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return false }
                return SessionRules.wantsUSBConnection(clientTransport: self.clientTransport,
                                                       hasScreenRecording: self.hasScreenRecording,
                                                       captureDenied: self.captureDenied)
            }
        }
        usb.onSocket = { [weak self] fd, device in
            MainActor.assumeIsolated { self?.connectThroughUSB(fd, device) }
        }
        usb.start()
    }

    func disconnect() {
        // Over the cable the Mac reconnects by itself, which would undo this within a second or
        // two. Remember that the user ended it, so that phone is left alone (see `handle`).
        if let client, clientTransport == .usb { userDisconnects.insert(ObjectIdentifier(client)) }
        client?.cancel()
    }
    /// USB channels the user ended with Disconnect.
    private var userDisconnects: Set<ObjectIdentifier> = []

    /// Starts streaming to a phone from the menu. Its app must be open; it already trusts this
    /// Mac if both are on the same Apple Account (the key arrives through iCloud Keychain).
    func connect(to phone: DiscoveredHost) {
        let channel = FramedConnection(endpoint: phone.endpoint, parameters: Trust.clientParameters(hostKey), queue: .main)
        // Asking to connect ends any "leave it alone" left by Disconnect.
        usb.releaseHolds()
        pendingPhoneName = phone.name
        accept(channel, transport: .wifi, usbDevice: nil)
    }
    private var pendingPhoneName: String?

    /// The same TLS connection as Wi-Fi, carried through the cable: the phone only accepts it
    /// with this Mac's key, so no other app on either device can sit at the other end.
    private func connectThroughUSB(_ fd: Int32, _ device: USBMux.Device) {
        Task { @MainActor in
            do {
                let tunnel = try await USBTunnel.open(fd: fd)
                let endpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: tunnel.port)
                let channel = FramedConnection(endpoint: endpoint, parameters: Trust.clientParameters(hostKey), queue: .main)
                tunnels[ObjectIdentifier(channel)] = tunnel
                accept(channel, transport: .usb, usbDevice: device.id)
            } catch {
                log.error("USB tunnel failed: \(error, privacy: .public)")
                Darwin.close(fd)
                usb.channelClosed(deviceID: device.id, retryAfter: 5)
            }
        }
    }
    private var tunnels: [ObjectIdentifier: USBTunnel] = [:]

    /// Replaces this Mac's Wi-Fi key. Your devices get the new one through iCloud Keychain; a device
    /// that has left your Apple Account keeps only the old, now useless, key.
    func resetSecurityKey() {
        hostKey = Trust.reset(hostID: hostID, hostName: hostName)
        listener?.cancel()
        listener = nil
        startListening()
        if clientTransport == .wifi { client?.cancel() }
        // Anything still in the handshake began it with the old key.
        for candidate in pending where candidate.transport == .wifi { candidate.channel.cancel() }
        pending.removeAll { $0.transport == .wifi }
    }

    /// A pick of what the phone's screen shows, from the Mac menu's "Use As" or, with
    /// `fromPhone`, from the phone's Displays sheet. The pick is applied, then macOS is asked
    /// what the phone's display does and the pipeline whether it draws every screen, and those
    /// answers are the choice from here on: published for the menu, saved for the next display
    /// and launch, and sent to the phone. A pick that was not applied therefore leaves
    /// everything as it was; it is logged and not tried again. The phone is told the choice
    /// after its own pick whatever came of it.
    ///
    /// Built-in Display asks macOS to mirror and External Display to mirror nothing, and each
    /// stops the drawing of every screen. All Displays asks macOS to mirror nothing, so the
    /// phone's display stays an extra screen, and starts drawing every screen; when that does
    /// not start and the choice before was Built-in Display, macOS is asked to mirror again.
    ///
    /// It takes its turn after the setups and picks already waiting, because starting and
    /// stopping the drawing changes the pipeline.
    /// UNVERIFIED on a real Mac: no test changes the Mac's displays.
    func pickDisplayChoice(_ pick: DisplayChoice, fromPhone: Bool = false) {
        // Another phone may have taken this one's place by the time the pick has been applied.
        let asker = fromPhone ? client : nil
        afterSetups { [self] in
            isApplyingChoice = true
            defer { isApplyingChoice = false }
            let previous = choiceRule.current
            switch pick {
            case .all:
                applyMirroring(DisplayChoiceRule.mirroring(for: .all))
                if DisplayChoiceRule.drawsEveryScreen(for: .all, isMirroring: phoneDisplayMirrors) { await startAllDisplays() }
                if pipeline?.showsAllDisplays != true {
                    applyMirroring(DisplayChoiceRule.mirroringAfterAllDisplaysDidNotStart(previous: previous))
                }
            case .builtIn:
                applyMirroring(DisplayChoiceRule.mirroring(for: .builtIn))
                // Only once macOS mirrors: a pick it did not apply leaves All Displays as it was.
                if phoneDisplayMirrors == true { await pipeline?.stopAllDisplays() }
            case .external:
                applyMirroring(DisplayChoiceRule.mirroring(for: .external))
                await pipeline?.stopAllDisplays()
            }
            let now = choiceRule.picked(pick, isMirroring: phoneDisplayMirrors, showsAll: pipeline?.showsAllDisplays ?? false)
            if now != pick {
                log.notice("display choice \(pick.rawValue, privacy: .public) was not applied; it stays \(now.rawValue, privacy: .public)")
            }
            if displayChoice != now { displayChoice = now }
            tellPhoneDisplayChoice(afterPick: fromPhone && asker === client)
            tellPhoneDisplayLayout()
        }
    }

    /// Runs `work` once every display setup, teardown and pick already waiting is done, so
    /// that only one of them changes the pipeline at a time.
    private func afterSetups(_ work: @escaping @MainActor () async -> Void) {
        let previousTask = setupTask
        setupTask = Task { @MainActor in
            await previousTask?.value
            await work()
        }
    }

    /// Starts drawing every Mac screen into the phone's picture. Whether it started is read
    /// from the pipeline afterwards; a failure is logged and not tried again.
    private func startAllDisplays() async {
        guard let pipeline else { return }
        do {
            try await pipeline.startAllDisplays()
        } catch {
            log.error("couldn't draw every screen: \(error, privacy: .public)")
        }
    }

    /// Turns sharing the Mac's sound on or off, for the session that is streaming and every
    /// later one. It takes effect with the next stretch of sound; nothing is restarted.
    func setShareSound(_ on: Bool) {
        shareSound = on
        ShareSoundSetting(store: UserDefaults.standard).isOn = on
        pipeline?.setShareSound(on)
    }

    /// Mirror: the phone's display copies the main display. Extend: it's a separate desktop.
    /// Whether macOS did it is not assumed: the caller asks macOS afterwards.
    private func applyMirroring(_ mirror: Bool) {
        guard let displayID = pipeline?.displayID else { return }
        let wanted = mirror ? CGMainDisplayID() : kCGNullDirectDisplay
        // Already so: macOS is not made to set its displays up again for nothing.
        guard CGDisplayMirrorsDisplay(displayID) != wanted else { return }
        var config: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&config) == .success, let config else { return }
        CGConfigureDisplayMirrorOfDisplay(config, displayID, wanted)
        if CGCompleteDisplayConfiguration(config, .forSession) != .success {
            log.error("couldn't change mirroring")
        }
    }

    /// What macOS says of the phone's display now: whether it mirrors another display. Nil
    /// while the phone has no display.
    private var phoneDisplayMirrors: Bool? {
        pipeline.map { CGDisplayMirrorsDisplay($0.displayID) != kCGNullDirectDisplay }
    }

    /// The look every second that picks up changes made in System Settings → Displays, too. A
    /// change found is the choice from then on, for the menu and for the phone
    /// (`DisplayChoiceRule.found` says when it is also saved). While All Displays is drawn it
    /// also finds a screen added, removed, moved or resized.
    private func refreshMirroring() {
        guard !isApplyingChoice else { return }
        choiceRule.found(isMirroring: phoneDisplayMirrors, showsAll: pipeline?.showsAllDisplays ?? false, isStreaming: isStreaming)
        if displayChoice != choiceRule.current { displayChoice = choiceRule.current }
        tellPhoneDisplayChoice()
        followAllDisplays()
        tellPhoneDisplayLayout()
    }

    /// All Displays, on the look every second. When the choice has moved away from All
    /// Displays, as when mirroring was turned on in System Settings, the Mac stops drawing
    /// every screen. Otherwise, when the screens are no longer as they are drawn, it draws
    /// them anew, and the phone is sent the new layout. Either takes its turn among the setups.
    /// UNVERIFIED on a real Mac.
    private func followAllDisplays() {
        guard !isFollowingScreens, let pipeline, pipeline.showsAllDisplays,
              choiceRule.current != .all || pipeline.screensChanged else { return }
        isFollowingScreens = true
        afterSetups { [self] in
            defer { isFollowingScreens = false }
            guard let pipeline = self.pipeline else { return }
            if choiceRule.current != .all {
                await pipeline.stopAllDisplays()
            } else {
                await pipeline.followScreens()
            }
            tellPhoneDisplayLayout()
        }
    }

    /// A display has just come up for the phone: it gets the saved choice, and what macOS then
    /// says of it, and whether every screen is being drawn, is the current choice. A saved All
    /// Displays starts the drawing of every screen on the new display.
    private func applySavedDisplayChoice() async {
        guard pipeline != nil else { return }
        isApplyingChoice = true
        defer { isApplyingChoice = false }
        let saved = choiceRule.saved
        applyMirroring(DisplayChoiceRule.mirroring(for: saved))
        if DisplayChoiceRule.drawsEveryScreen(for: saved, isMirroring: phoneDisplayMirrors) { await startAllDisplays() }
        guard let pipeline, let mirrors = phoneDisplayMirrors else { return }
        let now = choiceRule.appliedSavedChoice(isMirroring: mirrors, showsAll: pipeline.showsAllDisplays)
        if displayChoice != now { displayChoice = now }
    }

    /// Tells the phone the current choice when it differs from the one it was last told
    /// (`DisplayChoiceSendRule`): once its display is ready, then after each change. After the
    /// phone's own pick it is told at once, changed or not and display or not, so its sheet
    /// marks what the Mac really has.
    private func tellPhoneDisplayChoice(afterPick: Bool = false) {
        guard let client else { return }
        if !afterPick {
            guard isStreaming, let pipeline, pipeline.client === client else { return }
        }
        if let choice = choiceSendRule.check(displayChoice, afterPick: afterPick) {
            client.send(.displayChoice(DisplayChoiceReport(choice: choice)))
        }
    }

    /// All Displays: sends the phone where each screen is in the picture (code 18) after each
    /// layout the Mac starts drawing: when it begins to draw every screen, and when a screen
    /// was added, removed, moved or resized. Nothing is sent when the drawing stops; the
    /// choice then reported (code 14) says so.
    private func tellPhoneDisplayLayout() {
        guard let layout = pipeline?.allDisplaysLayout else {
            layoutSent = nil
            return
        }
        guard isStreaming, let pipeline, let client, pipeline.client === client, layout != layoutSent else { return }
        layoutSent = layout
        client.send(.displayLayout(layout.report))
    }

    /// The phone's Displays sheet opened or closed: pictures on or off. Turned on, the first
    /// round is taken at once.
    private func setDisplayPictures(on: Bool) {
        pictureRule.set(on: on)
        takeDisplayPicturesIfDue()
    }

    /// Takes one round of the Displays sheet's pictures when `DisplayPictureRule` says one is
    /// due, and sends them (`DisplayPictureRule.roundPictures`): the main display under
    /// Built-in Display, the phone's display under External Display, and under All Displays
    /// every screen together, put together from the round's stills by the layout the
    /// every-screen picture is drawn by. A picture that could not be taken is left out, and
    /// the phone keeps the one it has. UNVERIFIED on a real Mac; see `DisplayPictures`.
    private func takeDisplayPicturesIfDue() {
        guard pictureRule.isOn, isStreaming, let pipeline, let client, pipeline.client === client,
              pictureRule.startsRound(at: ProcessInfo.processInfo.systemUptime) else { return }
        let mainDisplay = CGMainDisplayID(), phoneDisplay = pipeline.displayID
        // While the phone's display is a copy of another, its picture is that display's: used
        // when macOS offers no picture of the copy itself.
        let phoneMirrors = CGDisplayMirrorsDisplay(phoneDisplay) != kCGNullDirectDisplay
        // Every screen that copies no other, as macOS arranges them: All Displays' picture.
        let screens = AllDisplaysPicture.screenFrames()
        Task { @MainActor in
            let stills = await DisplayPictures.stills(of: [mainDisplay, phoneDisplay] + screens.map(\.id))
            // Another phone took over, or this one left: the round was the old rule's, and the
            // new rule is left alone.
            guard client === self.client else { return }
            // The sheet closed while the pictures were taken: they are not wanted.
            guard self.pictureRule.roundEnded() else { return }
            for which in DisplayPictureRule.roundPictures {
                let jpeg: Data? = switch which {
                case .builtIn: stills[mainDisplay].flatMap(DisplayPictures.jpeg(of:))
                case .external: (stills[phoneDisplay] ?? (phoneMirrors ? stills[mainDisplay] : nil)).flatMap(DisplayPictures.jpeg(of:))
                case .all: DisplayPictures.jpeg(ofAll: screens, stills: stills)
                }
                if let jpeg { client.send(.displayPicture(DisplayPicture(which: which, jpeg: jpeg))) }
            }
        }
    }

    func openScreenRecordingSettings() {
        openSettings("Privacy_ScreenCapture")
    }

    func openAccessibilitySettings() {
        openSettings("Privacy_Accessibility")
    }

    // MARK: - Connections

    private func startListening() {
        do {
            let listener = try NWListener(using: Trust.serverParameters([hostKey]),
                                          on: NWEndpoint.Port(rawValue: Wire.defaultPort)!)
            // The ID tells phones which of their synced keys belongs to this Mac.
            listener.service = NWListener.Service(name: hostName, type: Wire.serviceType, domain: nil,
                                                  txtRecord: NWTXTRecord(["id": hostID]))
            listener.newConnectionHandler = { [weak self] connection in
                MainActor.assumeIsolated {
                    self?.accept(FramedConnection(connection: connection, queue: .main), transport: .wifi, usbDevice: nil)
                }
            }
            listener.stateUpdateHandler = { [weak self, weak listener] state in
                MainActor.assumeIsolated {
                    guard let self, listener === self.listener else { return }
                    self.listenerChanged(state)
                }
            }
            self.listener = listener
            listener.start(queue: .main)
        } catch {
            status = "Couldn't listen on port \(Wire.defaultPort)"
            log.error("listen failed: \(error, privacy: .public)")
        }
    }

    private func listenerChanged(_ state: NWListener.State) {
        switch state {
        case .ready:
            log.notice("listening on port \(Wire.defaultPort) (ECDHE-PSK, iCloud Keychain key)")
            if client == nil, pending.isEmpty { status = failure ?? "Waiting for a device" }
        case .failed(let error):
            status = "Network error"
            log.error("listener failed: \(error, privacy: .public)")
        default:
            break
        }
    }

    private func accept(_ channel: MessageChannel, transport: Transport, usbDevice: Int?) {
        if SessionRules.refusesConnection(over: transport, clientTransport: clientTransport) {
            log.notice("refusing Wi-Fi connection from \(channel.remoteDescription, privacy: .public): USB session active")
            channel.cancel()
            return
        }
        log.notice("\(transport.rawValue, privacy: .public) connection from \(channel.remoteDescription, privacy: .public)")
        channel.onEvent = { [weak self, weak channel] event in
            MainActor.assumeIsolated {
                guard let self, let channel else { return }
                self.handle(event, from: channel)
            }
        }
        // It waits in `pending` until the handshake succeeds (see `promote`); only Wi-Fi ones
        // are dropped to make room, as a USB one has a cable and a device entry to release.
        if let oldest = SessionRules.pendingToEvict(pending.map { $0.transport }) {
            pending.remove(at: oldest).channel.cancel()
        }
        pending.append((channel, transport))
        if let usbDevice { usbDevices[ObjectIdentifier(channel)] = usbDevice }
        if client == nil, SessionRules.showsConnecting(over: transport, failureShown: failure != nil) {
            failure = nil
            status = "Connecting over \(transport.rawValue)…"
        }
        channel.start()
    }

    /// The handshake succeeded, so the other end holds this Mac's key and may become the client.
    private func promote(_ channel: MessageChannel, transport: Transport) {
        // USB may have connected while this one was still in the handshake.
        if SessionRules.refusesConnection(over: transport, clientTransport: clientTransport) {
            log.notice("refusing Wi-Fi connection from \(channel.remoteDescription, privacy: .public): USB session active")
            channel.cancel()
            return
        }
        // A Wi-Fi connection is the user asking from the phone, which ends any "leave it alone"
        // left by Disconnect.
        if transport == .wifi { usb.releaseHolds() }
        // One client at a time; a new one replaces the old.
        client?.cancel()
        client = channel
        clientTransport = transport
        desktopRule = DesktopSendRule()
        // The new client has been told no choice, and has not asked for sheet pictures.
        choiceSendRule = DisplayChoiceSendRule()
        pictureRule = DisplayPictureRule()
        layoutSent = nil
        // The new client has been sent no pointer position.
        pointerRule = PointerPositionSendRule()
        // Nor any app list or icon.
        resetLauncher()
        // A Copy the old client waited for is not the new one's.
        dropCopy()
        // Presses the old client asked for are not the new one's.
        dropDesktopPresses()
        if SessionRules.showsConnecting(over: transport, failureShown: failure != nil) {
            failure = nil
            status = "Connecting over \(transport.rawValue)…"
        }
    }

    private func handle(_ event: ChannelEvent, from channel: MessageChannel) {
        if case .closed(let error) = event {
            tunnels.removeValue(forKey: ObjectIdentifier(channel))?.close()
            let versionRefused = versionRefusals.remove(ObjectIdentifier(channel)) != nil
            if let id = usbDevices.removeValue(forKey: ObjectIdentifier(channel)) {
                // A refused key won't fix itself in seconds (iCloud Keychain hasn't synced), so wait
                // before trying again; otherwise reconnect as soon as it's wanted. A different
                // format version takes installing an app, so that waits longer still.
                let refused: Bool = { if case .tls? = error as? NWError { return true }; return false }()
                usb.channelClosed(deviceID: id, retryAfter: versionRefused ? SessionRules.versionRetryPause : refused ? 30 : 0)
                if userDisconnects.remove(ObjectIdentifier(channel)) != nil { usb.hold(deviceID: id) }
            }
        }
        if let index = pending.firstIndex(where: { $0.channel === channel }) {
            switch event {
            case .ready:
                promote(channel, transport: pending.remove(at: index).transport)
            case .closed(let error):
                pending.remove(at: index)
                // It never became the client, so a session that is streaming carries on untouched.
                if client == nil { showClosed(error) }
                pendingPhoneName = nil
            case .message:
                break
            }
            return
        }
        guard channel === client else { return }
        switch event {
        case .ready:
            break
        case .message(.hello(let screen)), .message(.screenChanged(let screen)):
            // A phone on another format version can't be streamed to: say which app to update
            // instead of setting up a display for it.
            if let refusal = SessionRules.versionRefusal(phoneVersion: screen.protocolVersion, deviceName: screen.deviceName) {
                log.notice("refusing \(screen.deviceName, privacy: .public): it speaks format version \(screen.protocolVersion), this Mac \(Wire.protocolVersion)")
                versionRefusals.insert(ObjectIdentifier(channel))
                // Tell the phone why before closing, so it can show its own user.
                fail(refusal, telling: .refused(Refusal(hostName: hostName)))
                return
            }
            // The session is going ahead: an earlier failure is no longer the news.
            failure = nil
            connectedDeviceName = screen.deviceName
            pendingPhoneName = nil
            log.notice("client screen \(screen.widthPixels)x\(screen.heightPixels) @\(screen.scale)x \(screen.maxRefreshRate)Hz \(screen.deviceName, privacy: .public)")
            configure(for: screen, client: channel)
        case .message(.pointer(let event)):
            pipeline?.injector.handle(event)
        case .message(.scroll(let event)):
            pipeline?.injector.handle(event)
        case .message(.key(let event)):
            pipeline?.injector.handle(event)
        case .message(.relativePointer(let event)):
            pipeline?.injector.handle(event)
        case .message(.keyframeRequest):
            pipeline?.sendKeyframe()
        case .message(.desktopRequest(let request)):
            switchDesktop(to: request)
        case .message(.displayChoiceRequest(let request)):
            pickDisplayChoice(request.choice, fromPhone: true)
        case .message(.displayPicturesRequest(let request)):
            setDisplayPictures(on: request.on)
        case .message(.appListRequest):
            sendAppList()
        case .message(.appOpenRequest(let request)):
            openApp(request)
        case .message(.dictatedText(let dictated)):
            // What the phone's dictation heard: typed where the text cursor is, as it is written.
            pipeline?.injector.type(dictated.text)
        case .message(.copyRequest):
            copySelectedText()
        case .message:
            break
        case .closed(let error):
            log.notice("client closed: \(String(describing: error), privacy: .public)")
            client = nil
            clientTransport = nil
            connectedDeviceName = nil
            tearDown()
            showClosed(error)
            pendingPhoneName = nil
        }
    }

    /// The status line once a connection has closed and nothing is connected.
    private func showClosed(_ error: Error?) {
        if case .tls? = error as? NWError {
            // The phone refused our key: it hasn't received it through iCloud Keychain.
            status = "\(pendingPhoneName ?? "The iPhone") doesn't trust this Mac yet — check iCloud Keychain is on for both"
        } else if captureDenied {
            status = "Turn on Screen Recording for Sidecar Mini, then quit and reopen it"
        } else {
            status = failure ?? "Waiting for a device"
        }
    }

    // MARK: - Pipeline

    private func configure(for screen: ScreenInfo, client: MessageChannel) {
        generation += 1
        let generation = generation
        let (width, height) = DisplaySizing.pixelSize(for: screen)
        let fps = DisplaySizing.frameRate(for: screen)

        let previousTask = setupTask
        setupTask = Task { @MainActor in
            await previousTask?.value
            guard generation == self.generation, client === self.client else { return }

            // Same client, display can take the new size: switch modes in place (rotation, fold).
            if let pipeline, pipeline.client === client, pipeline.canResize(toWidth: width, height: height) {
                let started = Date()
                if await pipeline.resize(pixelWidth: width, pixelHeight: height, fps: fps) {
                    log.notice("resized in place to \(width)x\(height) @\(fps) in \(Int(Date().timeIntervalSince(started) * 1000))ms")
                    if generation == self.generation { streaming(screen, width, height, fps) }
                    return
                }
                log.notice("in-place resize failed; recreating the display")
            }

            if let previous = pipeline {
                pipeline = nil
                isStreaming = false
                previous.injector.releaseHeldButton()
                await previous.stop()
            }
            guard generation == self.generation, client === self.client else { return }

            status = "Setting up display for \(screen.deviceName)…"
            guard let display = VirtualDisplay(name: "Sidecar Mini – \(screen.deviceName)",
                                               pixelWidth: width, pixelHeight: height,
                                               refreshRate: Double(fps), maxPixelSide: DisplaySizing.maxPixelSide) else {
                log.error("virtual display creation failed for \(width)x\(height)")
                fail("Couldn't create the virtual display")
                return
            }
            let hiDPI = await display.selectHiDPIMode()
            log.notice("virtual display \(display.displayID) \(width)x\(height) px hiDPI=\(hiDPI) refresh=\(display.currentRefreshRate)")

            let pipeline = Pipeline(display: display, client: client, fps: fps, shareSound: shareSound)
            pipeline.onCaptureStopped = { [weak pipeline] error in
                MainActor.assumeIsolated {
                    guard let pipeline else { return }
                    self.captureStopped(error, in: pipeline)
                }
            }
            pipeline.onSoundCaptureFailed = { [weak pipeline] in
                MainActor.assumeIsolated {
                    guard let pipeline else { return }
                    self.soundCaptureFailed(in: pipeline)
                }
            }
            do {
                try await pipeline.start()
            } catch {
                log.error("pipeline start failed: \(error, privacy: .public)")
                if (error as NSError).domain == SCStreamErrorDomain, (error as NSError).code == SCStreamError.userDeclined.rawValue {
                    captureDenied = true
                }
                await pipeline.stop()
                fail("Couldn't start streaming: \(error.localizedDescription)")
                return
            }
            guard client === self.client else {
                await pipeline.stop()
                return
            }
            // Keep it even if a newer size arrived meanwhile: the next setup resizes it in place.
            self.pipeline = pipeline
            // The switch may have been flipped while the display was set up.
            pipeline.setShareSound(shareSound)
            arranger.movableID = display.displayID
            await applySavedDisplayChoice()
            if generation == self.generation { streaming(screen, width, height, fps) }
        }
    }

    private func streaming(_ screen: ScreenInfo, _ width: Int, _ height: Int, _ fps: Int) {
        isStreaming = true
        status = "Streaming to \(screen.deviceName) over \(clientTransport?.rawValue ?? "?")"
        streamingStatus = status
        status = SoundCaptureRule.status(streamingStatus, soundCaptureFailed: pipeline?.soundCaptureFailed ?? false)
        detail = "\(width / 2)×\(height / 2) pt (\(width)×\(height) px) · \(fps) fps"
        sendDesktopsIfChanged()
        tellPhoneDisplayChoice()
        tellPhoneDisplayLayout()
        startSendingPointerPosition()
    }

    /// Starts the look at the Mac's pointer that lasts as long as the session: on the main run
    /// loop, like every timer here. `streaming` runs again after each resize, so a look that
    /// is already going is left alone. Its first tick sends the position as it stands.
    ///
    /// Unlike the slower timers it also runs while this app's own menu is open (the run
    /// loop's `.common` modes): the pointer moves through the menu, and the phone's picture
    /// should go on following it.
    private func startSendingPointerPosition() {
        guard pointerTimer == nil else { return }
        let timer = Timer(timeInterval: PointerPositionSendRule.checkEvery, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sendPointerPositionIfMoved() }
        }
        RunLoop.main.add(timer, forMode: .common)
        pointerTimer = timer
    }

    /// Sends the phone where the Mac's pointer is in the picture it shows, when that differs
    /// from the position it was last sent (`PointerPositionSendRule`). The phone keeps the
    /// pointer in sight by it while its picture is magnified. macOS is asked where the pointer
    /// is, whoever moved it, so the phone's trackpad, a touch on the picture and the Mac's own
    /// mouse are one case. `PointerMath.position` places it in the part of the Mac the picture
    /// stands for (`Pipeline.pictureFrame`); a pointer on another screen gives a number below 0
    /// or above 1, which is sent as it is. Only public calls are made.
    /// UNVERIFIED on a real Mac: the calculation and the rule are tested, reading the pointer
    /// and the frame from macOS and sending the message are not.
    private func sendPointerPositionIfMoved() {
        guard isStreaming, let pipeline, let client, pipeline.client === client,
              let pointer = CGEvent(source: nil)?.location else { return }
        if let position = pointerRule.check(PointerMath.position(of: pointer, in: pipeline.pictureFrame)) {
            client.send(.pointerPosition(position))
        }
    }

    // MARK: - Copy

    /// A new phone, or none, or a newer Copy: the clipboard is no longer watched for the old
    /// one, which gets no answer.
    private func dropCopy() {
        copyTask?.cancel()
        copyTask = nil
    }

    /// The phone's More menu asked for the text selected on this Mac. The Mac presses ⌘C
    /// (`MacCopy.keys`) as the phone's keys are pressed, then looks at its clipboard every
    /// 50 ms on the main thread until `MacCopy` gives the answer: the copied text, or no text
    /// and the reason, which is "nothing selected" once 1.5 s pass with no change. The
    /// clipboard's text is read only when `MacCopy` asks for it, which it never does for text
    /// a password manager marked as a secret. Only the phone that asked is answered, once; a
    /// newer request takes this one's place. With no display for the phone no key is pressed
    /// and the answer is "nothing selected". Without the Accessibility permission the keys do
    /// nothing, so the clipboard does not change and the answer is the same, after 1.5 s.
    /// UNVERIFIED on a real Mac: `MacCopy` is tested on a stand-in clipboard, and nothing has
    /// pressed ⌘C in a real app, read the real clipboard or met a real password manager.
    private func copySelectedText() {
        guard let client else { return }
        dropCopy()
        func answer(_ reply: ClipboardText) {
            // Only the phone that asked is answered.
            guard client === self.client else { return }
            client.send(.clipboardText(reply))
        }
        guard let pipeline, pipeline.client === client else {
            answer(MacCopy.noAnswerPossible)
            return
        }
        let asked = MacCopy(changeCount: NSPasteboard.general.changeCount, at: ProcessInfo.processInfo.systemUptime)
        MacCopy.keys.forEach { pipeline.injector.handle($0) }
        copyTask = Task { @MainActor in
            var copy = asked
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(Int(MacCopy.lookEvery * 1000)))
                guard !Task.isCancelled else { return }
                let board = NSPasteboard.general
                let reply = copy.look(changeCount: board.changeCount,
                                      types: { board.types?.map(\.rawValue) ?? [] },
                                      text: { board.string(forType: .string) },
                                      at: ProcessInfo.processInfo.systemUptime)
                if let reply {
                    // The text itself is never logged.
                    let what = reply.text == nil ? reply.reason ?? "no text" : "text"
                    log.notice("copy: answered with \(what, privacy: .public)")
                    answer(reply)
                    return
                }
            }
        }
    }

    // MARK: - Launcher

    /// A new phone, or none: no app list has been sent, no icon has gone, and none waits.
    private func resetLauncher() {
        appRule = AppListSendRule()
        iconTask?.cancel()
        iconTask = nil
    }

    /// The phone's launcher sheet asked for this Mac's apps. The folders are looked through
    /// off the main thread; `AppLauncherMacRules.listed` says which of the entries found are
    /// listed. Every name goes in one message, with this Mac's name, and then the icons follow
    /// one at a time (`sendAppIcons`). The list needs no display, so it is sent also while the
    /// phone's display is being set up or rebuilt: the phone, which may still show its picture
    /// then, would otherwise wait 5 s and say this Mac sent no apps.
    /// UNVERIFIED on a real Mac; see `MacAppLauncher`.
    private func sendAppList() {
        guard let client else { return }
        let name = hostName
        Task { @MainActor in
            let found = await MacAppLauncher.findApps()
            // Another phone took over, or this one left: the answer was for the old one.
            guard client === self.client else { return }
            let apps = AppLauncherMacRules.listed(found)
            self.appRule.listSent(apps)
            client.send(.appList(AppList(hostName: name, apps: apps)))
            log.notice("launcher: sent \(apps.count) apps, \(self.appRule.waiting.count) icons to follow")
            self.sendAppIcons()
        }
    }

    /// Sends the icons that wait, one at a time, each drawn just before it goes. They are
    /// drawn here on the main thread, where AppKit's drawing belongs, and the task gives way
    /// after each one so touches and everything else on this thread are served between two.
    /// `AppListSendRule` says which is next, and holds them back while too much is waiting to
    /// be sent to the phone already, so the picture keeps moving. An icon that could not be
    /// drawn is left out, and the phone keeps its grey square.
    /// UNVERIFIED on a real Mac; see `MacAppLauncher`.
    private func sendAppIcons() {
        guard iconTask == nil, let client else { return }
        iconTask = Task { @MainActor in
            while !Task.isCancelled, client === self.client {
                switch self.appRule.next(unsentBytes: client.pendingBytes) {
                case .done:
                    self.iconTask = nil
                    return
                case .wait:
                    try? await Task.sleep(for: .milliseconds(50))
                case .send(let id):
                    if let png = MacAppLauncher.iconPNG(forAppAt: id) {
                        client.send(.appIcon(AppIcon(id: id, png: png)))
                    }
                    // Give way before the next one. Cancelled after that means another phone
                    // has this Mac now: the loop's own check ends it, and nothing more goes.
                    await Task.yield()
                }
            }
        }
    }

    /// The phone asked for an app (it was tapped in the launcher sheet). Only an app in the
    /// list this phone was last sent is opened; any other id is answered "could not open" and
    /// nothing is opened. macOS opens the app, or brings it forward when it is open already,
    /// and then its front window is put on the screen the phone shows:
    /// `AppLauncherMacRules.targetScreen` says which screen, `targetArea` which part of it and
    /// `placement` where the window goes. The phone is always answered: "opened" whenever the
    /// app opened, also when its window could not be moved, which needs the Accessibility
    /// permission. Only public calls are made. UNVERIFIED on a real Mac; see `MacAppLauncher`.
    private func openApp(_ request: AppOpenRequest) {
        guard let client else { return }
        let id = request.id
        func answer(_ outcome: AppLauncherMacRules.Outcome) {
            // Only the phone that asked is answered.
            guard client === self.client else { return }
            client.send(.appOpenResult(AppLauncherMacRules.result(for: id, outcome: outcome)))
        }
        guard appRule.mayOpen(id) else {
            log.notice("launcher: \(id, privacy: .public) is not in the list sent to this phone; nothing opened")
            answer(.notInList)
            return
        }
        // Between two displays there is no screen of the phone's to open the app on.
        guard isStreaming, let pipeline, pipeline.client === client else {
            answer(.openFailed)
            return
        }
        // Read now, on the main thread: where the pointer is and which screens there are.
        let phoneDisplay = pipeline.displayID
        let screens = pipeline.allDisplaysLayout?.screens.map { (id: $0.id, frame: $0.frame) }
        let screen = AppLauncherMacRules.targetScreen(phoneDisplay: phoneDisplay, mainDisplay: CGMainDisplayID(),
                                                      isMirror: CGDisplayMirrorsDisplay(phoneDisplay) != kCGNullDirectDisplay,
                                                      allDisplays: screens, pointer: CGEvent(source: nil)?.location)
        let target = launcherTargetArea(of: screen)
        let mayMoveWindows = InputInjector.isTrusted(prompt: false)
        Task { @MainActor in
            guard let pid = await MacAppLauncher.open(appAt: id) else {
                log.notice("launcher: could not open \(id, privacy: .public)")
                answer(.openFailed)
                return
            }
            // Without the Accessibility permission another app's window cannot be moved.
            let moved = mayMoveWindows ? await MacAppLauncher.bringFrontWindow(of: pid, onto: target) : false
            log.notice("launcher: opened \(id, privacy: .public) for display \(screen), window on it: \(moved)")
            answer(.opened(windowMoved: moved))
        }
    }

    /// The part of a display an opened app's window goes to, counted from the main screen's
    /// top-left corner: the area macOS keeps free of the menu bar and the Dock when it gives
    /// one for that display, else the whole display (`AppLauncherMacRules.targetArea`).
    /// UNVERIFIED on a real Mac: the arithmetic is tested, asking macOS for the area is not.
    private func launcherTargetArea(of display: CGDirectDisplayID) -> CGRect {
        let number = NSDeviceDescriptionKey("NSScreenNumber")
        let screen = NSScreen.screens.first { ($0.deviceDescription[number] as? NSNumber)?.uint32Value == display }
        // macOS counts its screens up from the bottom edge of the first one, the one with the menu bar.
        let mainHeight = NSScreen.screens.first?.frame.height ?? CGDisplayBounds(CGMainDisplayID()).height
        return AppLauncherMacRules.targetArea(usable: screen?.visibleFrame, mainScreenHeight: mainHeight,
                                              bounds: CGDisplayBounds(display))
    }

    /// This Mac turned out unable to capture its sound while streaming: the status line says
    /// so, and the picture goes on.
    private func soundCaptureFailed(in pipeline: Pipeline) {
        guard isStreaming, pipeline === self.pipeline else { return }
        status = SoundCaptureRule.status(streamingStatus, soundCaptureFailed: true)
    }

    /// Sends the phone the desktops of its screen when they differ from the list it has
    /// (`DesktopSendRule`): once its display is ready, then after each change. With a private
    /// function missing, or nothing to read, nothing is sent and the session goes on as it is.
    /// UNVERIFIED on a real Mac; see `DesktopReader`.
    private func sendDesktopsIfChanged() {
        guard isStreaming, let pipeline, let client, pipeline.client === client else { return }
        if let list = desktopRule.check(DesktopReader.source(for: pipeline.displayID)) {
            client.send(.desktops(list))
        }
    }

    /// The phone asked for a desktop (a tile of its strip was tapped). `DesktopSwitchRule`
    /// plans the switch afresh from what macOS says now: which way, and how many presses of
    /// Control and an arrow key. Only those presses are sent from here, each key down and then
    /// up, through the same injector as the phone's own keys. The desktop is looked up by its
    /// id in the screen's current list, so a request from an older list sends nothing wrong.
    ///
    /// With nothing to do or no way to do it there is no plan and no key is sent; the session
    /// goes on as it is. The phone is told nothing here: it learns where the Mac is from the
    /// next desktop list, as after any other switch. A request that arrives while presses of an
    /// earlier one still wait replaces them. UNVERIFIED on a real Mac; see `DesktopSwitchPlan`.
    ///
    /// No key is sent either when macOS's keyboard-shortcut settings say the shortcut for that
    /// direction is off or set to other keys (`DesktopShortcutRule`): the presses would go to
    /// the app in front instead. The settings are read afresh for each request.
    private func switchDesktop(to request: DesktopRequest) {
        dropDesktopPresses()
        guard isStreaming, let pipeline, let client, pipeline.client === client else {
            log.notice("desktop request for \(request.id): no display is streaming to this phone, no key sent")
            return
        }
        guard let plan = DesktopSwitchRule.plan(for: request, from: DesktopReader.source(for: pipeline.displayID)) else {
            log.notice("desktop request for \(request.id): nothing to do or not possible, no key sent")
            return
        }
        let hotKeys = UserDefaults(suiteName: DesktopShortcutRule.domain)?.dictionary(forKey: DesktopShortcutRule.key)
        guard DesktopShortcutRule.isOn(plan.direction, in: hotKeys) else {
            log.notice("desktop request for \(request.id): macOS's shortcut for the desktop to the \(plan.direction == .left ? "left" : "right", privacy: .public) is off or set to other keys, no key sent")
            return
        }
        log.notice("desktop request for \(request.id): \(plan.presses) x Control-\(plan.direction == .left ? "Left" : "Right", privacy: .public), pointer brought to the phone's screen first: \(plan.bringsPointerOver)")
        if plan.bringsPointerOver { pipeline.injector.bringPointerToDisplay() }
        for due in plan.dueTimes {
            guard due > 0 else {
                pressDesktopKey(plan)
                continue
            }
            desktopPresses.append(Timer.scheduledTimer(withTimeInterval: due, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?.pressDesktopKey(plan) }
            })
        }
    }

    /// One press of a desktop switch: Control and the arrow key down, then up. A press that
    /// waited is sent only while the session is still live; the waiting ones are dropped when
    /// it ends or another phone takes over (`dropDesktopPresses`), so a press that comes due
    /// belongs to the phone that asked.
    private func pressDesktopKey(_ plan: DesktopSwitchPlan) {
        guard isStreaming, let pipeline, let client, pipeline.client === client else { return }
        pipeline.injector.handle(plan.key(isDown: true))
        pipeline.injector.handle(plan.key(isDown: false))
    }

    private func dropDesktopPresses() {
        desktopPresses.forEach { $0.invalidate() }
        desktopPresses.removeAll()
    }

    private func tearDown() {
        generation += 1
        isStreaming = false
        dropDesktopPresses()
        // The phone that asked for sheet pictures is gone.
        pictureRule = DisplayPictureRule()
        // And so is the phone that was sent the pointer's position.
        pointerTimer?.invalidate()
        pointerTimer = nil
        // And the phone that was sent an app list.
        resetLauncher()
        // And the phone that waited for a Copy.
        dropCopy()
        detail = nil
        arranger.movableID = nil
        // The phone can no longer send a release for a button it was holding.
        pipeline?.injector.releaseHeldButton()
        let previousTask = setupTask
        setupTask = Task { @MainActor in
            await previousTask?.value
            if let previous = pipeline {
                pipeline = nil
                previous.injector.releaseHeldButton()
                await previous.stop()
            }
        }
    }

    /// Ends the session and keeps `message` on the status line. `farewell`, when given, is sent
    /// to the client first so it can show the reason too.
    private func fail(_ message: String, telling farewell: Message? = nil) {
        failure = message
        status = message
        if let farewell {
            client?.finish(with: farewell)
        } else {
            client?.cancel()
        }
    }

    /// Screen capture ended by itself, so the phone's picture has frozen: end the session and say why.
    private func captureStopped(_ error: Error, in pipeline: Pipeline) {
        log.error("capture stopped: \(error, privacy: .public)")
        // Only the live session's capture matters; a replaced client's pipeline is on its way out.
        guard let client, pipeline.client === client else { return }
        fail("Screen capture stopped: \(error.localizedDescription)")
    }

    private func logStats() {
        guard let pipeline else { return }
        let stats = pipeline.takeStats()
        log.notice("stats: \(Double(stats.frames) / 5, format: .fixed(precision: 1)) fps sent, \(Double(stats.bytes) * 8 / 5 / 1_000_000, format: .fixed(precision: 1)) Mbps, \(stats.dropped) dropped, display \(pipeline.refreshRate, format: .fixed(precision: 0)) Hz, \(pipeline.pixelWidth)x\(pipeline.pixelHeight) over \(self.clientTransport?.rawValue ?? "?", privacy: .public)")
    }

    // MARK: - Permissions

    private func refreshPermissions() {
        hasScreenRecording = CGPreflightScreenCaptureAccess()
        hasAccessibility = InputInjector.isTrusted(prompt: false)
    }

    private func openSettings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }
}

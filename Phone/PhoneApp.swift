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
    @Published private(set) var state: ClientSession.State = .closed(nil) {
        // The More menu's tiles and the Type box's Done follow the Mac's picture.
        didSet { more.setConnected(state == .streaming) }
    }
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
    /// The Mac's apps for the launcher sheet that is open now: the list its Mac sent in answer
    /// to this opening's request, or to Try Again. Nil until one arrives, and again when the
    /// sheet closes: each opening starts empty.
    @Published private(set) var launcherApps: [MacApp]?
    /// What the launcher sheet's list area shows now: nothing yet, the spinner, "sent no apps",
    /// the list, or "has no apps" (`AppLauncher.listArea`).
    @Published private(set) var launcherArea = AppLauncher.ListArea.nothing
    /// The app icons the Mac of the session on screen has sent, by the app's id. Kept for the
    /// session, so a second opening of the sheet shows them at once; empty when it ends.
    @Published private(set) var appIcons: [String: UIImage] = [:]
    /// The name of the Mac of the session on screen, for the launcher sheet's title; nil when
    /// the phone knows none (`AppLauncher.macName`).
    @Published private(set) var macName: String?
    /// The name of the app in the "Couldn't open …" note; nil while there is no note.
    @Published private(set) var couldntOpenName: String?
    /// My Apps, the launcher sheet's top section: one list for every Mac, which the sheet's
    /// Edit mode changes. It is no part of a session: it is read from the phone's settings
    /// when the app starts and saved by each edit.
    @Published private(set) var myApps = MyApps.starting
    /// The dictation history, newest first: the whole text of each listening session that
    /// sent the Mac something. It is no part of a session: it is read from the phone's
    /// settings when the app starts and saved by each change.
    @Published private(set) var dictationHistory = DictationHistory()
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
    /// Whether the launcher sheet is open: an app list that arrives while it is closed is not
    /// kept.
    private var launcherIsOpen = false
    /// When the phone last asked the Mac for its apps (the system's uptime), and whether that
    /// was Try Again.
    private var launcherAsked: (at: TimeInterval, again: Bool)?
    /// Looks at the list area again at the moments it changes by itself.
    private var launcherTimer: Task<Void, Never>?
    /// The Mac's name as its newest app list gave it, this session.
    private var listMacName: String?
    /// The name in the key this session was dialled with; nil for a connection the Mac opened.
    private var dialledKeyName: String?
    private var sessionOpenedByMac = false
    /// The names of the apps the phone asked this Mac to open and has no answer for yet, by id,
    /// so a "could not open" answer can name the app after the sheet has closed.
    private var openAsked: [String: String] = [:]
    private var note = AppLauncherNote()
    private var noteTimer: Task<Void, Never>?
    /// My Apps and the settings it is kept in. Read on first use, which `init` makes after
    /// the simulator check's reset.
    private lazy var savedMyApps = MyAppsSetting(store: UserDefaults.standard)
    /// The dictation history and the settings it is kept in. Read on first use, which `init`
    /// makes after the simulator check's reset.
    private lazy var savedHistory = DictationHistorySetting(store: UserDefaults.standard)
    private let backgroundAudio = BackgroundAudio()
    /// Plays the Mac's sound for the session on screen, while the Mac sends any.
    let macSound = MacSoundPlayer()
    /// Dictation: listens when the deck's Microphone button is tapped and sends each phrase to
    /// the Mac of the session on screen. It stops when that session ends or another takes its
    /// place, and when the app stops being the one in front.
    let dictation = DictationModel()
    /// The More menu: its panel, the Type box and the status bubble, and Copy, Paste and Type,
    /// which act on the Mac of the session on screen. Its panel, its Type box and the text in
    /// it stay when that session ends.
    let more = MoreMenuModel()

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
            for key in ["laptopMode", "deckMode", DeckLayoutChoice.storageKey, Self.threeFingerSwipeKey, MyAppsSetting.key,
                        DictationHistorySetting.key] {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
        #endif
        // After the reset, so a test that asked for a fresh install's settings gets the
        // starting apps and an empty dictation history.
        myApps = savedMyApps.list
        dictationHistory = savedHistory.history
        dictation.send = { [weak self] text in self?.session?.send(text) }
        // Each listening session that stops hands over what it sent: the history keeps it.
        dictation.onSessionText = { [weak self] text in self?.addToHistory(sessionText: text) }
        // Ending dictation lets the phone's audio session go only when nothing else plays.
        dictation.audioStaysInUse = { [weak self] in
            guard let self else { return false }
            return self.macSound.isPlaying || self.backgroundAudio.isRunning
        }
        // Paste and Type send their text as dictation does; Copy asks the Mac for its own.
        more.sendText = { [weak self] text in self?.session?.send(text) }
        more.sendCopyRequest = { [weak self] in self?.session?.sendCopyRequest() }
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

    /// The app is no longer the one in front (the app switcher, Control Centre, a call):
    /// dictation stops listening, and what it heard and had not sent goes to the Mac first.
    func appLeftTheFront() {
        dictation.stop()
    }

    /// Keeps a live session connected while the app is out of sight.
    func appEnteredBackground() {
        // Before the silence starts: the microphone is let go, so the background is as it
        // was before dictation.
        dictation.cancel()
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
        refreshMacName()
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
        begin(ClientSession(endpoint: host.endpoint, key: first, screen: currentScreen()), dialledWith: first)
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
        begin(ClientSession(endpoint: endpoint, key: key, screen: currentScreen()), dialledWith: key)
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
        followLauncher(of: candidate)
        followCopy(of: candidate)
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
            // What dictation heard belongs to the Mac it was said to: sent there, then stopped.
            dictation.sessionEnded()
            // A Copy that waited for the old Mac's answer gets none.
            more.connectionEnded()
            session?.stop()
            session = candidate
            macSound.follow(ObjectIdentifier(candidate))
            desktops = candidate.desktops
            // The choice its Mac reported during the handshake, if any; pictures come only
            // once the sheet asks this Mac for them.
            displayChoice = candidate.displayChoice
            displayPictures = [:]
            // The launcher starts over with the new Mac. Nothing was dialled, so its name can
            // only come from its app list or from the one key this phone knows.
            resetLauncher()
            dialledKeyName = nil
            sessionOpenedByMac = true
            refreshMacName()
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

    /// `key` is the key the session was dialled with, whose name is the Mac's until its app
    /// list gives one.
    private func begin(_ newSession: ClientSession, dialledWith key: HostKey) {
        keysLeftToTry = nil
        dictation.sessionEnded()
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
        followLauncher(of: newSession)
        followCopy(of: newSession)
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
        resetLauncher()
        dialledKeyName = key.hostName
        sessionOpenedByMac = false
        refreshMacName()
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

    /// Takes the answer a session's Mac sends to a Copy request, once that session is the
    /// one on screen. The More menu acts on it only while a Copy of its own waits.
    private func followCopy(of followed: ClientSession) {
        followed.onClipboardText = { [weak self, weak followed] reply in
            MainActor.assumeIsolated {
                guard let self, let followed, followed === self.session else { return }
                self.more.clipboardText(reply)
            }
        }
    }

    // MARK: - Launcher

    /// Takes the app list, the icons and the open results a session's Mac sends, once that
    /// session is the one on screen.
    private func followLauncher(of followed: ClientSession) {
        followed.onAppList = { [weak self, weak followed] list in
            MainActor.assumeIsolated {
                guard let self, let followed, followed === self.session else { return }
                self.listMacName = list.hostName
                self.refreshMacName()
                // A list that arrives with the sheet closed is not kept: the next opening asks
                // again and shows the answer to that.
                guard self.launcherIsOpen else { return }
                self.launcherApps = list.apps
                self.refreshLauncherArea()
            }
        }
        followed.onAppIcon = { [weak self, weak followed] icon in
            MainActor.assumeIsolated {
                guard let self, let followed, followed === self.session else { return }
                // Bytes that are no picture leave the grey square in place.
                guard let image = UIImage(data: icon.png) else { return }
                self.appIcons[icon.id] = image
            }
        }
        followed.onAppOpenResult = { [weak self, weak followed] result in
            MainActor.assumeIsolated {
                guard let self, let followed, followed === self.session else { return }
                let name = self.openAsked.removeValue(forKey: result.id) ?? AppLauncher.name(forID: result.id)
                // The phone shows nothing when the app opened: it is there on the Mac's picture.
                if !result.opened { self.showCouldntOpen(name) }
            }
        }
    }

    /// The launcher sheet opened: it starts empty and asks the Mac for its apps.
    func launcherOpened() {
        launcherIsOpen = true
        launcherApps = nil
        askForApps(again: false)
    }

    /// Try Again: asks the Mac once more. The spinner shows at once and a new wait starts.
    func askForAppsAgain() {
        guard launcherIsOpen else { return }
        askForApps(again: true)
    }

    /// The launcher sheet closed, whatever closed it. The icons stay for the session.
    func launcherClosed() {
        launcherIsOpen = false
        launcherApps = nil
        launcherAsked = nil
        launcherTimer?.cancel()
        launcherTimer = nil
        launcherArea = .nothing
    }

    /// An app in the sheet was tapped: asks the Mac to open it, or bring it forward.
    func open(_ app: MacApp) {
        guard let session else { return }
        openAsked[app.id] = app.name
        session.send(AppOpenRequest(id: app.id))
    }

    /// A minus badge in the sheet's Edit mode was tapped: the app leaves My Apps. Saved at once.
    func removeFromMyApps(_ app: MacApp) {
        savedMyApps.remove(app, in: launcherApps ?? [])
        myApps = savedMyApps.list
    }

    /// A plus badge was tapped: the app joins the end of My Apps. Saved at once.
    func addToMyApps(_ app: MacApp) {
        savedMyApps.add(app, in: launcherApps ?? [])
        myApps = savedMyApps.list
    }

    /// An app dragged in My Apps was let go over `place`, counted from 0 among the apps My
    /// Apps shows for this Mac. Saved at once.
    func moveInMyApps(_ app: MacApp, to place: Int) {
        savedMyApps.move(app, to: place, in: launcherApps ?? [])
        myApps = savedMyApps.list
    }

    /// The "Couldn't open" note was tapped: it goes at once.
    func hideCouldntOpen() {
        note.hide()
        noteTimer?.cancel()
        noteTimer = nil
        couldntOpenName = nil
    }

    private func askForApps(again: Bool) {
        guard let session else { return }
        session.sendAppListRequest()
        let asked = ProcessInfo.processInfo.systemUptime
        launcherAsked = (asked, again)
        refreshLauncherArea()
        launcherTimer?.cancel()
        launcherTimer = Task { [weak self] in
            // The list area changes by itself when the spinner is due and when the Mac has
            // taken too long: look again just after each of those moments.
            for time in AppLauncher.changeTimes(askedAgain: again) {
                let left = asked + time - ProcessInfo.processInfo.systemUptime + 0.01
                if left > 0 { try? await Task.sleep(for: .seconds(left)) }
                guard !Task.isCancelled else { return }
                self?.refreshLauncherArea()
            }
        }
    }

    private func refreshLauncherArea() {
        guard launcherIsOpen, let asked = launcherAsked else {
            launcherArea = .nothing
            return
        }
        let area = AppLauncher.listArea(apps: launcherApps, sinceAsking: ProcessInfo.processInfo.systemUptime - asked.at,
                                        askedAgain: asked.again)
        if area != launcherArea { launcherArea = area }
    }

    private func refreshMacName() {
        let name = session == nil ? nil : AppLauncher.macName(listName: listMacName, dialledKeyName: dialledKeyName,
                                                              connectionOpenedByMac: sessionOpenedByMac,
                                                              knownKeyNames: keys.map(\.hostName))
        if name != macName { macName = name }
    }

    /// Shows "Couldn't open <name>" for `AppLauncherNote.duration`; a note already showing is
    /// replaced and its time starts again. VoiceOver reads it out.
    private func showCouldntOpen(_ name: String) {
        let now = ProcessInfo.processInfo.systemUptime
        note.failed(name: name, at: now)
        couldntOpenName = name
        UIAccessibility.post(notification: .announcement, argument: AppLauncher.couldntOpen(name: name))
        noteTimer?.cancel()
        noteTimer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(AppLauncherNote.duration))
            guard !Task.isCancelled, let self else { return }
            if self.note.shown(at: ProcessInfo.processInfo.systemUptime + 0.01) == nil { self.hideCouldntOpen() }
        }
    }

    /// Everything the launcher holds for one session: the list, the icons, the Mac's name from
    /// its list, the requests not yet answered and the note. Called when a session starts and
    /// when it ends.
    private func resetLauncher() {
        launcherClosed()
        appIcons = [:]
        listMacName = nil
        openAsked = [:]
        hideCouldntOpen()
    }

    // MARK: - Dictation history

    /// A listening session stopped, having sent the Mac `text`: it goes to the top of the
    /// history, or nowhere when the session sent nothing. Saved at once.
    private func addToHistory(sessionText text: String) {
        if savedHistory.add(sessionText: text, at: Date()) { dictationHistory = savedHistory.history }
    }

    /// An entry of the history was tapped: its text goes to the Mac of the session on screen
    /// again, as dictated text (message code 25), which the Mac types. The history stays as
    /// it is: no entry moves and no date changes. With no session nothing is sent.
    func resend(_ entry: DictationHistory.Entry) {
        session?.send(entry.resent)
    }

    /// An entry of the history was swiped away. Saved at once.
    func deleteFromHistory(_ entry: DictationHistory.Entry) {
        if savedHistory.delete(entry.text) { dictationHistory = savedHistory.history }
    }

    /// Clear All was confirmed: the history is empty. Saved at once.
    func clearHistory() {
        if savedHistory.clear() { dictationHistory = savedHistory.history }
    }

    func disconnect() {
        // Don't let the cable immediately reconnect what the user just closed.
        usbEnabled = false
        usbListener?.cancel()
        usbListener = nil
        // Before the connection closes: what dictation heard and had not sent goes first.
        dictation.sessionEnded()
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
            begin(ClientSession(endpoint: host.endpoint, key: next, screen: currentScreen()), dialledWith: next)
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
            // Before the Mac's sound and the silence stop, which let the audio session go.
            dictation.sessionEnded()
            session = nil
            desktops = nil
            displayChoice = nil
            displayPictures = [:]
            resetLauncher()
            refreshMacName()
            macSound.stop()
            backgroundAudio.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        case .refused(let refusal):
            // The Mac said why it ended the session; the alert shows it.
            trustProblem = refusal.message(thisDevice: "this iPhone")
            dictation.sessionEnded()
            session = nil
            desktops = nil
            displayChoice = nil
            displayPictures = [:]
            resetLauncher()
            refreshMacName()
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
        ZStack {
            Group {
                if let session = model.session {
                    StreamScreen(model: model, dictation: model.dictation, more: model.more, session: session)
                } else {
                    HostPicker(model: model)
                }
            }
            // Over whichever of the two shows: the Type box and, with no session, the More
            // panel and the status bubble, which stay when a session ends.
            MoreOverlay(more: model.more, hasSession: model.session != nil)
        }
        .onAppear { model.browser.start() }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: model.appBecameActive()
            case .inactive: model.appLeftTheFront()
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
    /// The model's dictation, watched here so the Microphone button, the bubble and the
    /// permission message follow it.
    @ObservedObject var dictation: DictationModel
    /// The model's More menu, watched here so the panel, the status bubble and the cover
    /// under the Type box follow it.
    @ObservedObject var more: MoreMenuModel
    let session: ClientSession
    @StateObject private var hinge = HingeMonitor()
    @AppStorage("laptopMode") private var laptopSetting = LaptopSetting.auto
    @AppStorage(PhoneModel.edgeMarginKey) private var edgeMargin = PhoneModel.defaultEdgeMargin
    /// Follows the slider while dragging; only applied on release, since each change resizes the Mac display.
    @State private var draftMargin: Double?
    /// The Displays sheet is open: the deck's Displays button opened it.
    @State private var showsDisplays = false
    /// The launcher sheet is open: the deck's Apps button opened it.
    @State private var showsLauncher = false
    /// The launcher sheet's search field has the keyboard, which grows the sheet to the top of
    /// the screen.
    @State private var launcherSearching = false
    /// The dictation history is open: a long press on the deck's Microphone button opened it.
    @State private var showsHistory = false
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
        // The iPhone keyboard, which the launcher's search field raises, is no part of those
        // insets: the deck keeps its size and the launcher sheet runs on behind the keyboard.
        .ignoresSafeArea(.keyboard)
        .background(HingeReader(monitor: hinge))
        #if targetEnvironment(simulator)
        // Only when the simulator check asked for it; see `MacSoundPlayer.isMeasured`.
        .background { if MacSoundPlayer.isMeasured { SoundReadingView(player: model.macSound) } }
        // Only when the check launched the app with a dictation script.
        .background { if DictationModel.showsReading { DictationReadingView(reading: dictation.languageReading) } }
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
            // The More panel while the deck does not show: 16 pt from the screen's sides and
            // bottom.
            let floatingWidth = MorePanelLayout.floatingWidth(screenWidth: geometry.size.width)
            let floatingHeight = MorePanelLayout.floatingHeight(panelWidth: floatingWidth)
            // How far down the screen the lowest bubble's bottom is. With the deck: 12 pt
            // above the fold line, or above the "Couldn't open" note while that shows.
            // Without it: 12 pt above the picture's lower edge, or 8 pt above the floating
            // More panel while that is open.
            let bubbleBottom = laptop
                ? half - Dictation.bubbleAboveFold(noteShows: model.couldntOpenName != nil)
                : geometry.size.height - (more.showsPanel
                    ? MorePanelLayout.floatingMargin + floatingHeight + MoreStatusLayout.gapAboveOtherBubble
                    : margin + MoreStatusLayout.abovePictureEdge)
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
                        InputDeck(session: session, desktops: model.desktops, isStreaming: model.state == .streaming,
                                  isListening: dictation.isListening, onMicrophone: { dictation.toggle() },
                                  onMicrophoneHold: {
                                      // Listening stops first: the words not yet sent go to
                                      // the Mac and the session's text joins the history
                                      // that opens. A resend between two phrases of a
                                      // running session would break their joining space.
                                      dictation.cancel()
                                      showsHistory = true
                                  },
                                  showsMore: $more.showsPanel, showsDisplays: $showsDisplays, showsLauncher: $showsLauncher,
                                  extraKeysOpen: $model.extraKeysOpen, zoom: $zoom)
                            .overlay {
                                if showsDisplays {
                                    // Over the deck only: the Mac picture above stays live, and
                                    // touches on it go to the Mac as always.
                                    DisplaysSheet(current: model.displayChoice, pictures: model.displayPictures,
                                                  onPick: { session.send(DisplayChoiceRequest(choice: $0)) },
                                                  onClose: { showsDisplays = false })
                                        .transition(slideUp)
                                }
                                if more.showsPanel {
                                    MorePanel(form: .deck, connected: more.connected,
                                              onItem: { more.tap($0) },
                                              onClose: { more.showsPanel = false },
                                              onConnection: {
                                                  more.showsPanel = false
                                                  withAnimation { model.showsControls = true }
                                              })
                                        .transition(slideUp)
                                }
                                if showsHistory {
                                    // Over the deck only, as the Displays sheet is: the Mac
                                    // picture above stays live, so a text field can be
                                    // clicked there before an entry is sent again.
                                    DictationHistorySheet(history: model.dictationHistory,
                                                          onResend: { entry in
                                                              model.resend(entry)
                                                              showsHistory = false
                                                          },
                                                          onDelete: { model.deleteFromHistory($0) },
                                                          onClear: { model.clearHistory() },
                                                          onClose: { showsHistory = false })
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

                if laptop, more.showsPanel {
                    // While the More panel is open, a tap on the Mac picture closes it and goes
                    // no further: the Mac gets no click.
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { more.showsPanel = false }
                        .accessibilityHidden(true)
                        .frame(maxWidth: .infinity, maxHeight: half)
                        .frame(maxHeight: .infinity, alignment: .top)
                }

                if more.status != nil || dictation.isListening || dictation.message != nil {
                    // Over the Mac picture, in the "Couldn't open" note's place: the bottom
                    // 12 pt above the fold line, or above that note while both show; without
                    // the deck, 12 pt above the picture's lower edge. The More menu's status
                    // bubble sits 8 pt above dictation's while both show. Dictation's bubble
                    // takes no touch; its message and the status bubble take a tap, which
                    // hides them. Every other touch goes to what is under them. Drawn before
                    // the launcher sheet, so the sheet covers them when it grows over the
                    // picture for the search.
                    VStack(spacing: MoreStatusLayout.gapAboveOtherBubble) {
                        if let status = more.status {
                            StatusBubble(status: status, onTap: { more.hideStatus() })
                                .frame(maxWidth: MoreStatusLayout.maxWidth(pictureWidth: geometry.size.width - 2 * margin))
                                .transition(.opacity)
                        }
                        if dictation.isListening || dictation.message != nil {
                            Group {
                                if let message = dictation.message {
                                    DictationMessageView(message: message, onTap: { dictation.hideMessage() })
                                } else {
                                    DictationBubble(words: dictation.words)
                                }
                            }
                            .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, maxHeight: max(0, bubbleBottom), alignment: .bottom)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .transition(.opacity)
                }

                if laptop, showsLauncher {
                    // While the launcher sheet is open, a tap on the Mac picture closes it and
                    // goes no further: the Mac gets no click.
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { showsLauncher = false }
                        .accessibilityHidden(true)
                        .frame(maxWidth: .infinity, maxHeight: half)
                        .frame(maxHeight: .infinity, alignment: .top)

                    // Not in the deck's overlay, as the More panel is, because it grows above
                    // the deck while searching: its sides and bottom are the deck's, and its
                    // top is the fold line, or 60 pt from the screen's top while the search
                    // field has the keyboard.
                    LauncherSheet(macName: model.macName, area: model.launcherArea, apps: model.launcherApps ?? [],
                                  icons: model.appIcons, myApps: model.myApps, isSearching: $launcherSearching,
                                  onOpen: { app in
                                      model.open(app)
                                      showsLauncher = false
                                  },
                                  onTryAgain: { model.askForAppsAgain() },
                                  onClose: { showsLauncher = false },
                                  onRemove: { model.removeFromMyApps($0) },
                                  onAdd: { model.addToMyApps($0) },
                                  onMove: { model.moveInMyApps($0, to: $1) })
                        .padding(.leading, deck.leading)
                        .padding(.trailing, deck.trailing)
                        .padding(.bottom, deck.bottom)
                        .padding(.top, LauncherSheetLayout.sheetTop(foldLine: half, isSearching: launcherSearching))
                        .transition(slideUp)
                }

                if let name = model.couldntOpenName {
                    // Over the Mac picture, its bottom 12 pt above the fold line. Only the
                    // note itself takes a touch; every other touch goes to what is under it.
                    LauncherNoteView(name: name, onTap: { model.hideCouldntOpen() })
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity,
                               maxHeight: max(0, half - LauncherSheetLayout.noteAboveFold + LauncherNoteView.touchMargin),
                               alignment: .bottom)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .transition(.opacity)
                }

                // The deck has its own More button, so the floating one shows only without the
                // deck, or on a phone too narrow for the deck's button row, where More is cut off.
                if model.state == .streaming, !model.showsControls, !laptop || !rowFits {
                    // Half-way down the picture's right edge, clear of the Mac's menu bar and Dock.
                    moreButton
                        .frame(maxWidth: .infinity, maxHeight: laptop ? half : .infinity, alignment: .trailing)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .padding(.trailing, 6)
                }

                if !laptop, more.showsPanel {
                    // Without the deck the More panel floats over the picture. While it is
                    // open, a tap anywhere else closes it and goes no further: the Mac gets
                    // no click.
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { more.showsPanel = false }
                        .accessibilityHidden(true)

                    MorePanel(form: .floating, connected: more.connected,
                              onItem: { more.tap($0) },
                              onClose: { more.showsPanel = false },
                              onConnection: {
                                  more.showsPanel = false
                                  withAnimation { model.showsControls = true }
                              })
                        .frame(width: floatingWidth, height: floatingHeight)
                        .padding(.bottom, MorePanelLayout.floatingMargin)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                        .transition(slideUp)
                }

                if laptop, more.showsTypeBox {
                    // While the Type box is open, a dark cover hides the deck between the
                    // box and the iPhone keyboard, and takes the deck's touches. The box
                    // itself is drawn over this whole screen (`MoreOverlay`).
                    Color(red: 10 / 255, green: 10 / 255, blue: 12 / 255).opacity(0.92)
                        .contentShape(Rectangle())
                        .onTapGesture {}
                        .accessibilityHidden(true)
                        .frame(maxWidth: .infinity, maxHeight: half)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .transition(.opacity)
                }

                if model.state != .streaming || model.showsControls {
                    controls
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(Color.black)
            // With Reduce Motion the deck and the More panel appear without sliding.
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: laptop)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: more.showsPanel)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: more.showsTypeBox)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: more.status)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: showsDisplays)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: showsHistory)
            // The launcher sheet rises, goes, and grows for the search in the same 0.25 s.
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: showsLauncher)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: launcherSearching)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: model.couldntOpenName)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: dictation.isListening)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: dictation.message)
            // The More panel, the Displays sheet, the launcher sheet and the dictation history
            // close when the deck goes away, and the picture goes back to 1x: the zoom buttons
            // went with the deck.
            // Dictation stops too, sending what it had not sent, and its permission message
            // goes: its button went with the deck.
            // The More panel also closes when the deck appears: the panel that floated over
            // the picture is not the deck's. The Type box and the status bubble stay either way.
            .onChange(of: laptop) { _, shown in
                more.showsPanel = false
                if !shown {
                    showsDisplays = false
                    showsLauncher = false
                    showsHistory = false
                    zoom.reset()
                    dictation.cancel()
                    dictation.hideMessage()
                }
            }
            // The Displays sheet, the launcher sheet and the zoom belong to the session they
            // were set in: the sheets close and the picture is at 1x when another session
            // takes this one's place. The dictation history closes with them: a tap on an
            // entry is meant for the Mac it was opened over.
            .onChange(of: ObjectIdentifier(session)) {
                showsDisplays = false
                showsLauncher = false
                showsHistory = false
                zoom.reset()
            }
            // The launcher sheet, dictation and its history need the Mac's picture showing:
            // the sheets close and listening stops when the connection stops streaming. When
            // the connection ends, this whole screen goes.
            .onChange(of: model.state) { _, state in
                if state != .streaming {
                    showsLauncher = false
                    showsHistory = false
                    dictation.cancel()
                }
            }
            // Opening asks the Mac for its apps; closing, whatever closed the sheet, empties
            // the list and the search field for the next opening.
            .onChange(of: showsLauncher) { _, open in
                if open {
                    model.launcherOpened()
                } else {
                    // The search field gives the keyboard up with the sheet.
                    LauncherSheet.endSearch()
                    launcherSearching = false
                    model.launcherClosed()
                }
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

    /// A visible way to the More panel while the deck's own More button does not show. The
    /// panel's last row opens the controls; the three-finger tap still opens them directly.
    private var moreButton: some View {
        Button { more.showsPanel = true } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(.black.opacity(0.45), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.35)))
        }
        .accessibilityLabel(MoreMenu.floatingButtonLabel)
        .accessibilityIdentifier(MoreMenu.Identifier.floatingButton)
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

import Foundation
import Network
import SidecarKit
import UIKit

/// Plays the Mac for the phone app in the simulator. The real Mac app can't take part there:
/// the simulator has no USB and no iCloud Keychain, so it never gets the real Mac's key.
///
/// It makes a key of its own, which the test hands to the phone app when it launches it
/// (`launchEnvironment`), advertises itself on Bonjour like the Mac app, and records every
/// message the phone sends. It shows no picture: it sends one empty video frame,
/// which is enough for the phone app to treat the session as streaming (a test may have it
/// hold that frame back, `holdsFirstPicture`), and after it, when a test set one, what the
/// phone's screen shows (`reportsDisplayChoice`). After that it sends
/// only what a test tells it to (`send`), and sound when a test starts it (`startSound`).
/// A pick from the phone's Displays sheet and its requests for the sheet's pictures are
/// recorded like every other message and answered with nothing. It draws no screens either:
/// a test that has it report All Displays sends the screen layout itself (`screenLayout`).
///
/// The launcher: with nothing set (`launcher` nil) it answers the phone's request for its apps
/// and its requests to open one with nothing, as a Mac from before the launcher does. A test
/// that sets `launcher` gets a list for each request, at once, after a delay, or only when it
/// says (`sendAppList`), icons when it says (`sendIcons`), and "opened" or "could not open"
/// for each open request.
///
/// The More menu's Copy: with nothing set (`copyAnswer` nil) it answers a Copy request with
/// nothing, as a Mac from before Copy does. A test that sets `copyAnswer` gets that answer for
/// each request, text or a reason, at once or after a delay. It presses no key and has no
/// clipboard: the answer is whatever the test wrote. The text Paste and Type send is recorded
/// like every other message and typed nowhere.
final class StandInMac {
    enum Event {
        case message(Message)
        case closed
    }

    /// What the sound it sends holds. The tone is 1 kHz at half of full scale, the one
    /// `ToneProbe` looks for.
    enum SoundPattern {
        /// The tone, without end.
        case tone
        /// A second of the tone, then a second of silence, and so on, starting with the tone.
        case toneOnOff
        /// Silence, with the tone for the first 0.2 s of each second from `from` to `through`
        /// (seconds are counted from 0). With each beep goes an empty picture frame whose
        /// capture time is the beep's first moment, sent at that moment.
        case beeps(from: Int, through: Int)
    }

    /// How the stand-in answers the launcher's messages.
    struct LauncherAnswers {
        /// The apps in its list, in the order it sends them.
        var apps: [MacApp]
        /// Its name in the list; nil for a list that carries none.
        var hostName: String?
        /// How long after each request the list goes. Nil: not until the test calls
        /// `sendAppList`, which until then is the silence of a Mac from before the launcher.
        var delay: TimeInterval? = 0
        /// What each open request is answered with: "opened" (true) or "could not open"
        /// (false). Nil: no answer.
        var opens: Bool? = nil
    }

    /// How the stand-in answers a Copy request.
    struct CopyAnswer {
        /// What goes back: text, or no text and a reason.
        var reply: ClipboardText
        /// How long after the request it goes.
        var delay: TimeInterval = 0

        static func text(_ text: String, after delay: TimeInterval = 0) -> CopyAnswer {
            CopyAnswer(reply: ClipboardText(text: text), delay: delay)
        }

        static func reason(_ reason: ClipboardText.Reason, after delay: TimeInterval = 0) -> CopyAnswer {
            CopyAnswer(reply: ClipboardText(reason: reason), delay: delay)
        }
    }

    let name: String
    let key: HostKey

    private let queue = DispatchQueue(label: "simulator-check.stand-in-mac")
    private let lock = NSLock()
    private var listener: NWListener?
    private var channel: FramedConnection?
    private var recorded: [Event] = []
    /// When set, the phone is turned away after it says hello, the way the Mac app turns away a
    /// phone on another format version.
    var refusesWithVersion: Int?
    /// When set, the phone is told this choice right after its hello, the way the Mac app
    /// reports what the phone's screen shows once that screen is ready.
    var reportsDisplayChoice: DisplayChoice?
    /// When true, the picture frame that answers the phone's hello is held back until
    /// `sendFirstPicture`, so the phone stays at "Waiting for the Mac…". Set before connecting.
    var holdsFirstPicture = false

    private var launcherAnswers: LauncherAnswers?
    private var appListRequestsAt: [Date] = []
    private var openResultsAt: [Date] = []
    private var iconsSentCount = 0
    private var copyAnswerNow: CopyAnswer?
    private var copyRequestsAt: [Date] = []
    private var copyRepliesAt: [Date] = []

    // The sound being sent; touched only on `queue`.
    private var soundTimer: DispatchSourceTimer?
    private var soundPattern = SoundPattern.tone
    /// When the sound began, on the clock the phone app shares (`SoundClock`), and how many
    /// stretches of it have been sent.
    private var soundStart = 0.0
    private var soundSent = 0
    private var beepsSent: [Double] = []
    /// One stretch of sound: 20 ms, as the Mac app sends it.
    private static let stretch = 0.020
    private static let stretchSamples = SoundFrame.sampleRate / 50

    /// `keyHasName` false makes a key that carries an empty name, as a key from before names
    /// were kept current might: the phone then knows no name for this Mac until an app list
    /// brings one. The Mac is listed and found by `name` all the same.
    init(keyHasName: Bool = true) {
        // A fresh name each time: Bonjour renames a service whose old registration still lingers.
        name = "Check Mac \(Int.random(in: 1000...9999))"
        key = HostKey(hostID: "simulator-check", hostName: keyHasName ? name : "", secret: Trust.makeSecret())
    }

    /// How the phone app receives the key; see `PhoneModel.init`.
    var launchEnvironment: [String: String] {
        let json = (try? JSONEncoder().encode(key)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
        return ["SIDECAR_TEST_MAC_KEY": json]
    }

    var events: [Event] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    var messages: [Message] {
        events.compactMap { if case .message(let message) = $0 { return message } else { return nil } }
    }

    var sessionClosed: Bool {
        events.contains { if case .closed = $0 { return true } else { return false } }
    }

    /// The screen sizes the phone reported, oldest first: its hello, then each change.
    var screens: [ScreenInfo] {
        messages.compactMap {
            switch $0 {
            case .hello(let screen), .screenChanged(let screen): return screen
            default: return nil
            }
        }
    }

    func start() throws {
        let listener = try NWListener(using: Trust.serverParameters([key]))
        listener.service = NWListener.Service(name: name, type: Wire.serviceType, domain: nil,
                                              txtRecord: NWTXTRecord(["id": key.hostID]))
        listener.newConnectionHandler = { [weak self] connection in self?.accept(connection) }
        listener.start(queue: queue)
        self.listener = listener
    }

    func stop() {
        queue.sync {
            soundTimer?.cancel()
            soundTimer = nil
            channel?.cancel()
            listener?.cancel()
        }
    }

    func clear() {
        lock.lock()
        recorded.removeAll()
        lock.unlock()
    }

    /// Sends the connected phone a message, as the Mac app would: its desktop list, for one.
    /// With no phone connected nothing is sent.
    func send(_ message: Message) {
        queue.async { self.channel?.send(message) }
    }

    // MARK: - Launcher

    /// How the launcher's messages are answered from now on; nil answers none of them. May be
    /// changed while a phone is connected.
    var launcher: LauncherAnswers? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return launcherAnswers
        }
        set {
            lock.lock()
            launcherAnswers = newValue
            lock.unlock()
        }
    }

    /// Twenty apps as a Mac might send them: out of A-to-Z order, with seven of the eight
    /// starting apps of My Apps (no Google Chrome), one name in lower case, an app that will
    /// not open ("Broken App") and two different apps named "Tool".
    static let twentyApps: [MacApp] = [
        MacApp(id: "/Applications/Utilities/Tool.app", name: "Tool"),
        MacApp(id: "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app", name: "Safari"),
        MacApp(id: "/Applications/Xcode.app", name: "Xcode"),
        MacApp(id: "/System/Applications/Calculator.app", name: "Calculator"),
        MacApp(id: "/System/Applications/Mail.app", name: "Mail"),
        MacApp(id: "/System/Applications/App Store.app", name: "App Store"),
        MacApp(id: "/System/Library/CoreServices/Finder.app", name: "Finder"),
        MacApp(id: "/System/Applications/Photos.app", name: "Photos"),
        MacApp(id: "/Applications/Other/Tool.app", name: "Tool"),
        MacApp(id: "/System/Applications/Notes.app", name: "Notes"),
        MacApp(id: "/Applications/iTerm.app", name: "iTerm"),
        MacApp(id: "/Applications/Broken App.app", name: "Broken App"),
        MacApp(id: "/System/Applications/Messages.app", name: "Messages"),
        MacApp(id: "/System/Applications/Calendar.app", name: "Calendar"),
        MacApp(id: "/System/Applications/Music.app", name: "Music"),
        MacApp(id: "/System/Applications/Maps.app", name: "Maps"),
        MacApp(id: "/System/Applications/Books.app", name: "Books"),
        MacApp(id: "/System/Applications/Preview.app", name: "Preview"),
        MacApp(id: "/System/Applications/TextEdit.app", name: "TextEdit"),
        MacApp(id: "/System/Applications/Weather.app", name: "Weather"),
    ]

    /// When each request for the app list arrived, oldest first. `clear` does not empty it.
    var appListRequestTimes: [Date] {
        lock.lock()
        defer { lock.unlock() }
        return appListRequestsAt
    }

    /// When each answer to an open request was sent, oldest first.
    var openResultTimes: [Date] {
        lock.lock()
        defer { lock.unlock() }
        return openResultsAt
    }

    /// How many icons have been sent.
    var iconsSent: Int {
        lock.lock()
        defer { lock.unlock() }
        return iconsSentCount
    }

    /// Sends the set list now, as the Mac app answers a request. With no `launcher` set, or no
    /// phone connected, nothing is sent.
    func sendAppList() {
        guard let answers = launcher else { return }
        send(.appList(AppList(hostName: answers.hostName, apps: answers.apps)))
    }

    /// Sends one icon for each app of the set list, as the Mac app does after the names: a
    /// PNG of one plain colour, `AppIcon.longestSide` pixels a side.
    func sendIcons() {
        guard let answers = launcher else { return }
        let png = Self.plainIcon(.systemTeal)
        queue.async {
            guard let channel = self.channel else { return }
            for app in answers.apps {
                channel.send(.appIcon(AppIcon(id: app.id, png: png)))
                self.lock.lock()
                self.iconsSentCount += 1
                self.lock.unlock()
            }
        }
    }

    static func plainIcon(_ colour: UIColor) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: AppIcon.longestSide, height: AppIcon.longestSide)
        return UIGraphicsImageRenderer(size: size, format: format).pngData { context in
            colour.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }

    /// Sends the picture frame that `holdsFirstPicture` held back: the phone's session is
    /// streaming from then on.
    func sendFirstPicture() {
        send(.videoFrame(VideoFrame(captureTime: 0, isKeyframe: true, data: Data())))
    }

    /// Ends the connection from the Mac's side, with no word of why, as a Mac that has gone.
    func dropConnection() {
        queue.async { self.channel?.cancel() }
    }

    // MARK: - Copy

    /// How a Copy request is answered from now on; nil answers none, which is the silence of
    /// a Mac from before Copy. May be changed while a phone is connected.
    var copyAnswer: CopyAnswer? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return copyAnswerNow
        }
        set {
            lock.lock()
            copyAnswerNow = newValue
            lock.unlock()
        }
    }

    /// When each Copy request arrived, oldest first. `clear` does not empty it.
    var copyRequestTimes: [Date] {
        lock.lock()
        defer { lock.unlock() }
        return copyRequestsAt
    }

    /// When each answer to a Copy request was sent, oldest first. `clear` does not empty it.
    var copyReplyTimes: [Date] {
        lock.lock()
        defer { lock.unlock() }
        return copyRepliesAt
    }

    /// Answers a Copy request as `copyAnswer` says. Called on `queue`.
    private func answerCopy(_ message: Message, on channel: FramedConnection) {
        guard case .copyRequest = message else { return }
        lock.lock()
        copyRequestsAt.append(Date())
        lock.unlock()
        guard let answer = copyAnswer else { return }
        let send = { [weak self] in
            channel.send(.clipboardText(answer.reply))
            guard let self else { return }
            self.lock.lock()
            self.copyRepliesAt.append(Date())
            self.lock.unlock()
        }
        if answer.delay <= 0 {
            send()
        } else {
            queue.asyncAfter(deadline: .now() + answer.delay, execute: send)
        }
    }

    /// Answers a launcher message as `launcher` says. Called on `queue`.
    private func answerLauncher(_ message: Message, on channel: FramedConnection) {
        switch message {
        case .appListRequest:
            lock.lock()
            appListRequestsAt.append(Date())
            lock.unlock()
            guard let answers = launcher, let delay = answers.delay else { return }
            let list = Message.appList(AppList(hostName: answers.hostName, apps: answers.apps))
            if delay <= 0 {
                channel.send(list)
            } else {
                queue.asyncAfter(deadline: .now() + delay) { channel.send(list) }
            }
        case .appOpenRequest(let request):
            guard let opened = launcher?.opens else { return }
            channel.send(.appOpenResult(AppOpenResult(id: request.id, opened: opened)))
            lock.lock()
            openResultsAt.append(Date())
            lock.unlock()
        default:
            break
        }
    }

    // MARK: - Displays sheet

    /// A picture of one plain colour, as large as the Mac app's pictures for the phone's
    /// Displays sheet: a JPEG 480 × 300 pixels, a Mac display's shape with its longer side at
    /// `DisplayPicture.longestSide`.
    static func plainPicture(_ colour: UIColor) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .standard
        let size = CGSize(width: DisplayPicture.longestSide, height: 300)
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.9) { context in
            colour.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }

    /// Where each Mac screen is in the picture, as the Mac app sends it (code 18) while All
    /// Displays is the choice: a 1512 × 982 main screen with the phone's own 1032 × 774
    /// screen to its right, a little lower, in a picture of 2064 × 1548 pixels, and
    /// `withMonitor` a 1920 × 1080 monitor to the left of the two.
    static func screenLayout(withMonitor: Bool) -> DisplayLayoutReport {
        var frames: [(id: UInt32, frame: CGRect)] = [
            (id: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982)),
            (id: 7, frame: CGRect(x: 1512, y: 100, width: 1032, height: 774)),
        ]
        if withMonitor { frames.append((id: 9, frame: CGRect(x: -1920, y: -200, width: 1920, height: 1080))) }
        return AllDisplaysLayout(frames: frames, pictureArea: CGSize(width: 2064, height: 1548)).report
    }

    // MARK: - Sound

    /// Starts sending sound as the Mac app does: 20 ms of 48 kHz stereo every 20 ms, each
    /// stretch sent when its last moment has been "captured", with its capture time on the
    /// clock the phone app shares in the simulator. Sound already being sent is replaced.
    /// Returns the capture time of the pattern's first moment, in seconds: second `k` of the
    /// pattern begins `k` seconds after it.
    @discardableResult
    func startSound(_ pattern: SoundPattern) -> Double {
        queue.sync {
            soundTimer?.cancel()
            soundPattern = pattern
            soundStart = SoundClock.now
            soundSent = 0
            beepsSent = []
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.schedule(deadline: .now(), repeating: .milliseconds(5), leeway: .milliseconds(1))
            timer.setEventHandler { [weak self] in self?.sendSoundDue() }
            soundTimer = timer
            timer.resume()
            return soundStart
        }
    }

    /// Stops sending sound, as the Mac app does when Share sound is turned off: it says nothing
    /// and sends no more. Returns the moment it stopped.
    @discardableResult
    func stopSound() -> Double {
        queue.sync {
            soundTimer?.cancel()
            soundTimer = nil
            return SoundClock.now
        }
    }

    /// The capture time of each beep sent so far, in seconds, oldest first: the time on the
    /// picture frame that went with it.
    var beepTimes: [Double] {
        queue.sync { beepsSent }
    }

    /// Sends what is due by now: each beep's picture frame at the beep's first moment, each
    /// stretch of sound once its last moment has passed.
    private func sendSoundDue() {
        let now = SoundClock.now
        if case .beeps(let from, let through) = soundPattern {
            while from + beepsSent.count <= through, soundStart + Double(from + beepsSent.count) <= now {
                let time = soundStart + Double(from + beepsSent.count)
                beepsSent.append(time)
                channel?.send(.videoFrame(VideoFrame(captureTime: UInt64(time * 1_000_000_000), isKeyframe: false, data: Data())))
            }
        }
        while soundStart + Double(soundSent + 1) * Self.stretch <= now {
            let first = soundSent * Self.stretchSamples
            var samples = [Float](repeating: 0, count: Self.stretchSamples)
            for index in 0..<Self.stretchSamples where hasTone(atSample: first + index) {
                // 1 kHz at 48 kHz repeats every 48 moments, so the tone never drifts or clicks.
                samples[index] = Float(0.5 * sin(2 * Double.pi * Double((first + index) % 48) / 48))
            }
            let captureTime = soundStart + Double(soundSent) * Self.stretch
            channel?.send(.sound(SoundFrame(captureTime: UInt64(captureTime * 1_000_000_000),
                                            pcm: SoundSamples.pcm(left: samples, right: samples))))
            soundSent += 1
        }
    }

    /// Whether the pattern holds the tone at a moment, counted in moments of sound from its start.
    private func hasTone(atSample sample: Int) -> Bool {
        let second = sample / SoundFrame.sampleRate
        switch soundPattern {
        case .tone:
            return true
        case .toneOnOff:
            return second % 2 == 0
        case .beeps(let from, let through):
            return second >= from && second <= through && sample % SoundFrame.sampleRate < SoundFrame.sampleRate / 5
        }
    }

    private func accept(_ connection: NWConnection) {
        let channel = FramedConnection(connection: connection, queue: queue)
        channel.onEvent = { [weak self, weak channel] event in
            guard let self, let channel else { return }
            switch event {
            case .ready:
                break
            case .message(let message):
                self.record(.message(message))
                if case .hello = message {
                    if let version = self.refusesWithVersion {
                        channel.finish(with: .refused(Refusal(hostName: self.name, protocolVersion: version)))
                    } else {
                        if !self.holdsFirstPicture {
                            channel.send(.videoFrame(VideoFrame(captureTime: 0, isKeyframe: true, data: Data())))
                        }
                        if let choice = self.reportsDisplayChoice {
                            channel.send(.displayChoice(DisplayChoiceReport(choice: choice)))
                        }
                    }
                }
                self.answerLauncher(message, on: channel)
                self.answerCopy(message, on: channel)
            case .closed:
                self.record(.closed)
            }
        }
        self.channel = channel
        channel.start()
    }

    private func record(_ event: Event) {
        lock.lock()
        recorded.append(event)
        lock.unlock()
    }
}

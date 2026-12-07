import AVFoundation
import OSLog
import SidecarKit
import Speech
import SwiftUI

private let log = Logger(subsystem: "com.frankcottone.sidecarmini", category: "dictation")

/// What a recogniser reports while it listens.
enum DictationEvent {
    /// The phrase so far: the whole phrase each time, not what was added.
    case heard(String)
    /// The recogniser ended the phrase, with this as its last word on it.
    case finished(String)
    case failed
}

/// What turns speech into words for dictation. There are two: Apple's (`AppleRecogniser`), and
/// in simulator builds a stand-in that plays a script (`ScriptedRecogniser`), because the
/// simulator check cannot speak. `DictationModel` calls every method on the main queue, and
/// every answer and event comes back on the main queue.
protocol DictationRecogniser: AnyObject {
    /// The languages it knows, as "fr-FR", in an order that does not change.
    var supportedLocales: [String] { get }
    /// Whether it can recognise `locale` on the phone, without Apple's servers.
    func recognisesOnPhone(_ locale: String) -> Bool
    /// Asks for the microphone and for speech recognition, the microphone first, with iOS's
    /// own question the first time, and answers once both are known.
    func askPermission(_ answer: @escaping (DictationPermission) -> Void)
    /// Starts listening in `locale`, on the phone or by Apple's servers. False when it could
    /// not start; `stop` is still called then.
    func start(locale: String, onPhone: Bool, onEvent: @escaping (DictationEvent) -> Void) -> Bool
    /// The phrase is over: the next words start from nothing.
    func beginNewPhrase()
    /// Stops listening. `audioStaysInUse`: the Mac's sound or the background silence is using
    /// the phone's audio session, which must then stay switched on.
    func stop(audioStaysInUse: Bool)
}

/// Dictation on the phone: the deck's Microphone button starts and stops it, the bubble shows
/// its words, and each finished phrase goes to the Mac as text (message code 25), which the
/// Mac types. When a phrase is sent and when listening stops is `DictationSession`'s decision
/// (SidecarKit); this class feeds it what the recogniser reports and the time, ten times a
/// second, and does what it answers.
@MainActor
final class DictationModel: ObservableObject {
    /// Whether the phone is listening: the Microphone button is "on" and the bubble shows.
    @Published private(set) var isListening = false
    /// The words heard in this listening session, for the bubble; empty until some are heard
    /// and again when listening stops.
    @Published private(set) var words = ""
    /// The message that a permission is off, shown in the bubble's place; nil when there is
    /// none. It goes with a tap on it and with the next tap on Microphone.
    @Published private(set) var message: String?
    /// The language of the last listening session and where it was recognised, as the
    /// simulator check reads it ("fr-FR, on phone"); empty before the first.
    @Published private(set) var languageReading = ""

    /// Sends a phrase to the Mac of the session on screen. Set by `PhoneModel`.
    var send: (DictatedText) -> Void = { _ in }
    /// Told once each time a listening session stops, whatever stopped it, with everything
    /// that session sent the Mac (`DictationSession.sentText`); "" when it sent nothing. The
    /// dictation history keeps it. Set by `PhoneModel`.
    var onSessionText: (String) -> Void = { _ in }
    /// Whether the Mac's sound or the background silence is using the phone's audio session
    /// just now. Set by `PhoneModel`.
    var audioStaysInUse: () -> Bool = { false }

    private let recogniser: DictationRecogniser
    private var session: DictationSession?
    /// Looks at the session ten times a second while listening.
    private var timer: DispatchSourceTimer?
    /// iOS is asking the user for a permission: a tap on Microphone meanwhile does nothing.
    private var asking = false
    /// Counts the taps that start listening, so the answer to a question that was dropped
    /// (`cancel`) starts nothing.
    private var attempt = 0

    init() {
        recogniser = Self.makeRecogniser()
    }

    /// The simulator check launches the app with a script for its dictation tests
    /// (`SIDECAR_TEST_DICTATION`), which a stand-in recogniser plays. In every other launch by
    /// a test (`SIDECAR_TEST_MAC_KEY`) the stand-in plays an empty script, so no test ever
    /// raises iOS's permission questions. Real phones always get Apple's recogniser: the
    /// stand-in is never compiled for one.
    private static func makeRecogniser() -> DictationRecogniser {
        #if targetEnvironment(simulator)
        let environment = ProcessInfo.processInfo.environment
        if let value = environment[DictationScript.environmentKey] {
            return ScriptedRecogniser(script: DictationScript(launchValue: value) ?? DictationScript())
        }
        if environment["SIDECAR_TEST_MAC_KEY"] != nil { return ScriptedRecogniser(script: DictationScript()) }
        #endif
        return AppleRecogniser()
    }

    #if targetEnvironment(simulator)
    /// Whether the simulator check asked for the invisible `dictation-reading` view.
    static let showsReading = ProcessInfo.processInfo.environment[DictationScript.environmentKey] != nil
    #endif

    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// A finger lifted from the Microphone button: listening starts, or stops with the words
    /// not yet sent going to the Mac first.
    func toggle() {
        if isListening {
            stop()
        } else {
            start()
        }
    }

    /// Stops listening; what was heard and not yet sent is sent first. Called when the app
    /// stops being the one in front. A permission question iOS is showing stays open: that
    /// question itself takes the front from the app.
    func stop() {
        guard var session else { return }
        let actions = session.stop(at: now)
        self.session = session
        carryOut(actions)
    }

    /// Stops listening as `stop` does, and drops a permission question still open, so its
    /// answer starts nothing. Called when the deck goes away, when the Mac's picture stops and
    /// when the app goes to the background.
    func cancel() {
        attempt += 1
        asking = false
        stop()
    }

    /// The session with the Mac ended or another took its place: listening stops and the
    /// permission message goes.
    func sessionEnded() {
        cancel()
        hideMessage()
    }

    /// The permission message was tapped: it goes at once.
    func hideMessage() {
        if message != nil { message = nil }
    }

    private func start() {
        guard !asking else { return }
        hideMessage()
        asking = true
        attempt += 1
        let attempt = attempt
        recogniser.askPermission { [weak self] permission in
            MainActor.assumeIsolated {
                guard let self, attempt == self.attempt else { return }
                self.asking = false
                if let message = permission.message {
                    // Shown in the bubble's place and read out by VoiceOver. Nothing listens.
                    self.message = message
                    UIAccessibility.post(notification: .announcement, argument: message)
                } else {
                    self.listen()
                }
            }
        }
    }

    /// Both permissions are granted: picks the language and starts the recogniser.
    private func listen() {
        guard !isListening else { return }
        guard let locale = DictationLanguage.choice(preferred: Locale.preferredLanguages,
                                                    supported: recogniser.supportedLocales) else {
            // A language the recogniser does not know: listening does not start.
            log.notice("no speech recogniser for this phone's languages")
            return
        }
        let onPhone = recogniser.recognisesOnPhone(locale)
        let started = recogniser.start(locale: locale, onPhone: onPhone) { [weak self] event in
            MainActor.assumeIsolated { self?.took(event) }
        }
        guard started else {
            log.error("the speech recogniser did not start for \(locale, privacy: .public)")
            recogniser.stop(audioStaysInUse: audioStaysInUse())
            return
        }
        languageReading = DictationLanguage.reading(locale: locale, onPhone: onPhone)
        session = DictationSession(startedAt: now)
        words = ""
        isListening = true
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + 0.1, repeating: 0.1)
        timer.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.tick() }
        }
        self.timer = timer
        timer.resume()
    }

    private func took(_ event: DictationEvent) {
        guard var session else { return }
        let actions: [DictationSession.Action]
        switch event {
        case .heard(let text): actions = session.heard(text, at: now)
        case .finished(let text): actions = session.finished(text, at: now)
        case .failed: actions = session.failed(at: now)
        }
        self.session = session
        carryOut(actions)
    }

    private func tick() {
        guard var session else { return }
        let actions = session.tick(at: now)
        self.session = session
        carryOut(actions)
    }

    private func carryOut(_ actions: [DictationSession.Action]) {
        for action in actions {
            switch action {
            case .send(let text):
                send(DictatedText(text: text))
            case .beginNewPhrase:
                recogniser.beginNewPhrase()
            case .stopListening:
                timer?.cancel()
                timer = nil
                recogniser.stop(audioStaysInUse: audioStaysInUse())
                // The words not yet sent went before this action, so the text is whole.
                let text = session?.sentText ?? ""
                session = nil
                isListening = false
                onSessionText(text)
            }
        }
        let heard = session?.words ?? ""
        if heard != words { words = heard }
    }
}

// MARK: - Apple's recogniser

/// Apple's speech recogniser on the phone's microphone: one audio engine for a listening
/// session and one recognition request for each phrase, so each phrase's words start from
/// nothing. Its methods are called on the main queue; iOS calls back on queues of its own, and
/// each answer is handed back to the main queue.
///
/// UNVERIFIED on a real iPhone, all of it: the simulator check plays a script in its place, so
/// nothing here has run under a test (device-checklist.md lists what to try).
final class AppleRecogniser: DictationRecogniser {
    private var engine: AVAudioEngine?
    private var recogniser: SFSpeechRecognizer?
    private var task: SFSpeechRecognitionTask?
    /// Guards `request`, which the microphone's own thread hands sound to.
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    /// Counts the requests, so what an ended one still reports is dropped.
    private var phrase = 0
    private var onPhone = false
    private var onEvent: ((DictationEvent) -> Void)?
    private var running = false
    /// Whether `PhoneAudio.beginListening` was called and not yet undone.
    private var tookAudio = false

    private struct NoMicrophone: Error {}

    var supportedLocales: [String] {
        // iOS gives them in no order: sorted, so "the first of a language" is always the same.
        SFSpeechRecognizer.supportedLocales().map { $0.identifier.replacingOccurrences(of: "_", with: "-") }.sorted()
    }

    func recognisesOnPhone(_ locale: String) -> Bool {
        SFSpeechRecognizer(locale: Locale(identifier: locale))?.supportsOnDeviceRecognition ?? false
    }

    func askPermission(_ answer: @escaping (DictationPermission) -> Void) {
        askMicrophone { microphone in
            // With the microphone refused the message is the microphone's, and iOS is not
            // made to ask about speech recognition as well.
            guard microphone else { return answer(DictationPermission(microphoneAllowed: false, speechAllowed: true)) }
            self.askSpeech { speech in
                answer(DictationPermission(microphoneAllowed: true, speechAllowed: speech))
            }
        }
    }

    private func askMicrophone(_ answer: @escaping (Bool) -> Void) {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            answer(true)
        case .undetermined:
            AVAudioApplication.requestRecordPermission { granted in
                DispatchQueue.main.async { answer(granted) }
            }
        default:
            answer(false)
        }
    }

    private func askSpeech(_ answer: @escaping (Bool) -> Void) {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized:
            answer(true)
        case .notDetermined:
            SFSpeechRecognizer.requestAuthorization { status in
                DispatchQueue.main.async { answer(status == .authorized) }
            }
        default:
            // Denied, or restricted on this phone, which counts as denied.
            answer(false)
        }
    }

    func start(locale: String, onPhone: Bool, onEvent: @escaping (DictationEvent) -> Void) -> Bool {
        guard !running, let recogniser = SFSpeechRecognizer(locale: Locale(identifier: locale)),
              recogniser.isAvailable else { return false }
        do {
            // Before the engine is made: its microphone format is read from the session.
            try PhoneAudio.beginListening()
            tookAudio = true
            let engine = AVAudioEngine()
            self.engine = engine
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { throw NoMicrophone() }
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                guard let self else { return }
                self.lock.withLock { self.request }?.append(buffer)
            }
            engine.prepare()
            try engine.start()
        } catch {
            log.error("couldn't start listening: \(error, privacy: .public)")
            return false
        }
        self.recogniser = recogniser
        self.onPhone = onPhone
        self.onEvent = onEvent
        running = true
        beginRequest()
        log.notice("listening in \(locale, privacy: .public), \(onPhone ? "on the phone" : "by Apple's servers", privacy: .public)")
        return true
    }

    func beginNewPhrase() {
        guard running else { return }
        endRequest()
        beginRequest()
    }

    func stop(audioStaysInUse: Bool) {
        running = false
        onEvent = nil
        endRequest()
        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        engine = nil
        recogniser = nil
        if tookAudio {
            tookAudio = false
            PhoneAudio.endListening(othersPlay: audioStaysInUse)
        }
    }

    /// One request for each phrase. On-phone recognition is asked for when the language rule
    /// said the phone can (`requiresOnDeviceRecognition`); otherwise Apple's servers are used.
    private func beginRequest() {
        guard let recogniser else { return }
        phrase += 1
        let phrase = phrase
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = onPhone
        request.addsPunctuation = true
        lock.withLock { self.request = request }
        task = recogniser.recognitionTask(with: request) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            // A phrase is over when the result is final, or when it carries the recogniser's
            // notes on the speech: on-phone recognition marks a finished stretch that way and
            // starts its next words from nothing. UNVERIFIED on a real phone.
            let ended = result.map { $0.isFinal || $0.speechRecognitionMetadata != nil } ?? false
            let failed = error != nil
            DispatchQueue.main.async { self?.took(text: text, ended: ended, failed: failed, phrase: phrase) }
        }
    }

    /// Ends the request in progress. What it still reports is dropped (`phrase`).
    private func endRequest() {
        phrase += 1
        let request = lock.withLock {
            let request = self.request
            self.request = nil
            return request
        }
        request?.endAudio()
        task?.cancel()
        task = nil
    }

    private func took(text: String?, ended: Bool, failed: Bool, phrase: Int) {
        guard running, phrase == self.phrase else { return }
        if let text {
            onEvent?(ended ? .finished(text) : .heard(text))
        }
        // The event above may have begun the next phrase or stopped listening.
        guard failed, !(ended && text != nil), running, phrase == self.phrase else { return }
        onEvent?(.failed)
    }
}

// MARK: - The simulator check's stand-in

#if targetEnvironment(simulator)
/// Plays a script in place of the microphone and Apple's recogniser, for the simulator check
/// (PhoneSimTests): the permissions it is asked for, whether the language is recognised on the
/// phone, and the words, each at its time (`DictationScript`). Each tap on Microphone that
/// starts listening plays the script's next session. It touches no audio. Never compiled for a
/// real phone.
final class ScriptedRecogniser: DictationRecogniser {
    private let script: DictationScript
    /// How many taps have asked to listen.
    private var taps = 0
    /// The session the last tap plays.
    private var current = DictationScript.Session()
    /// Counts the starts and stops, so the steps of a session that was stopped do nothing.
    private var playing = 0

    init(script: DictationScript) {
        self.script = script
    }

    var supportedLocales: [String] { DictationScript.supportedLocales }

    func recognisesOnPhone(_ locale: String) -> Bool { current.onPhone }

    func askPermission(_ answer: @escaping (DictationPermission) -> Void) {
        current = script.session(at: taps)
        taps += 1
        answer(current.permission)
    }

    func start(locale: String, onPhone: Bool, onEvent: @escaping (DictationEvent) -> Void) -> Bool {
        playing += 1
        let playing = playing
        var time = 0.0
        for step in current.steps {
            time += step.after
            guard let event = step.event else { continue }
            DispatchQueue.main.asyncAfter(deadline: .now() + time) { [weak self] in
                guard let self, self.playing == playing else { return }
                switch event {
                case .hears(let text): onEvent(.heard(text))
                case .finishes(let text): onEvent(.finished(text))
                case .fails: onEvent(.failed)
                }
            }
        }
        return true
    }

    /// The script's next words are the next phrase's as they are.
    func beginNewPhrase() {}

    func stop(audioStaysInUse: Bool) {
        playing += 1
    }
}
#endif

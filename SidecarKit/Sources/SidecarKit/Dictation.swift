import CoreGraphics
import Foundation

// Dictation: the deck's Microphone button listens on the phone, and each finished phrase is
// sent to the Mac as text (`DictatedText`, message code 25), which the Mac types where its text
// cursor is. Every decision is in this file, so it is tested without a phone: how a phrase is
// joined to what was sent before it (`DictationJoin`), when a phrase is sent and when listening
// stops (`DictationSession`), how the Mac types a text (`DictationTyping`), which language is
// recognised and where (`DictationLanguage`), what is said when a permission is off
// (`DictationPermission`), what the bubble shows and where (`Dictation`), and the script the
// simulator check's stand-in recogniser plays (`DictationScript`).

/// The wording, identifiers and sizes of dictation on the phone's screen.
public enum Dictation {
    /// The identifiers the simulator check finds the parts by.
    public enum Identifier {
        /// The bubble over the picture that shows the words heard, while the phone listens.
        public static let bubble = "dictation-bubble"
        /// The message that a permission is off, in the bubble's place.
        public static let message = "dictation-message"
        /// Simulator builds only, and only when the check launched the app with a script: an
        /// invisible view whose value is the last listening session's language line
        /// (`DictationLanguage.reading`).
        public static let reading = "dictation-reading"
    }

    /// What the bubble shows until words are heard.
    public static let listening = "Listening…"

    /// The most characters of the session's words the bubble shows: about what two lines hold
    /// on the iPhone Duo's open screen when every character is as wide as a Chinese one.
    public static let bubbleMostCharacters = 80

    /// What the bubble shows for the words heard in a listening session
    /// (`DictationSession.words`): "Listening…" until there are any, then the words, with a
    /// line break shown as a space. Words past `bubbleMostCharacters` are cut at the start,
    /// between two words where there is a space to cut at, so the newest words show.
    public static func bubbleText(words: String) -> String {
        let line = String(words.map { $0.isNewline ? " " : $0 }).trimmingCharacters(in: .whitespaces)
        guard !line.isEmpty else { return listening }
        guard line.count > bubbleMostCharacters else { return line }
        var kept = line.suffix(bubbleMostCharacters)
        // The cut fell inside a word: that word goes too, unless it is all there is.
        let before = line[line.index(before: kept.startIndex)]
        if before != " ", kept.first != " ", let space = kept.firstIndex(of: " ") {
            kept = kept[space...]
        }
        return "…" + kept.drop(while: { $0 == " " })
    }

    /// The gap between the bubble and the "Couldn't open" note when both show.
    public static let gapAboveNote: CGFloat = 8

    /// How far above the fold line the bottom of the bubble, or of the permission message in
    /// its place, is: 12 pt, as the "Couldn't open" note's is. While that note shows, the
    /// bubble sits 8 pt above the note instead, so the two never overlap.
    public static func bubbleAboveFold(noteShows: Bool) -> CGFloat {
        let above = LauncherSheetLayout.noteAboveFold
        return noteShows ? above + LauncherSheetLayout.noteHeight + gapAboveNote : above
    }
}

/// Whether the phone may listen and recognise speech, and what it says when it may not.
public enum DictationPermission: String, Codable, Equatable, Sendable {
    case granted
    /// The microphone is not allowed: denied by the user, or restricted on this phone.
    case microphoneDenied
    /// Speech recognition is not allowed: denied by the user, or restricted on this phone.
    case speechDenied

    public static let microphoneOff =
        "Microphone access is off. Turn it on in Settings → Privacy & Security → Microphone → Sidecar Mini."
    public static let speechOff =
        "Speech recognition is off. Turn it on in Settings → Privacy & Security → Speech Recognition → Sidecar Mini."

    /// The microphone is looked at first: with both off, the message is the microphone's.
    public init(microphoneAllowed: Bool, speechAllowed: Bool) {
        self = !microphoneAllowed ? .microphoneDenied : !speechAllowed ? .speechDenied : .granted
    }

    /// What the phone shows in the bubble's place; nil when both are allowed.
    public var message: String? {
        switch self {
        case .granted: nil
        case .microphoneDenied: Self.microphoneOff
        case .speechDenied: Self.speechOff
        }
    }
}

/// How a phrase is joined to what the same listening session already sent. The Mac types each
/// text as it arrives, one after another, so the space between two phrases has to come with
/// the later one.
public enum DictationJoin {
    /// A phrase that starts with one of these gets no space in front of it.
    public static let closing: Set<Character> = [".", ",", "!", "?", ";", ":", ")", "]", "’", "”"]
    /// After text that ends with one of these, a phrase gets no space in front of it.
    public static let opening: Set<Character> = ["(", "[", "{", "“", "‘"]

    /// The text to send for a phrase, or nil when there is nothing to send. `previous` is
    /// everything sent so far in this listening session, nil before the first phrase.
    ///
    /// The first phrase loses the spaces in front of it: the Mac's cursor may be anywhere. A
    /// later phrase gets one space in front, unless it starts with closing punctuation, what
    /// was sent ends with an opening bracket or quotation mark, or a space or line break is
    /// there already on either side. A phrase of nothing, or of nothing but spaces, is not sent.
    public static func phrase(_ text: String, afterSent previous: String?) -> String? {
        guard text.contains(where: { !isSpace($0) }) else { return nil }
        guard let last = previous?.last else {
            return String(text.drop(while: isSpace))
        }
        guard let first = text.first else { return nil }
        if first.isWhitespace || last.isWhitespace { return text }
        if closing.contains(first) || opening.contains(last) { return text }
        return " " + text
    }

    /// A space, a tab or another blank that is no line break. A line break is something to
    /// send: the Mac presses Return for it.
    private static func isSpace(_ character: Character) -> Bool {
        character.isWhitespace && !character.isNewline
    }
}

/// One listening session, from the tap that starts it to whatever stops it: when each phrase
/// is sent and when listening stops. The phone tells it what the recogniser reports and what
/// time it is, and does what it answers. Times are seconds on any clock that only runs forward.
public struct DictationSession: Equatable, Sendable {
    /// A phrase ends when no new words were heard for this long, if the recogniser has not
    /// ended it first.
    public static let phrasePause: TimeInterval = 1
    /// Listening stops when no new words were heard for this long.
    public static let silenceLimit: TimeInterval = 3

    public enum Action: Equatable, Sendable {
        /// Send this text to the Mac. It is joined already (`DictationJoin`).
        case send(String)
        /// The phrase is over: the recogniser starts another, whose words start from nothing.
        case beginNewPhrase
        /// Listening is over: the recogniser stops, the button is no longer "on" and the
        /// bubble goes.
        case stopListening
    }

    /// False once anything stopped the session. Nothing it is told afterwards does anything.
    public private(set) var isListening = true
    /// Everything sent so far; nil before the first phrase.
    private var sent: String?
    /// The phrase being heard, as the recogniser last gave it: not sent yet.
    private var phrase = ""
    /// When the phrase last changed, or when listening began.
    private var lastNewWords: TimeInterval

    /// Listening began at `time`.
    public init(startedAt time: TimeInterval) {
        lastNewWords = time
    }

    /// The words heard in this session, for the bubble: what was sent, and the phrase so far
    /// joined to it as it will be sent.
    public var words: String {
        (sent ?? "") + (DictationJoin.phrase(phrase, afterSent: sent) ?? "")
    }

    /// Everything this session sent the Mac so far, the phrases joined as they were sent; ""
    /// before the first phrase. Once the session has stopped it is the session's whole text,
    /// which is what the dictation history keeps (`DictationHistory.add`).
    public var sentText: String {
        sent ?? ""
    }

    /// The recogniser gave the phrase so far: the whole phrase each time, not what was added.
    /// "New words" means this text changed.
    @discardableResult
    public mutating func heard(_ text: String, at time: TimeInterval) -> [Action] {
        guard isListening else { return [] }
        take(text, at: time)
        return []
    }

    /// The recogniser ended a phrase, with `text` as its last word on it: the phrase is sent
    /// and the next one begins.
    public mutating func finished(_ text: String, at time: TimeInterval) -> [Action] {
        guard isListening else { return [] }
        take(text, at: time)
        return sendPhrase() + [.beginNewPhrase]
    }

    /// The recogniser failed. A failure is a stop: what was heard and not yet sent is sent.
    public mutating func failed(at time: TimeInterval) -> [Action] {
        stop(at: time)
    }

    /// Something stopped listening: a second tap on Microphone, the deck going away, the
    /// session with the Mac ending, the app leaving the front. What was heard and not yet sent
    /// is sent first.
    public mutating func stop(at time: TimeInterval) -> [Action] {
        guard isListening else { return [] }
        isListening = false
        return sendPhrase() + [.stopListening]
    }

    /// Time passed. The phone calls this several times a second while listening.
    public mutating func tick(at time: TimeInterval) -> [Action] {
        guard isListening else { return [] }
        let quiet = time - lastNewWords
        if quiet >= Self.silenceLimit { return stop(at: time) }
        if quiet >= Self.phrasePause, !phrase.isEmpty { return sendPhrase() + [.beginNewPhrase] }
        return []
    }

    private mutating func take(_ text: String, at time: TimeInterval) {
        guard text != phrase else { return }
        phrase = text
        lastNewWords = time
    }

    /// Sends the phrase so far, if it holds anything, and starts from nothing again.
    private mutating func sendPhrase() -> [Action] {
        defer { phrase = "" }
        guard let joined = DictationJoin.phrase(phrase, afterSent: sent) else { return [] }
        sent = (sent ?? "") + joined
        return [.send(joined)]
    }
}

/// How the Mac types a text it received (`DictatedText`): pieces of text typed as they are
/// written, whatever keyboard layout the Mac uses, and a press of Return for each line break.
/// The Mac app only carries the plan out (`InputInjector.type`).
public enum DictationTyping {
    /// The most UTF-16 units one piece holds: what one key event of macOS carries. DuoBook's
    /// figure.
    public static let pieceLimit = 20

    public enum Step: Equatable, Sendable {
        /// Typed as one key press that carries these characters.
        case text(String)
        /// A press of the Return key.
        case returnKey
    }

    /// The steps that type `text`. The pieces between two line breaks join back to exactly the
    /// text between them, and no character is ever split: an emoji, or a letter with its
    /// accents, stays in one piece. A character longer than `pieceLimit` is a piece by itself.
    /// A carriage return followed by a line feed is one line break.
    public static func plan(for text: String) -> [Step] {
        var steps: [Step] = []
        var piece = ""
        var units = 0
        func endPiece() {
            if !piece.isEmpty { steps.append(.text(piece)) }
            piece = ""
            units = 0
        }
        for character in text {
            if character.isNewline {
                endPiece()
                steps.append(.returnKey)
                continue
            }
            let count = character.utf16.count
            if units > 0, units + count > pieceLimit { endPiece() }
            piece.append(character)
            units += count
        }
        endPiece()
        return steps
    }
}

/// Which language the phone recognises speech in, and whether on the phone or by Apple's
/// servers.
public enum DictationLanguage {
    /// The recogniser's language for a phone whose languages are `preferred`, most wanted
    /// first, as iOS lists them ("fr", "en-GB", "zh-Hans-CN"), out of the languages the
    /// recogniser knows, `supported` ("fr-FR", "fr-CA"). Nil when it knows none of them: then
    /// listening does not start.
    ///
    /// For each wanted language in turn: the supported one with the same language and region;
    /// else the one with the region that language is most spoken in, so "fr" is "fr-FR"; else
    /// the first supported one of that language, in the order given.
    public static func choice(preferred: [String], supported: [String]) -> String? {
        let known = supported.map { (identifier: hyphenated($0), parts: Parts($0)) }
        for wanted in preferred {
            let parts = Parts(wanted)
            guard let language = parts.language else { continue }
            let same = known.filter { $0.parts.language == language }
            guard let first = same.first else { continue }
            if let region = parts.region, let exact = same.first(where: { $0.parts.region == region }) {
                return exact.identifier
            }
            if let usual = usualRegion(of: parts), let match = same.first(where: { $0.parts.region == usual }) {
                return match.identifier
            }
            return first.identifier
        }
        return nil
    }

    /// The line the simulator check reads for a listening session: "fr-FR, on phone" when the
    /// phone was asked to recognise by itself, "fr-FR, server" when Apple's servers were.
    public static func reading(locale: String, onPhone: Bool) -> String {
        "\(locale), \(onPhone ? "on phone" : "server")"
    }

    private struct Parts {
        var language: String?
        var script: String?
        var region: String?

        init(_ identifier: String) {
            let read = Locale.Language(identifier: DictationLanguage.hyphenated(identifier))
            language = read.languageCode?.identifier.lowercased()
            script = read.script?.identifier
            region = read.region?.identifier.uppercased()
        }
    }

    private static func hyphenated(_ identifier: String) -> String {
        identifier.replacingOccurrences(of: "_", with: "-")
    }

    /// The region a language is most spoken in, as the system knows it: FR for French, CN for
    /// Chinese in simplified writing, TW in traditional.
    private static func usualRegion(of parts: Parts) -> String? {
        guard let language = parts.language else { return nil }
        let plain = Locale.Language(languageCode: Locale.LanguageCode(language),
                                    script: parts.script.map { Locale.Script($0) }, region: nil)
        return Locale.Language(identifier: plain.maximalIdentifier).region?.identifier.uppercased()
    }
}

/// What the simulator check's stand-in recogniser plays in place of a microphone and Apple's
/// recogniser: the check cannot speak into the simulator, and it is not known that the
/// simulator can refuse a permission. The check hands the script to the phone app when it
/// launches it, as JSON in the environment under `environmentKey`. Simulator builds only.
///
/// Each tap on Microphone that starts listening plays the next session of the script; past
/// the last, one that is allowed everything and hears nothing.
public struct DictationScript: Codable, Equatable, Sendable {
    /// The name of the environment value that carries the script.
    public static let environmentKey = "SIDECAR_TEST_DICTATION"

    /// The languages the stand-in recogniser says it knows, in this order.
    public static let supportedLocales = ["de-DE", "en-GB", "en-US", "es-ES", "fr-CA", "fr-FR", "ja-JP", "zh-CN"]

    /// The steps of the simulator check's first dictation test: "hello world" after half a
    /// second, which the recogniser then goes on revising by a blank at its end, 0.4 s apart
    /// for 8 s, and nothing after. The phrase is not over while it is revised, so the bubble
    /// reads "hello world" for those 8 s, long enough for a slow simulator to be read, and the
    /// Mac is sent "hello world" once, 1 s after the last revision.
    public static var helloWorldRevised: [Step] {
        var steps = [Step.hears("hello world", after: 0.5)]
        for _ in 0..<10 {
            steps.append(.hears("hello world ", after: 0.4))
            steps.append(.hears("hello world", after: 0.4))
        }
        return steps
    }

    public struct Step: Codable, Equatable, Sendable {
        public enum Event: Equatable, Sendable {
            /// The phrase so far reads this.
            case hears(String)
            /// The recogniser ends the phrase, reading this.
            case finishes(String)
            case fails
        }

        /// Seconds after the step before it, or after listening began for the first step.
        public var after: TimeInterval
        public var hears: String?
        public var finishes: String?
        public var fails: Bool?

        public static func hears(_ text: String, after: TimeInterval) -> Step {
            Step(after: after, hears: text, finishes: nil, fails: nil)
        }

        public static func finishes(_ text: String, after: TimeInterval) -> Step {
            Step(after: after, hears: nil, finishes: text, fails: nil)
        }

        public static func fails(after: TimeInterval) -> Step {
            Step(after: after, hears: nil, finishes: nil, fails: true)
        }

        /// What happens at this step; nil for a step that names nothing, which is passed over.
        public var event: Event? {
            if let hears { return .hears(hears) }
            if let finishes { return .finishes(finishes) }
            return fails == true ? .fails : nil
        }
    }

    public struct Session: Codable, Equatable, Sendable {
        /// What the phone is told when it asks for its two permissions.
        public var permission: DictationPermission
        /// Whether the recogniser says it can recognise the language on the phone.
        public var onPhone: Bool
        public var steps: [Step]

        public init(permission: DictationPermission = .granted, onPhone: Bool = true, steps: [Step] = []) {
            self.permission = permission
            self.onPhone = onPhone
            self.steps = steps
        }
    }

    public var sessions: [Session]

    public init(sessions: [Session] = []) {
        self.sessions = sessions
    }

    /// The session the tap numbered `index` plays, counted from 0.
    public func session(at index: Int) -> Session {
        sessions.indices.contains(index) ? sessions[index] : Session()
    }

    /// The script as the environment value carries it.
    public var launchValue: String {
        (try? JSONEncoder().encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? "{\"sessions\":[]}"
    }

    /// Nil for a value that is no script.
    public init?(launchValue: String) {
        guard let script = try? JSONDecoder().decode(DictationScript.self, from: Data(launchValue.utf8)) else { return nil }
        self = script
    }
}

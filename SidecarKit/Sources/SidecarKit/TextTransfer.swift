import CoreGraphics
import Foundation

// The decisions of the More menu's Copy, Paste and Type, written without the clipboards, the
// keys and the screen so they can be tested: how much text may travel (`TextLimit`), what the
// Mac does when the phone asks for its selected text (`MacCopy`), what the phone does with
// the answer (`PhoneCopy`), whether Paste sends the phone's clipboard (`PasteRule`), when the
// Type box's Done is on (`TypeBoxRule`), and the status bubble over the Mac's picture: its
// messages (`MoreStatus`), how long each shows (`MoreStatusBubble`) and its sizes
// (`MoreStatusLayout`).
//
// Paste and Type send their text in the message dictation already uses, `DictatedText`, code
// 25, which the Mac types as it is written (`DictationTyping`). Only Copy has messages of its
// own: the request, code 26, and `ClipboardText`, code 27.

/// The most text Copy, Paste and Type move in one go.
public enum TextLimit {
    /// 1 MB: 1,048,576 bytes of the text as UTF-8. A text of exactly this size passes.
    public static let bytes = 1_048_576

    /// Whether `text` is small enough to send.
    public static func allows(_ text: String) -> Bool {
        text.utf8.count <= bytes
    }
}

/// What the Mac does when the phone's Copy asks for its selected text: press ⌘C, then watch
/// its clipboard for up to 1.5 s and answer once.
///
/// The Mac app makes one of these when the request arrives, handing it the clipboard's change
/// count from before the keys, presses `keys`, and then calls `look` every `lookEvery`
/// seconds until it returns the answer. The clipboard is handed over as closures, so a test
/// can stand in for it, and so the text is read only when it will be sent.
public struct MacCopy: Sendable {
    /// How long the Mac waits for its clipboard to change after ⌘C.
    public static let wait: TimeInterval = 1.5
    /// How often the Mac app looks at its clipboard while it waits.
    public static let lookEvery: TimeInterval = 0.05
    /// The clipboard type password managers add to what they copy (nspasteboard.org). Text
    /// that carries it is a secret and stays on the Mac.
    public static let secretMarker = "org.nspasteboard.ConcealedType"
    /// The keys the Mac presses, in order: C down and C up, each with Command.
    public static let keys: [KeyEvent] = [
        KeyEvent(keyCode: MacKey.c, isDown: true, modifiers: .command),
        KeyEvent(keyCode: MacKey.c, isDown: false, modifiers: .command),
    ]
    /// The answer when the Mac cannot press keys at all, with no display for the phone.
    public static let noAnswerPossible = ClipboardText(reason: .nothingSelected)

    private let changeCount: Int
    private let start: TimeInterval
    /// Whether the answer was given: each request gets one.
    public private(set) var hasAnswered = false

    /// `changeCount`: the clipboard's change count before the keys are pressed. `now`: the
    /// time of the request, in seconds on any clock that only goes forward.
    public init(changeCount: Int, at now: TimeInterval) {
        self.changeCount = changeCount
        start = now
    }

    /// One look at the clipboard. Returns the answer to send, once, or nil while the Mac still
    /// waits and after it has answered.
    ///
    /// - A clipboard that changed and carries `secretMarker`: the reason `secret`. `text` is
    ///   not called, so the secret is never read.
    /// - A clipboard that changed and holds no text, such as a picture or an empty string: the
    ///   reason `nothingSelected`, at once.
    /// - Text over `TextLimit.bytes`: the reason `tooLarge`. Otherwise the text.
    /// - No change by `wait` seconds after the request: the reason `nothingSelected`.
    ///
    /// `types` gives the clipboard's types as it names them, and `text` its plain text, nil
    /// when it holds none. Neither is called while the change count is the one from before.
    public mutating func look(changeCount: Int, types: () -> [String], text: () -> String?,
                              at now: TimeInterval) -> ClipboardText? {
        guard !hasAnswered else { return nil }
        guard changeCount != self.changeCount else {
            guard now - start >= Self.wait else { return nil }
            hasAnswered = true
            return ClipboardText(reason: .nothingSelected)
        }
        hasAnswered = true
        if types().contains(Self.secretMarker) { return ClipboardText(reason: .secret) }
        guard let copied = text(), !copied.isEmpty else { return ClipboardText(reason: .nothingSelected) }
        guard TextLimit.allows(copied) else { return ClipboardText(reason: .tooLarge) }
        return ClipboardText(text: copied)
    }
}

/// What the phone does about a Copy: it waits up to 3 s for the Mac's answer and then says
/// what happened. An answer that arrives while no Copy waits is not acted on.
public struct PhoneCopy: Equatable, Sendable {
    /// How long the phone waits for the Mac's answer after the tap: the Mac's own 1.5 s plus
    /// the trip there and back.
    public static let wait: TimeInterval = 3

    /// What a finished Copy leaves: text to put on the phone's clipboard, when the Mac sent
    /// some, and the bubble's message. With no text the phone's clipboard stays as it was.
    public struct Outcome: Equatable, Sendable {
        public var clipboardText: String?
        public var message: MoreStatus.Message
    }

    /// When the Copy that waits was tapped; nil while none waits.
    public private(set) var waitingSince: TimeInterval?

    public init() {}

    /// Whether a Copy waits for the Mac's answer.
    public var isWaiting: Bool { waitingSince != nil }

    /// Copy was tapped at `now`: the phone sends the request and waits. A Copy that still
    /// waited is forgotten; the Mac drops its wait for the older request too.
    public mutating func begin(at now: TimeInterval) {
        waitingSince = now
    }

    /// The Mac's answer arrived. Nil when no Copy waits: the answer is too late, or nobody
    /// asked, and nothing is done with it.
    public mutating func answered(_ reply: ClipboardText) -> Outcome? {
        guard isWaiting else { return nil }
        waitingSince = nil
        if let text = reply.text, !text.isEmpty {
            return Outcome(clipboardText: text, message: .copied(text))
        }
        // A reason this build does not know, or none at all, reads as nothing selected.
        switch reply.reason.flatMap(ClipboardText.Reason.init(rawValue:)) ?? .nothingSelected {
        case .nothingSelected: return Outcome(clipboardText: nil, message: .nothingSelected)
        case .secret: return Outcome(clipboardText: nil, message: .secret)
        case .tooLarge: return Outcome(clipboardText: nil, message: .copyTooLarge)
        }
    }

    /// The time is `now`. Returns "the Mac didn't answer" once `wait` seconds have passed
    /// since the tap with no answer, and nil before that and while no Copy waits.
    public mutating func tick(at now: TimeInterval) -> Outcome? {
        guard let waitingSince, now - waitingSince >= Self.wait else { return nil }
        self.waitingSince = nil
        return Outcome(clipboardText: nil, message: .noAnswer)
    }

    /// The connection ended, or the Mac's picture stopped. A Copy that waited gets "the Mac
    /// didn't answer" at once.
    public mutating func connectionEnded() -> Outcome? {
        guard isWaiting else { return nil }
        waitingSince = nil
        return Outcome(clipboardText: nil, message: .noAnswer)
    }
}

/// What a tap on Paste does with the phone's clipboard.
public enum PasteRule {
    /// The text to send to the Mac, when there is some, and the bubble's message.
    public struct Outcome: Equatable, Sendable {
        public var text: String?
        public var message: MoreStatus.Message
    }

    /// `hasText`: whether the clipboard says it holds text, which iOS answers without asking
    /// the user. `read` reads the text, which can make iOS ask "Allow Paste"; it gives nil
    /// when the user refuses.
    ///
    /// With no text `read` is never called, so an empty clipboard never raises iOS's question.
    /// A read that gives an empty text counts as no text too. Text over `TextLimit.bytes` is
    /// not sent.
    public static func decide(hasText: Bool, read: () -> String?) -> Outcome {
        guard hasText else { return Outcome(text: nil, message: .nothingToPaste) }
        guard let text = read() else { return Outcome(text: nil, message: .pasteRefused) }
        guard !text.isEmpty else { return Outcome(text: nil, message: .nothingToPaste) }
        guard TextLimit.allows(text) else { return Outcome(text: nil, message: .pasteTooLarge) }
        return Outcome(text: text, message: .pasted)
    }
}

/// The Type box: whether its Done is on, and the line under the field that says why not.
public enum TypeBoxRule {
    /// The line under the field while the phone is not connected and the field holds text.
    public static let offlineReason = "Not connected to the Mac. Your text stays here until it reconnects."
    /// The line under the field while its text is over `TextLimit.bytes`.
    public static let tooLargeReason = "More than 1 MB of text."

    public struct State: Equatable, Sendable {
        /// Whether a tap on Done sends the text.
        public var doneIsOn: Bool
        /// The line under the field; nil when there is none.
        public var reason: String?
    }

    /// `text`: what the field holds. `connected`: whether the Mac's picture is showing.
    /// Done is off while the field is empty, with no line; while the phone is not connected;
    /// and while the text is over the limit.
    public static func state(text: String, connected: Bool) -> State {
        if text.isEmpty { return State(doneIsOn: false, reason: nil) }
        if !connected { return State(doneIsOn: false, reason: offlineReason) }
        if !TextLimit.allows(text) { return State(doneIsOn: false, reason: tooLargeReason) }
        return State(doneIsOn: true, reason: nil)
    }
}

/// One message of the status bubble: the line over the Mac's picture that says what a Copy or
/// a Paste did.
public struct MoreStatus: Equatable, Sendable {
    /// What the bubble shows left of its text: a spinner, a green tick or a red cross.
    public enum Kind: Equatable, Sendable {
        case working, done, failed
    }

    /// Every message the bubble can show, with its wording.
    public enum Message: Equatable, Sendable {
        /// Copy was tapped and the Mac has not answered yet.
        case copying
        /// The Mac's text is on the phone's clipboard.
        case copied(String)
        /// The Mac's clipboard did not change: nothing was selected there.
        case nothingSelected
        /// The Mac's text is a password manager's secret.
        case secret
        /// The Mac's text is over 1 MB.
        case copyTooLarge
        /// No answer in 3 s, or the connection ended first.
        case noAnswer
        /// The phone's clipboard text was sent to the Mac.
        case pasted
        /// The phone's clipboard holds no text.
        case nothingToPaste
        /// The user answered "Don't Allow" to iOS's paste question.
        case pasteRefused
        /// The phone's clipboard text is over 1 MB.
        case pasteTooLarge

        /// The bubble's text, which is also what VoiceOver reads.
        public var text: String {
            switch self {
            case .copying: "Copying…"
            case .copied(let text): "Copied “\(MoreStatus.firstLine(of: text))”"
            case .nothingSelected: "Nothing copied: select text on the Mac first"
            case .secret: "Nothing copied: passwords stay on the Mac"
            case .copyTooLarge: "Nothing copied: more than 1 MB of text"
            case .noAnswer: "Nothing copied: the Mac didn't answer"
            case .pasted: "Pasted on the Mac"
            case .nothingToPaste: "Nothing to paste: the iPhone's clipboard is empty"
            case .pasteRefused: "Nothing pasted: paste wasn't allowed"
            case .pasteTooLarge: "Nothing pasted: more than 1 MB of text"
            }
        }

        public var kind: Kind {
            switch self {
            case .copying: .working
            case .copied, .pasted: .done
            case .nothingSelected, .secret, .copyTooLarge, .noAnswer,
                 .nothingToPaste, .pasteRefused, .pasteTooLarge: .failed
            }
        }
    }

    /// The most characters of the copied text's first line that "Copied" shows.
    public static let firstLineLimit = 60

    /// The copied text's first line that holds anything, without the spaces around it, cut
    /// after `firstLineLimit` characters with "…" in place of the rest.
    public static func firstLine(of text: String) -> String {
        let line = text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? ""
        return line.count > firstLineLimit ? String(line.prefix(firstLineLimit)) + "…" : line
    }

    public var message: Message
    /// When it showed.
    public var since: TimeInterval

    public var text: String { message.text }
    public var kind: Kind { message.kind }
}

/// When the status bubble shows: each message for 2.5 s, "Copying…" until the Mac's answer
/// or the phone's 3 s replaces it, a new message in place of the one before, and gone at once
/// on a tap.
public struct MoreStatusBubble: Equatable, Sendable {
    /// How long a message shows.
    public static let duration: TimeInterval = 2.5

    private var current: MoreStatus?

    public init() {}

    /// `message` shows from `time`. A message already showing is replaced and the time starts
    /// again.
    public mutating func show(_ message: MoreStatus.Message, at time: TimeInterval) {
        current = MoreStatus(message: message, since: time)
    }

    /// The message in the bubble at `time`; nil when none shows: before any message, once its
    /// time has passed, and after a tap. "Copying…" has `PhoneCopy.wait` seconds, by which
    /// time the Copy's own outcome has replaced it.
    public func shown(at time: TimeInterval) -> MoreStatus? {
        guard let current else { return nil }
        let lasts = current.kind == .working ? PhoneCopy.wait : Self.duration
        return time - current.since < lasts ? current : nil
    }

    /// The bubble was tapped: it goes at once.
    public mutating func hide() {
        current = nil
    }
}

/// The status bubble's sizes and place, in points, as EXPERIENCE.md, "Status bubble", gives
/// them.
public enum MoreStatusLayout {
    public static let height: CGFloat = 36
    public static let maxWidth: CGFloat = 420
    /// The bubble keeps this far from the picture's left and right edges when the picture is
    /// narrower than `maxWidth` allows.
    public static let sideInset: CGFloat = 16
    /// The bubble's bottom is this far above the picture's lower edge.
    public static let abovePictureEdge: CGFloat = 12
    /// The gap between the status bubble and another bubble under it, such as dictation's.
    public static let gapAboveOtherBubble: CGFloat = 8
    /// The icon left of the text.
    public static let iconSize: CGFloat = 16

    /// The most room the bubble takes in a picture `pictureWidth` wide.
    public static func maxWidth(pictureWidth: CGFloat) -> CGFloat {
        max(0, min(maxWidth, pictureWidth - 2 * sideInset))
    }
}

import CoreGraphics
import XCTest
@testable import SidecarKit

/// The More menu's Copy, Paste and Type: what the Mac does when the phone asks for its
/// selected text, on a stand-in clipboard, a key recorder and made-up times; how the Mac types
/// a text it is sent; what the phone does with the Mac's answer; whether Paste sends the
/// phone's clipboard and when the Type box's Done is on; and what the status bubble shows and
/// for how long. Nothing here touches a real clipboard or presses a real key.
final class TextTransferTests: XCTestCase {
    private typealias Message = MoreStatus.Message

    /// A clipboard of the test's own: what it holds, how often it changed, and how often its
    /// types and its text were read.
    private final class StandInClipboard {
        private(set) var changeCount = 7
        private var types: [String] = ["public.utf8-plain-text"]
        private var text: String? = "what was there before"
        private(set) var typeReads = 0
        private(set) var textReads = 0

        func set(text: String?, types: [String] = ["public.utf8-plain-text"]) {
            self.text = text
            self.types = types
            changeCount += 1
        }

        func readTypes() -> [String] {
            typeReads += 1
            return types
        }

        func readText() -> String? {
            textReads += 1
            return text
        }
    }

    /// The Mac app's part of a Copy, as `HostController` does it: note the change count, press
    /// `MacCopy.keys`, then look at the clipboard at each of `times` until the answer comes.
    /// `change` runs just before the look at the time it is keyed by. Returns the keys
    /// pressed and each answer with the time it was given.
    private func copy(on board: StandInClipboard, from start: TimeInterval = 100, lookingAt times: [TimeInterval],
                      changes: [TimeInterval: () -> Void] = [:]) -> (keys: [KeyEvent], answers: [(TimeInterval, ClipboardText)]) {
        var keys: [KeyEvent] = []
        var copy = MacCopy(changeCount: board.changeCount, at: start)
        MacCopy.keys.forEach { keys.append($0) }
        var answers: [(TimeInterval, ClipboardText)] = []
        for time in times {
            changes[time]?()
            if let answer = copy.look(changeCount: board.changeCount, types: board.readTypes, text: board.readText,
                                      at: start + time) {
                answers.append((time, answer))
            }
        }
        return (keys, answers)
    }

    /// Every 0.1 s from 0.1 to 2 s after the request: longer than the Mac waits.
    private let looks: [TimeInterval] = (1...20).map { Double($0) / 10 }

    // MARK: - The Mac's Copy

    /// E08-REQ-09: the phone asks, the clipboard changes 0.3 s later to plain text. The Mac
    /// presses exactly one ⌘C, C down and C up with Command and nothing else, and answers once,
    /// at the first look after the change, with that text.
    func testTheMacPressesCommandCOnceAndAnswersWithTheCopiedText() {
        XCTAssertEqual(MacCopy.keys, [
            KeyEvent(keyCode: MacKey.c, isDown: true, modifiers: .command),
            KeyEvent(keyCode: MacKey.c, isDown: false, modifiers: .command),
        ])
        XCTAssertEqual(MacKey.c, 0x08)
        XCTAssertEqual(MacCopy.lookEvery, 0.05)

        let board = StandInClipboard()
        let result = copy(on: board, lookingAt: looks, changes: [0.3: { board.set(text: "Bring the quarterly numbers") }])
        XCTAssertEqual(result.keys, MacCopy.keys, "one press of ⌘C")
        XCTAssertEqual(result.answers.map(\.0), [0.3], "one answer, at the look that saw the change")
        XCTAssertEqual(result.answers.first?.1, ClipboardText(text: "Bring the quarterly numbers"))
        XCTAssertEqual(board.textReads, 1, "the text is read once, for the answer")

        // Text that was on the clipboard before the request is never sent: only a change counts.
        let untouched = StandInClipboard()
        var early = MacCopy(changeCount: untouched.changeCount, at: 0)
        XCTAssertNil(early.look(changeCount: untouched.changeCount, types: untouched.readTypes, text: untouched.readText, at: 0.5))
        XCTAssertEqual(untouched.textReads, 0)
        XCTAssertEqual(untouched.typeReads, 0)

        // Two lines, an emoji and accents come back letter for letter.
        let exact = "line one\nline two 🙂 Ça va?"
        let other = StandInClipboard()
        let second = copy(on: other, lookingAt: looks, changes: [0.1: { other.set(text: exact) }])
        XCTAssertEqual(Array((second.answers.first?.1.text ?? "").utf8), Array(exact.utf8))
        XCTAssertNil(second.answers.first?.1.reason)
    }

    /// E08-REQ-10: a clipboard that never changes gets no answer before 1.5 s and "nothing
    /// selected" at 1.5 s, once, with nothing read from the clipboard. A clipboard that
    /// changes to something that is not text, a picture or an empty text, gets "nothing
    /// selected" at once.
    func testNoChangeAnswersNothingSelectedAt1Point5Seconds() {
        XCTAssertEqual(MacCopy.wait, 1.5)
        let board = StandInClipboard()
        var waiting = MacCopy(changeCount: board.changeCount, at: 100)
        for time in [100, 100.05, 100.75, 101.4, 101.49] {
            XCTAssertNil(waiting.look(changeCount: board.changeCount, types: board.readTypes, text: board.readText, at: time),
                         "an answer at \(time - 100) s")
        }
        XCTAssertFalse(waiting.hasAnswered)
        XCTAssertEqual(waiting.look(changeCount: board.changeCount, types: board.readTypes, text: board.readText, at: 101.5),
                       ClipboardText(reason: .nothingSelected))
        XCTAssertTrue(waiting.hasAnswered)
        // One answer for each request: later looks give nothing, also when the clipboard changes.
        XCTAssertNil(waiting.look(changeCount: board.changeCount, types: board.readTypes, text: board.readText, at: 101.55))
        board.set(text: "too late")
        XCTAssertNil(waiting.look(changeCount: board.changeCount, types: board.readTypes, text: board.readText, at: 101.6))
        XCTAssertEqual(board.textReads, 0)
        XCTAssertEqual(board.typeReads, 0)

        let whole = copy(on: StandInClipboard(), lookingAt: looks)
        XCTAssertEqual(whole.keys, MacCopy.keys)
        XCTAssertEqual(whole.answers.map(\.0), [1.5])
        XCTAssertEqual(whole.answers.first?.1, ClipboardText(reason: .nothingSelected))

        // A change that holds no text: a picture only, and an empty text.
        let picture = StandInClipboard()
        let noText = copy(on: picture, lookingAt: looks, changes: [0.2: { picture.set(text: nil, types: ["public.png"]) }])
        XCTAssertEqual(noText.answers.map(\.0), [0.2], "at once, not at 1.5 s")
        XCTAssertEqual(noText.answers.first?.1, ClipboardText(reason: .nothingSelected))
        let empty = StandInClipboard()
        let emptyText = copy(on: empty, lookingAt: looks, changes: [0.2: { empty.set(text: "") }])
        XCTAssertEqual(emptyText.answers.map(\.0), [0.2])
        XCTAssertEqual(emptyText.answers.first?.1, ClipboardText(reason: .nothingSelected))
    }

    /// E08-REQ-11: a change that carries the password managers' marker is answered "secret"
    /// with no text, and the text is never read from the clipboard.
    func testASecretStaysOnTheMacAndIsNeverRead() {
        XCTAssertEqual(MacCopy.secretMarker, "org.nspasteboard.ConcealedType")
        let board = StandInClipboard()
        let result = copy(on: board, lookingAt: looks, changes: [0.3: {
            board.set(text: "hunter2", types: ["public.utf8-plain-text", "org.nspasteboard.ConcealedType"])
        }])
        XCTAssertEqual(result.keys, MacCopy.keys)
        XCTAssertEqual(result.answers.map(\.0), [0.3])
        XCTAssertEqual(result.answers.first?.1, ClipboardText(reason: .secret))
        XCTAssertNil(result.answers.first?.1.text)
        XCTAssertEqual(board.textReads, 0, "the secret was read")
        // The answer's bytes hold the reason and nothing of the secret.
        let sent = String(decoding: SidecarKit.Message.clipboardText(result.answers[0].1).framed().dropFirst(5), as: UTF8.self)
        XCTAssertEqual(sent, #"{"reason":"secret"}"#)

        // The marker alone, in any place among the types, is enough.
        let last = StandInClipboard()
        let other = copy(on: last, lookingAt: looks, changes: [0.1: {
            last.set(text: "hunter2", types: ["org.nspasteboard.ConcealedType"])
        }])
        XCTAssertEqual(other.answers.first?.1, ClipboardText(reason: .secret))
        XCTAssertEqual(last.textReads, 0)
    }

    /// E08-REQ-10: 1 MB is 1,048,576 bytes of the text as UTF-8. A copied text of 1,048,577
    /// bytes is answered "too large" with no text; one of exactly 1,048,576 bytes is sent.
    func testTextOverOneMegabyteIsTooLargeAndExactlyOneMegabytePasses() {
        XCTAssertEqual(TextLimit.bytes, 1_048_576)
        let exactly = String(repeating: "a", count: 1_048_576)
        let over = exactly + "a"
        XCTAssertTrue(TextLimit.allows(exactly))
        XCTAssertFalse(TextLimit.allows(over))
        XCTAssertTrue(TextLimit.allows(""))
        // Bytes count, not letters: "é" is two bytes.
        let accents = String(repeating: "é", count: 524_288)
        XCTAssertEqual(accents.utf8.count, 1_048_576)
        XCTAssertTrue(TextLimit.allows(accents))
        XCTAssertFalse(TextLimit.allows(accents + "é"))

        let big = StandInClipboard()
        let tooLarge = copy(on: big, lookingAt: looks, changes: [0.3: { big.set(text: over) }])
        XCTAssertEqual(tooLarge.answers.map(\.0), [0.3])
        XCTAssertEqual(tooLarge.answers.first?.1, ClipboardText(reason: .tooLarge))
        XCTAssertNil(tooLarge.answers.first?.1.text)

        let fits = StandInClipboard()
        let passes = copy(on: fits, lookingAt: looks, changes: [0.3: { fits.set(text: exactly) }])
        XCTAssertEqual(passes.answers.map(\.0), [0.3])
        XCTAssertTrue(passes.answers.first?.1 == ClipboardText(text: exactly), "exactly 1 MB was not sent")
    }

    /// The Mac with no display for the phone presses nothing and answers "nothing selected".
    func testTheAnswerWithNoDisplayIsNothingSelected() {
        XCTAssertEqual(MacCopy.noAnswerPossible, ClipboardText(reason: .nothingSelected))
    }

    // MARK: - The Mac typing what Paste and Type send

    /// E08-REQ-12, E08-REQ-24: Paste and Type send their text in the message dictation uses,
    /// and the Mac types it with the conversion dictation uses. A line break, written "\n" or
    /// "\r\n", is one press of Return between the two lines, and an emoji is typed whole.
    func testTheMacTypesEachLineAndPressesReturnBetweenThem() {
        typealias Step = DictationTyping.Step
        XCTAssertEqual(DictationTyping.plan(for: "one\ntwo"), [.text("one"), .returnKey, .text("two")])
        XCTAssertEqual(DictationTyping.plan(for: "one\r\ntwo"), [.text("one"), .returnKey, .text("two")])
        XCTAssertEqual(DictationTyping.plan(for: "hi 🙂"), [.text("hi 🙂")])
        // The emoji's two UTF-16 units stay in one piece.
        let pieces = DictationTyping.plan(for: "hi 🙂").compactMap { step -> String? in
            if case .text(let piece) = step { return piece }
            return nil
        }
        XCTAssertEqual(pieces.map { Array($0.utf16).count }, [5])
        // The text the simulator check pastes: both lines and the emoji, one Return.
        XCTAssertEqual(DictationTyping.plan(for: "line one\nline two 🙂"), [.text("line one"), .returnKey, .text("line two 🙂")])
    }

    // MARK: - Paste on the phone

    /// E08-REQ-13: with no text on the phone's clipboard, empty or a picture only, nothing is
    /// sent, the clipboard is never read, so iOS never asks, and the bubble says the
    /// clipboard is empty. With text, the text is sent and the bubble says "Pasted on the
    /// Mac". Text over 1 MB is not sent. A read that gives nothing, because the user refused
    /// iOS's question, sends nothing and says paste wasn't allowed. A read that gives an empty
    /// text counts as no text.
    func testPasteSendsOnlyTextUpToOneMegabyteAndNeverReadsAnEmptyClipboard() {
        var reads = 0
        let empty = PasteRule.decide(hasText: false) {
            reads += 1
            return "must not be read"
        }
        XCTAssertEqual(empty, PasteRule.Outcome(text: nil, message: .nothingToPaste))
        XCTAssertEqual(reads, 0, "the clipboard was read with no text on it")
        XCTAssertEqual(empty.message.text, "Nothing to paste: the iPhone's clipboard is empty")

        let text = "line one\nline two 🙂"
        let pasted = PasteRule.decide(hasText: true) {
            reads += 1
            return text
        }
        XCTAssertEqual(pasted, PasteRule.Outcome(text: text, message: .pasted))
        XCTAssertEqual(reads, 1, "one read for one paste")
        XCTAssertEqual(pasted.message.text, "Pasted on the Mac")

        let exactly = String(repeating: "a", count: 1_048_576)
        XCTAssertTrue(PasteRule.decide(hasText: true) { exactly } == PasteRule.Outcome(text: exactly, message: .pasted),
                      "exactly 1 MB was not sent")
        let tooLarge = PasteRule.decide(hasText: true) { exactly + "a" }
        XCTAssertEqual(tooLarge, PasteRule.Outcome(text: nil, message: .pasteTooLarge))
        XCTAssertEqual(tooLarge.message.text, "Nothing pasted: more than 1 MB of text")

        let refused = PasteRule.decide(hasText: true) { nil }
        XCTAssertEqual(refused, PasteRule.Outcome(text: nil, message: .pasteRefused))
        XCTAssertEqual(refused.message.text, "Nothing pasted: paste wasn't allowed")

        XCTAssertEqual(PasteRule.decide(hasText: true) { "" }, PasteRule.Outcome(text: nil, message: .nothingToPaste))
        // Spaces and a line break are text: the Mac types them.
        XCTAssertEqual(PasteRule.decide(hasText: true) { " \n" }, PasteRule.Outcome(text: " \n", message: .pasted))
    }

    // MARK: - The Type box's Done

    /// E08-REQ-24: Done is off while the field is empty, with no line under it; off while the
    /// phone is not connected, with the line that says the text stays; off while the text is
    /// over 1 MB, with that line; and on for text while connected.
    func testDoneIsOffWhileEmptyNotConnectedOrOverOneMegabyte() {
        typealias State = TypeBoxRule.State
        XCTAssertEqual(TypeBoxRule.state(text: "", connected: true), State(doneIsOn: false, reason: nil))
        XCTAssertEqual(TypeBoxRule.state(text: "", connected: false), State(doneIsOn: false, reason: nil), "no line while empty")

        XCTAssertEqual(TypeBoxRule.state(text: "Hello Mac", connected: false),
                       State(doneIsOn: false, reason: "Not connected to the Mac. Your text stays here until it reconnects."))

        let exactly = String(repeating: "a", count: 1_048_576)
        XCTAssertEqual(TypeBoxRule.state(text: exactly + "a", connected: true),
                       State(doneIsOn: false, reason: "More than 1 MB of text."))
        XCTAssertEqual(TypeBoxRule.state(text: exactly, connected: true), State(doneIsOn: true, reason: nil))

        XCTAssertEqual(TypeBoxRule.state(text: "Hello Mac\nsecond line 🙂", connected: true), State(doneIsOn: true, reason: nil))
        // Spaces and a line break are text too.
        XCTAssertEqual(TypeBoxRule.state(text: "\n", connected: true), State(doneIsOn: true, reason: nil))
        // Not connected comes first: connecting again is the first thing to do.
        XCTAssertEqual(TypeBoxRule.state(text: exactly + "a", connected: false).reason, TypeBoxRule.offlineReason)
    }

    // MARK: - Copy on the phone

    /// E08-REQ-09, E08-REQ-10: an answer with text puts that text on the phone's clipboard and
    /// shows "Copied" with its first line. An answer with a reason shows that reason's line and
    /// leaves the clipboard alone, and so does a reason this build does not know, which reads
    /// as nothing selected.
    func testTheMacsAnswerBecomesClipboardTextOrAReason() {
        typealias Outcome = PhoneCopy.Outcome
        var copy = PhoneCopy()
        XCTAssertFalse(copy.isWaiting)
        copy.begin(at: 10)
        XCTAssertTrue(copy.isWaiting)
        let copied = copy.answered(ClipboardText(text: "Bring the quarterly numbers"))
        XCTAssertEqual(copied, Outcome(clipboardText: "Bring the quarterly numbers", message: .copied("Bring the quarterly numbers")))
        XCTAssertEqual(copied?.message.text, "Copied “Bring the quarterly numbers”")
        XCTAssertFalse(copy.isWaiting)

        let reasons: [(ClipboardText, Message, String)] = [
            (ClipboardText(reason: .nothingSelected), .nothingSelected, "Nothing copied: select text on the Mac first"),
            (ClipboardText(reason: .secret), .secret, "Nothing copied: passwords stay on the Mac"),
            (ClipboardText(reason: .tooLarge), .copyTooLarge, "Nothing copied: more than 1 MB of text"),
            // A reason from a later Mac app, no reason at all, and an empty text.
            (ClipboardText(text: nil, reason: "picture"), .nothingSelected, "Nothing copied: select text on the Mac first"),
            (ClipboardText(text: nil, reason: nil), .nothingSelected, "Nothing copied: select text on the Mac first"),
            (ClipboardText(text: "", reason: nil), .nothingSelected, "Nothing copied: select text on the Mac first"),
        ]
        for (reply, message, text) in reasons {
            copy.begin(at: 20)
            let outcome = copy.answered(reply)
            XCTAssertEqual(outcome, Outcome(clipboardText: nil, message: message), "\(reply)")
            XCTAssertNil(outcome?.clipboardText, "\(reply) would change the phone's clipboard")
            XCTAssertEqual(outcome?.message.text, text)
            XCTAssertFalse(copy.isWaiting)
        }

        // The whole text goes to the clipboard, lines, emoji and all; the bubble has its first line.
        copy.begin(at: 30)
        let lines = copy.answered(ClipboardText(text: "line one\nline two 🙂"))
        XCTAssertEqual(lines?.clipboardText, "line one\nline two 🙂")
        XCTAssertEqual(lines?.message.text, "Copied “line one”")
    }

    /// E08-REQ-10: with no answer the phone says "the Mac didn't answer" at 3 s, not before,
    /// and once. An answer after that is ignored, as is one that arrives when no Copy was
    /// tapped. When the connection ends while a Copy waits, "didn't answer" comes at once.
    func testNoAnswerIn3SecondsAndLateAnswersAreIgnored() {
        typealias Outcome = PhoneCopy.Outcome
        XCTAssertEqual(PhoneCopy.wait, 3)
        var copy = PhoneCopy()
        copy.begin(at: 100)
        for time in [100, 101, 102.5, 102.99] {
            XCTAssertNil(copy.tick(at: time), "gave up at \(time - 100) s")
        }
        XCTAssertTrue(copy.isWaiting)
        let gaveUp = copy.tick(at: 103)
        XCTAssertEqual(gaveUp, Outcome(clipboardText: nil, message: .noAnswer))
        XCTAssertEqual(gaveUp?.message.text, "Nothing copied: the Mac didn't answer")
        XCTAssertNil(copy.tick(at: 103.1), "said it twice")
        // The late answer: nothing is done with it, text or not.
        XCTAssertNil(copy.answered(ClipboardText(text: "too late")))
        XCTAssertNil(copy.answered(ClipboardText(reason: .secret)))

        // Nobody tapped Copy: an answer, the time and the end of the connection do nothing.
        var idle = PhoneCopy()
        XCTAssertNil(idle.answered(ClipboardText(text: "nobody asked")))
        XCTAssertNil(idle.tick(at: 1_000))
        XCTAssertNil(idle.connectionEnded())

        // The connection ends 1 s after the tap.
        var cut = PhoneCopy()
        cut.begin(at: 200)
        XCTAssertNil(cut.tick(at: 201))
        XCTAssertEqual(cut.connectionEnded(), Outcome(clipboardText: nil, message: .noAnswer))
        XCTAssertFalse(cut.isWaiting)
        XCTAssertNil(cut.connectionEnded(), "said it twice")
        XCTAssertNil(cut.tick(at: 203))
        XCTAssertNil(cut.answered(ClipboardText(text: "after the connection ended")))

        // A second tap 1 s after the first: its own 3 s count, and the answer is its answer.
        var twice = PhoneCopy()
        twice.begin(at: 300)
        twice.begin(at: 301)
        XCTAssertNil(twice.tick(at: 303), "the first tap's 3 s")
        XCTAssertEqual(twice.answered(ClipboardText(text: "two"))?.clipboardText, "two")
        XCTAssertNil(twice.answered(ClipboardText(text: "one")), "a second answer for one wait")
    }

    /// E08-REQ-09: "Copied" shows the first line of the text that holds anything, without the
    /// spaces around it, cut after 60 characters with "…".
    func testCopiedShowsTheFirstLineCutAt60Characters() {
        XCTAssertEqual(MoreStatus.firstLineLimit, 60)
        XCTAssertEqual(MoreStatus.firstLine(of: "Bring the quarterly numbers"), "Bring the quarterly numbers")
        XCTAssertEqual(MoreStatus.firstLine(of: "one\ntwo"), "one")
        XCTAssertEqual(MoreStatus.firstLine(of: "one\r\ntwo"), "one")
        XCTAssertEqual(MoreStatus.firstLine(of: "\n\n  second is first  \nthird"), "second is first")
        XCTAssertEqual(MoreStatus.firstLine(of: " \n\t"), "")
        let sixty = String(repeating: "a", count: 60)
        XCTAssertEqual(MoreStatus.firstLine(of: sixty), sixty)
        XCTAssertEqual(MoreStatus.firstLine(of: sixty + "b"), sixty + "…")
        XCTAssertEqual(MoreStatus.firstLine(of: String(repeating: "東", count: 200)), String(repeating: "東", count: 60) + "…")
        // An emoji made of several parts is one character and is never cut in half.
        let families = String(repeating: "👨‍👩‍👧‍👦", count: 61)
        XCTAssertEqual(MoreStatus.firstLine(of: families), String(repeating: "👨‍👩‍👧‍👦", count: 60) + "…")
        XCTAssertEqual(Message.copied(sixty + "b\nmore").text, "Copied “\(sixty)…”")
    }

    // MARK: - The status bubble

    /// Every message's wording, as EXPERIENCE.md, "Status bubble", lists it, and the sign left
    /// of it: a spinner while the Mac has not answered, a tick for what worked, a cross for
    /// what did not.
    func testEveryMessageHasItsWordingAndItsSign() {
        let all: [(Message, String, MoreStatus.Kind)] = [
            (.copying, "Copying…", .working),
            (.copied("Bring the quarterly numbers"), "Copied “Bring the quarterly numbers”", .done),
            (.nothingSelected, "Nothing copied: select text on the Mac first", .failed),
            (.secret, "Nothing copied: passwords stay on the Mac", .failed),
            (.copyTooLarge, "Nothing copied: more than 1 MB of text", .failed),
            (.noAnswer, "Nothing copied: the Mac didn't answer", .failed),
            (.pasted, "Pasted on the Mac", .done),
            (.nothingToPaste, "Nothing to paste: the iPhone's clipboard is empty", .failed),
            (.pasteRefused, "Nothing pasted: paste wasn't allowed", .failed),
            (.pasteTooLarge, "Nothing pasted: more than 1 MB of text", .failed),
        ]
        for (message, text, kind) in all {
            XCTAssertEqual(message.text, text)
            XCTAssertEqual(message.kind, kind, text)
            let status = MoreStatus(message: message, since: 0)
            XCTAssertEqual(status.text, text)
            XCTAssertEqual(status.kind, kind, text)
        }
        XCTAssertEqual(Set(all.map(\.1)).count, 10, "two messages read the same")
    }

    /// E08-REQ-09: a message shows for 2.5 s. "Copying…" shows until the Mac's answer replaces
    /// it, or until the phone's 3 s are over. A second message 1 s after the first replaces it,
    /// and its 2.5 s start again. A tap hides the bubble at once.
    func testAMessageShowsFor2Point5SecondsAndANewOneStartsAgain() {
        XCTAssertEqual(MoreStatusBubble.duration, 2.5)
        var bubble = MoreStatusBubble()
        XCTAssertNil(bubble.shown(at: 0), "a bubble before any message")
        bubble.show(.pasted, at: 10)
        XCTAssertEqual(bubble.shown(at: 10), MoreStatus(message: .pasted, since: 10))
        XCTAssertEqual(bubble.shown(at: 12)?.message, .pasted)
        XCTAssertEqual(bubble.shown(at: 12.49)?.message, .pasted)
        XCTAssertNil(bubble.shown(at: 12.5))
        XCTAssertNil(bubble.shown(at: 100))

        // "Copying…": still there at 2.5 s, and replaced by the answer whenever it comes.
        bubble.show(.copying, at: 20)
        XCTAssertEqual(bubble.shown(at: 22.5)?.message, .copying, "Copying… went after 2.5 s")
        XCTAssertEqual(bubble.shown(at: 22.99)?.message, .copying)
        XCTAssertNil(bubble.shown(at: 23), "Copying… outlasts the phone's 3 s")
        bubble.show(.copying, at: 30)
        bubble.show(.copied("one"), at: 30.4)
        XCTAssertEqual(bubble.shown(at: 30.4)?.message, .copied("one"))
        XCTAssertEqual(bubble.shown(at: 32.89)?.message, .copied("one"))
        XCTAssertNil(bubble.shown(at: 32.9))

        // The whole Copy with no answer: "Copying…" for 3 s, then "didn't answer" for 2.5 s.
        var copy = PhoneCopy()
        copy.begin(at: 40)
        bubble.show(.copying, at: 40)
        XCTAssertNil(copy.tick(at: 42.5))
        XCTAssertEqual(bubble.shown(at: 42.5)?.message, .copying)
        if let outcome = copy.tick(at: 43) { bubble.show(outcome.message, at: 43) }
        XCTAssertEqual(bubble.shown(at: 43)?.message, .noAnswer)
        XCTAssertEqual(bubble.shown(at: 45.49)?.message, .noAnswer)
        XCTAssertNil(bubble.shown(at: 45.5))

        // A second message at 1 s: it replaces the first, until 3.5 s.
        bubble = MoreStatusBubble()
        bubble.show(.copied("one"), at: 0)
        bubble.show(.copied("two"), at: 1)
        XCTAssertEqual(bubble.shown(at: 1)?.message, .copied("two"))
        XCTAssertEqual(bubble.shown(at: 2.5)?.message, .copied("two"), "the first message's 2.5 s no longer count")
        XCTAssertEqual(bubble.shown(at: 3.49)?.message, .copied("two"))
        XCTAssertNil(bubble.shown(at: 3.5))

        // A tap: gone at once, and a later message shows again.
        bubble.show(.pasted, at: 50)
        bubble.hide()
        XCTAssertNil(bubble.shown(at: 50.1))
        bubble.show(.nothingToPaste, at: 51)
        XCTAssertEqual(bubble.shown(at: 51.5)?.message, .nothingToPaste)
    }

    /// The bubble's sizes, as EXPERIENCE.md, "Status bubble", gives them: 36 pt high, at most
    /// 420 pt wide, its bottom 12 pt above the picture's lower edge, and 8 pt above another
    /// bubble. In a narrow picture it keeps 16 pt from each side.
    func testTheBubblesSizesAndPlace() {
        XCTAssertEqual(MoreStatusLayout.height, 36)
        XCTAssertEqual(MoreStatusLayout.maxWidth, 420)
        XCTAssertEqual(MoreStatusLayout.abovePictureEdge, 12)
        XCTAssertEqual(MoreStatusLayout.gapAboveOtherBubble, 8)
        XCTAssertEqual(MoreStatusLayout.iconSize, 16)
        XCTAssertEqual(MoreStatusLayout.maxWidth(pictureWidth: 669), 420)
        XCTAssertEqual(MoreStatusLayout.maxWidth(pictureWidth: 466), 420)
        XCTAssertEqual(MoreStatusLayout.maxWidth(pictureWidth: 400), 368)
        XCTAssertEqual(MoreStatusLayout.maxWidth(pictureWidth: 0), 0)
        // The gap above dictation's bubble is the gap that bubble keeps above the launcher's note.
        XCTAssertEqual(MoreStatusLayout.gapAboveOtherBubble, Dictation.gapAboveNote)
        XCTAssertEqual(MoreStatusLayout.abovePictureEdge, Dictation.bubbleAboveFold(noteShows: false))
    }
}

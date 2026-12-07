import CoreGraphics
import XCTest
@testable import SidecarKit

/// Dictation's decisions: how a phrase is joined to what was sent before it, when a phrase is
/// sent and when listening stops, on made-up times, how the Mac types a text, which language
/// is recognised and where, the two permission messages, what the bubble shows and where, and
/// the script the simulator check's stand-in recogniser plays.
final class DictationTests: XCTestCase {
    private typealias Action = DictationSession.Action

    // MARK: - Joining

    /// E07-REQ-05: the first phrase of a session is sent without the spaces in front of it,
    /// and a phrase that holds nothing after that is not sent.
    func testTheFirstPhraseLosesItsLeadingSpaces() {
        XCTAssertEqual(DictationJoin.phrase("  hi", afterSent: nil), "hi")
        XCTAssertEqual(DictationJoin.phrase("hi", afterSent: nil), "hi")
        XCTAssertEqual(DictationJoin.phrase("\t hi there ", afterSent: nil), "hi there ")
        // Nothing sent yet reads the same as no text sent yet.
        XCTAssertEqual(DictationJoin.phrase("  hi", afterSent: ""), "hi")
        for empty in ["", " ", "   ", "\t"] {
            XCTAssertNil(DictationJoin.phrase(empty, afterSent: nil), "\"\(empty)\"")
            XCTAssertNil(DictationJoin.phrase(empty, afterSent: "Hello."), "\"\(empty)\" after text")
        }
        // A line break is something to send: the Mac presses Return for it.
        XCTAssertEqual(DictationJoin.phrase("\n", afterSent: nil), "\n")
        XCTAssertEqual(DictationJoin.phrase(" \nhi", afterSent: nil), "\nhi")
    }

    /// E07-REQ-05: a later phrase of the same session gets one space in front.
    func testALaterPhraseGetsOneSpaceInFront() {
        XCTAssertEqual(DictationJoin.phrase("how are you", afterSent: "Hello there."), " how are you")
        XCTAssertEqual(DictationJoin.phrase("東京", afterSent: "Ça va?"), " 東京")
        XCTAssertEqual(DictationJoin.phrase("(or not)", afterSent: "Maybe"), " (or not)")
        XCTAssertEqual(DictationJoin.phrase("“quoted”", afterSent: "He said"), " “quoted”")
    }

    /// E07-REQ-05: no space is added before closing punctuation.
    func testNoSpaceBeforeClosingPunctuation() {
        let closing: [Character] = [".", ",", "!", "?", ";", ":", ")", "]", "’", "”"]
        XCTAssertEqual(DictationJoin.closing, Set(closing))
        for mark in closing {
            XCTAssertEqual(DictationJoin.phrase("\(mark) and on", afterSent: "Hello there"), "\(mark) and on", "\(mark)")
            XCTAssertEqual(DictationJoin.phrase("\(mark)", afterSent: "Hello there"), "\(mark)", "\(mark) alone")
        }
    }

    /// E07-REQ-05: no space is added after an opening bracket or quotation mark, nor where a
    /// space or line break is there already on either side.
    func testNoSpaceAfterAnOpeningBracketOrWhereOneIsThereAlready() {
        let opening: [Character] = ["(", "[", "{", "“", "‘"]
        XCTAssertEqual(DictationJoin.opening, Set(opening))
        for mark in opening {
            XCTAssertEqual(DictationJoin.phrase("word", afterSent: "Hello \(mark)"), "word", "\(mark)")
        }
        XCTAssertEqual(DictationJoin.phrase("word", afterSent: "Hello "), "word", "a space before")
        XCTAssertEqual(DictationJoin.phrase("word", afterSent: "Hello\n"), "word", "a line break before")
        XCTAssertEqual(DictationJoin.phrase(" word", afterSent: "Hello"), " word", "a space after")
        XCTAssertEqual(DictationJoin.phrase("\nword", afterSent: "Hello"), "\nword", "a line break after")
        XCTAssertEqual(DictationJoin.phrase("\n", afterSent: "Hello"), "\n", "a line break alone")
    }

    // MARK: - Typing plan

    private func joined(_ steps: [DictationTyping.Step]) -> String {
        steps.map { step -> String in
            switch step {
            case .text(let piece): piece
            case .returnKey: "\n"
            }
        }.joined()
    }

    private func pieces(_ steps: [DictationTyping.Step]) -> [String] {
        steps.compactMap { if case .text(let piece) = $0 { return piece } else { return nil } }
    }

    /// E07-REQ-04, -06: a text is typed in pieces of at most 20 UTF-16 units that join back to
    /// exactly the text, and no character is split, an emoji included.
    func testTheTypingPlanJoinsBackToTheTextAndSplitsNoCharacter() {
        XCTAssertEqual(DictationTyping.pieceLimit, 20)
        XCTAssertEqual(DictationTyping.plan(for: "東京😀 ok"), [.text("東京😀 ok")])
        XCTAssertEqual(DictationTyping.plan(for: "Ça va? Ünïcödé, 東京."), [.text("Ça va? Ünïcödé, 東京.")])
        XCTAssertEqual(DictationTyping.plan(for: ""), [])

        // Longer than one piece: 26 letters are 20 and 6.
        XCTAssertEqual(DictationTyping.plan(for: "abcdefghijklmnopqrstuvwxyz"), [.text("abcdefghijklmnopqrst"), .text("uvwxyz")])

        // An emoji is two units or more. 19 letters and then one: the emoji does not fit the
        // first piece and goes whole into the next.
        let family = "👨‍👩‍👧‍👦"
        XCTAssertEqual(family.count, 1)
        XCTAssertEqual(family.utf16.count, 11)
        let texts = [
            String(repeating: "a", count: 19) + "😀" + "b",
            String(repeating: "😀", count: 25),
            "Ça va? Ünïcödé, 東京. " + family + family + " e\u{301}e\u{301}e\u{301} 🇫🇷🇯🇵 and a long tail of plain words",
            String(repeating: "東", count: 41),
        ]
        for text in texts {
            let plan = DictationTyping.plan(for: text)
            XCTAssertEqual(joined(plan), text)
            XCTAssertGreaterThan(plan.count, 1, text)
            let characters = Set(text.map(String.init))
            for piece in pieces(plan) {
                XCTAssertLessThanOrEqual(piece.utf16.count, DictationTyping.pieceLimit, piece)
                XCTAssertFalse(piece.isEmpty)
                // Every character of a piece is a whole character of the text.
                XCTAssertTrue(piece.allSatisfy { characters.contains(String($0)) }, piece)
            }
            XCTAssertEqual(pieces(plan).reduce(0) { $0 + $1.count }, text.count, "a character was split: \(text)")
        }
        XCTAssertEqual(DictationTyping.plan(for: String(repeating: "a", count: 19) + "😀b"),
                       [.text(String(repeating: "a", count: 19)), .text("😀b")])
    }

    /// E07-REQ-04: a character longer than one piece is a piece by itself, never cut.
    func testACharacterLongerThanAPieceIsOnePiece() {
        // One letter with thirty accents: 31 units, one character.
        let long = "e" + String(repeating: "\u{301}", count: 30)
        XCTAssertEqual(long.count, 1)
        XCTAssertEqual(long.utf16.count, 31)
        XCTAssertEqual(DictationTyping.plan(for: long), [.text(long)])
        XCTAssertEqual(DictationTyping.plan(for: "ab" + long + "cd"), [.text("ab"), .text(long), .text("cd")])
    }

    /// E07-REQ-06: a line break is a press of Return, and a carriage return with a line feed
    /// is one.
    func testALineBreakIsAReturnPress() {
        XCTAssertEqual(DictationTyping.plan(for: "one\ntwo"), [.text("one"), .returnKey, .text("two")])
        XCTAssertEqual(DictationTyping.plan(for: "one\r\ntwo"), [.text("one"), .returnKey, .text("two")])
        XCTAssertEqual(DictationTyping.plan(for: "one\rtwo"), [.text("one"), .returnKey, .text("two")])
        XCTAssertEqual(DictationTyping.plan(for: "\n"), [.returnKey])
        XCTAssertEqual(DictationTyping.plan(for: "one\n\ntwo\n"), [.text("one"), .returnKey, .returnKey, .text("two"), .returnKey])
        // A break also ends a piece: the letters after it start a new one.
        let plan = DictationTyping.plan(for: String(repeating: "a", count: 15) + "\n" + String(repeating: "b", count: 15))
        XCTAssertEqual(plan, [.text(String(repeating: "a", count: 15)), .returnKey, .text(String(repeating: "b", count: 15))])
    }

    // MARK: - The listening session

    /// E07-REQ-03: words heard, then 1 s with no new words: the phrase is sent once and the
    /// recogniser is told to begin a new phrase.
    func testAPhraseIsSentAfterOneSecondWithoutNewWords() {
        XCTAssertEqual(DictationSession.phrasePause, 1)
        var session = DictationSession(startedAt: 100)
        XCTAssertEqual(session.heard("hello", at: 100.3), [])
        XCTAssertEqual(session.heard("hello world", at: 100.6), [])
        XCTAssertEqual(session.words, "hello world")
        XCTAssertEqual(session.tick(at: 101.5), [], "0.9 s after the last new words")
        // The same text again is no new words: the pause is counted from 100.6.
        XCTAssertEqual(session.heard("hello world", at: 101.55), [])
        XCTAssertEqual(session.tick(at: 101.6), [.send("hello world"), .beginNewPhrase])
        XCTAssertEqual(session.tick(at: 101.7), [], "the phrase was sent twice")
        XCTAssertEqual(session.words, "hello world", "the bubble keeps what was sent")
        XCTAssertTrue(session.isListening)

        // The next phrase starts from nothing and is joined with a space.
        XCTAssertEqual(session.heard("how", at: 102), [])
        XCTAssertEqual(session.words, "hello world how")
        XCTAssertEqual(session.heard("how are you", at: 102.4), [])
        XCTAssertEqual(session.tick(at: 103.3), [])
        XCTAssertEqual(session.tick(at: 103.4), [.send(" how are you"), .beginNewPhrase])
        XCTAssertEqual(session.words, "hello world how are you")
    }

    /// E07-REQ-03, -05: the recogniser ends a phrase: it is sent at once, joined to what was
    /// sent before, and the next phrase begins.
    func testAPhraseTheRecogniserFinishesIsSentAtOnce() {
        var session = DictationSession(startedAt: 0)
        session.heard("Hello", at: 0.2)
        XCTAssertEqual(session.finished("Hello there.", at: 0.5), [.send("Hello there."), .beginNewPhrase])
        XCTAssertEqual(session.heard("how are you", at: 0.8), [])
        XCTAssertEqual(session.words, "Hello there. how are you")
        XCTAssertEqual(session.finished("how are you", at: 1.0), [.send(" how are you"), .beginNewPhrase])
        XCTAssertEqual(session.finished(", indeed", at: 1.2), [.send(", indeed"), .beginNewPhrase])
        XCTAssertEqual(session.words, "Hello there. how are you, indeed")
        // A phrase that holds nothing is not sent; the next one still begins.
        XCTAssertEqual(session.finished("", at: 1.3), [.beginNewPhrase])
        XCTAssertEqual(session.finished("  ", at: 1.4), [.beginNewPhrase])
        XCTAssertEqual(session.tick(at: 2.5), [], "an ended phrase was sent again by the pause")
        // The first phrase of a session loses its leading spaces.
        var other = DictationSession(startedAt: 0)
        XCTAssertEqual(other.finished("  hi", at: 0.5), [.send("hi"), .beginNewPhrase])
        XCTAssertEqual(other.finished("one\ntwo", at: 0.7), [.send(" one\ntwo"), .beginNewPhrase])
    }

    /// E07-REQ-18, -13: 3 s with no new words stop listening, also from the start with none
    /// heard, and nothing more is sent.
    func testThreeSecondsOfSilenceStopListening() {
        XCTAssertEqual(DictationSession.silenceLimit, 3)
        var silent = DictationSession(startedAt: 50)
        XCTAssertEqual(silent.tick(at: 52.9), [])
        XCTAssertEqual(silent.words, "")
        XCTAssertEqual(silent.tick(at: 53), [.stopListening])
        XCTAssertFalse(silent.isListening)
        XCTAssertEqual(silent.tick(at: 54), [], "it stopped twice")
        XCTAssertEqual(silent.heard("late", at: 54.1), [])
        XCTAssertEqual(silent.finished("late", at: 54.2), [], "words after the stop were sent")
        XCTAssertEqual(silent.stop(at: 54.3), [])

        // Words, then silence: the phrase goes after 1 s, listening stops 3 s after the words.
        var session = DictationSession(startedAt: 0)
        session.heard("hello world", at: 0.5)
        XCTAssertEqual(session.tick(at: 1.5), [.send("hello world"), .beginNewPhrase])
        XCTAssertEqual(session.tick(at: 3.4), [])
        XCTAssertEqual(session.tick(at: 3.5), [.stopListening])
        XCTAssertFalse(session.isListening)

        // New words start the 3 s again; the recogniser ending a phrase with the words
        // already heard does not.
        var talking = DictationSession(startedAt: 0)
        talking.heard("one", at: 2.5)
        XCTAssertEqual(talking.tick(at: 3.2), [])
        XCTAssertEqual(talking.finished("one", at: 3.4), [.send("one"), .beginNewPhrase])
        XCTAssertEqual(talking.tick(at: 5.4), [])
        XCTAssertEqual(talking.tick(at: 5.5), [.stopListening])

        // A look that comes late, with a phrase still unsent: it is sent, and listening stops.
        var late = DictationSession(startedAt: 0)
        late.heard("still here", at: 0.5)
        XCTAssertEqual(late.tick(at: 4), [.send("still here"), .stopListening])
    }

    /// E07-REQ-16, -17: a stop (a second tap, the deck going, the session ending, the app
    /// leaving the front) sends the words not yet sent, then listening stops.
    func testAStopSendsTheWordsNotYetSent() {
        var session = DictationSession(startedAt: 0)
        XCTAssertEqual(session.finished("Hello there.", at: 0.4), [.send("Hello there."), .beginNewPhrase])
        session.heard("how are", at: 0.7)
        XCTAssertEqual(session.stop(at: 0.9), [.send(" how are"), .stopListening])
        XCTAssertFalse(session.isListening)
        XCTAssertEqual(session.stop(at: 1), [], "a second stop sent the words again")
        XCTAssertEqual(session.tick(at: 5), [])

        // Nothing unsent: only the stop.
        var sent = DictationSession(startedAt: 0)
        XCTAssertEqual(sent.finished("Done.", at: 0.4), [.send("Done."), .beginNewPhrase])
        XCTAssertEqual(sent.stop(at: 0.5), [.stopListening])
        var nothing = DictationSession(startedAt: 0)
        XCTAssertEqual(nothing.stop(at: 0.5), [.stopListening])
    }

    /// E07-REQ-13, -17: a failure is a stop: "half a" heard first is sent, nothing heard
    /// sends nothing, and listening stops either way.
    func testAFailureStopsListeningAndSendsWhatWasHeard() {
        var session = DictationSession(startedAt: 0)
        session.heard("half a", at: 0.4)
        XCTAssertEqual(session.failed(at: 0.6), [.send("half a"), .stopListening])
        XCTAssertFalse(session.isListening)
        XCTAssertEqual(session.heard("half a sentence", at: 0.9), [])
        XCTAssertEqual(session.tick(at: 2), [], "words after the failure were sent")

        var nothing = DictationSession(startedAt: 0)
        XCTAssertEqual(nothing.failed(at: 0.5), [.stopListening])
        XCTAssertFalse(nothing.isListening)
    }

    /// E07-REQ-07: what the session sent, for the dictation history: nothing before the first
    /// phrase, then every phrase joined as it was sent, the rest a stop sends included. Words
    /// heard and not yet sent are no part of it, and nothing joins it after the stop.
    func testTheSentTextIsEverythingTheSessionSent() {
        var session = DictationSession(startedAt: 0)
        XCTAssertEqual(session.sentText, "")
        session.heard("Hello", at: 0.2)
        XCTAssertEqual(session.sentText, "", "words not yet sent count as sent")
        XCTAssertEqual(session.finished("Hello there.", at: 0.4), [.send("Hello there."), .beginNewPhrase])
        XCTAssertEqual(session.sentText, "Hello there.")
        session.heard("how are", at: 0.7)
        XCTAssertEqual(session.sentText, "Hello there.")
        XCTAssertEqual(session.words, "Hello there. how are")
        XCTAssertEqual(session.stop(at: 0.9), [.send(" how are"), .stopListening])
        XCTAssertEqual(session.sentText, "Hello there. how are", "the stop's last words are missing")
        XCTAssertEqual(session.heard("too late", at: 1.2), [])
        XCTAssertEqual(session.stop(at: 1.3), [])
        XCTAssertEqual(session.sentText, "Hello there. how are", "the sent text changed after the stop")

        // A phrase the pause ended, a line break inside a phrase, and the silence stopping it.
        var paused = DictationSession(startedAt: 0)
        paused.heard("one\ntwo", at: 0.5)
        XCTAssertEqual(paused.tick(at: 1.5), [.send("one\ntwo"), .beginNewPhrase])
        XCTAssertEqual(paused.tick(at: 3.5), [.stopListening])
        XCTAssertEqual(paused.sentText, "one\ntwo")

        // A failure sends what was heard: that is sent text too.
        var failed = DictationSession(startedAt: 0)
        failed.heard("half a", at: 0.4)
        XCTAssertEqual(failed.failed(at: 0.6), [.send("half a"), .stopListening])
        XCTAssertEqual(failed.sentText, "half a")

        // A session that sent nothing has no text, however it stopped.
        var silent = DictationSession(startedAt: 0)
        XCTAssertEqual(silent.tick(at: 3), [.stopListening])
        XCTAssertEqual(silent.sentText, "")
        var blank = DictationSession(startedAt: 0)
        XCTAssertEqual(blank.finished("  ", at: 0.4), [.beginNewPhrase])
        XCTAssertEqual(blank.stop(at: 0.5), [.stopListening])
        XCTAssertEqual(blank.sentText, "")
    }

    // MARK: - Language

    /// E07-REQ-25, -26, -27: the phone's language "fr" with fr-FR and fr-CA supported is
    /// fr-FR, and the line reads "on phone" or "server" as the recogniser was asked.
    func testFrenchIsFrenchOfFranceOnThePhoneOrByTheServer() throws {
        let supported = ["en-US", "fr-CA", "fr-FR", "de-DE"]
        let french = try XCTUnwrap(DictationLanguage.choice(preferred: ["fr"], supported: supported))
        XCTAssertEqual(french, "fr-FR")
        XCTAssertEqual(DictationLanguage.reading(locale: french, onPhone: true), "fr-FR, on phone")
        XCTAssertEqual(DictationLanguage.reading(locale: french, onPhone: false), "fr-FR, server")
    }

    /// E07-REQ-25: the same language and region first; then the language's usual region; then
    /// the first supported one of that language; and the phone's next language when the first
    /// is not supported at all.
    func testTheLanguageRule() {
        let supported = ["en-GB", "en-US", "fr-CA", "fr-FR", "pt-BR", "zh-CN", "zh-TW", "zh-HK", "de-AT"]
        XCTAssertEqual(DictationLanguage.choice(preferred: ["fr-CA"], supported: supported), "fr-CA")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["en-GB", "fr-FR"], supported: supported), "en-GB")
        // A region the recogniser does not have: the language's usual one.
        XCTAssertEqual(DictationLanguage.choice(preferred: ["fr-US"], supported: supported), "fr-FR")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["en-AU"], supported: supported), "en-US")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["en"], supported: supported), "en-US")
        // The writing decides the usual region of Chinese.
        XCTAssertEqual(DictationLanguage.choice(preferred: ["zh-Hans-CN"], supported: supported), "zh-CN")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["zh-Hans"], supported: supported), "zh-CN")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["zh-Hant"], supported: supported), "zh-TW")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["zh-Hant-HK"], supported: supported), "zh-HK")
        // Neither the region nor the usual one: the first of that language, in the order given.
        XCTAssertEqual(DictationLanguage.choice(preferred: ["pt-PT"], supported: supported), "pt-BR")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["de"], supported: supported), "de-AT")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["fr-BE"], supported: ["fr-CA", "fr-CH"]), "fr-CA")
        // iOS's own spelling of a supported language, with an underscore.
        XCTAssertEqual(DictationLanguage.choice(preferred: ["fr"], supported: ["fr_CA", "fr_FR"]), "fr-FR")
        // Not supported: the phone's next language, and nil when none is.
        XCTAssertEqual(DictationLanguage.choice(preferred: ["is-IS", "fr"], supported: supported), "fr-FR")
        XCTAssertNil(DictationLanguage.choice(preferred: ["is-IS"], supported: supported))
        XCTAssertNil(DictationLanguage.choice(preferred: [], supported: supported))
        XCTAssertNil(DictationLanguage.choice(preferred: ["fr"], supported: []))
    }

    /// The stand-in recogniser's languages hold French of France and of Canada, so the
    /// simulator check's French launch reads "fr-FR".
    func testTheStandInRecogniserKnowsFrenchOfFranceAndCanada() {
        XCTAssertTrue(DictationScript.supportedLocales.contains("fr-FR"))
        XCTAssertTrue(DictationScript.supportedLocales.contains("fr-CA"))
        XCTAssertEqual(DictationLanguage.choice(preferred: ["fr"], supported: DictationScript.supportedLocales), "fr-FR")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["fr-US"], supported: DictationScript.supportedLocales), "fr-FR")
        XCTAssertEqual(DictationLanguage.choice(preferred: ["en"], supported: DictationScript.supportedLocales), "en-US")
    }

    // MARK: - Permissions

    /// E07-REQ-12: each denied permission has its message with the Settings step; the
    /// microphone is looked at first.
    func testEachDeniedPermissionHasItsMessage() {
        XCTAssertEqual(DictationPermission(microphoneAllowed: true, speechAllowed: true), .granted)
        XCTAssertEqual(DictationPermission(microphoneAllowed: false, speechAllowed: true), .microphoneDenied)
        XCTAssertEqual(DictationPermission(microphoneAllowed: true, speechAllowed: false), .speechDenied)
        XCTAssertEqual(DictationPermission(microphoneAllowed: false, speechAllowed: false), .microphoneDenied)
        XCTAssertNil(DictationPermission.granted.message)
        XCTAssertEqual(DictationPermission.microphoneDenied.message,
                       "Microphone access is off. Turn it on in Settings → Privacy & Security → Microphone → Sidecar Mini.")
        XCTAssertEqual(DictationPermission.speechDenied.message,
                       "Speech recognition is off. Turn it on in Settings → Privacy & Security → Speech Recognition → Sidecar Mini.")
    }

    // MARK: - The bubble

    /// E07-REQ-19: the bubble reads "Listening…" until words are heard, then the words, with
    /// the newest showing when there are too many.
    func testTheBubbleShowsTheWordsAndTheNewestWhenThereAreTooMany() {
        XCTAssertEqual(Dictation.bubbleText(words: ""), "Listening…")
        XCTAssertEqual(Dictation.bubbleText(words: "  "), "Listening…")
        XCTAssertEqual(Dictation.bubbleText(words: "hello world"), "hello world")
        XCTAssertEqual(Dictation.bubbleText(words: "Hello there. how are you"), "Hello there. how are you")
        XCTAssertEqual(Dictation.bubbleText(words: "one\ntwo"), "one two")

        let exactly = String(repeating: "a", count: Dictation.bubbleMostCharacters)
        XCTAssertEqual(Dictation.bubbleText(words: exactly), exactly)
        // Twenty-five words of four letters: 124 characters. The cut falls inside a word,
        // which goes too.
        let words = (1...25).map { String(format: "w%03d", $0) }.joined(separator: " ")
        let shown = Dictation.bubbleText(words: words)
        XCTAssertTrue(shown.hasPrefix("…w"), shown)
        XCTAssertTrue(shown.hasSuffix("w024 w025"), shown)
        XCTAssertLessThanOrEqual(shown.count, Dictation.bubbleMostCharacters + 1)
        XCTAssertTrue(words.hasSuffix(String(shown.dropFirst())), "the bubble shows something that was not heard: \(shown)")
        XCTAssertTrue(shown.dropFirst().split(separator: " ").allSatisfy { $0.count == 4 }, "a word was cut: \(shown)")
        // No space to cut at: the newest characters.
        let chinese = String(repeating: "東", count: 100) + "京"
        XCTAssertEqual(Dictation.bubbleText(words: chinese), "…" + String(repeating: "東", count: 79) + "京")
    }

    /// The bubble's bottom is 12 pt above the fold line, as the "Couldn't open" note's is, and
    /// above that note with 8 pt between them while it shows.
    func testTheBubbleSitsAboveTheFoldAndAboveTheNote() {
        XCTAssertEqual(Dictation.bubbleAboveFold(noteShows: false), 12)
        XCTAssertEqual(Dictation.bubbleAboveFold(noteShows: false), LauncherSheetLayout.noteAboveFold)
        XCTAssertEqual(Dictation.bubbleAboveFold(noteShows: true), 12 + 40 + 8)
        // The note's capsule ends 12 pt above the fold and is 40 pt tall: the bubble starts
        // above its top.
        let noteTop = LauncherSheetLayout.noteAboveFold + LauncherSheetLayout.noteHeight
        XCTAssertGreaterThan(Dictation.bubbleAboveFold(noteShows: true), noteTop)
        XCTAssertEqual(Dictation.Identifier.bubble, "dictation-bubble")
        XCTAssertEqual(Dictation.Identifier.message, "dictation-message")
        XCTAssertEqual(Dictation.Identifier.reading, "dictation-reading")
    }

    // MARK: - The stand-in recogniser's script

    /// The script reaches the phone app as JSON in the environment and reads back the same;
    /// a tap past the last session plays one that is allowed everything and hears nothing.
    func testTheScriptReadsBackAndEndsWithSessionsThatHearNothing() throws {
        XCTAssertEqual(DictationScript.environmentKey, "SIDECAR_TEST_DICTATION")
        let script = DictationScript(sessions: [
            .init(steps: [.hears("hello", after: 0.3), .finishes("Ça va? Ünïcödé, 東京.", after: 0.4), .finishes("one\ntwo", after: 0.2)]),
            .init(permission: .microphoneDenied),
            .init(permission: .speechDenied, onPhone: false, steps: [.fails(after: 0.5)]),
        ])
        let read = try XCTUnwrap(DictationScript(launchValue: script.launchValue))
        XCTAssertEqual(read, script)
        XCTAssertEqual(read.session(at: 0).steps.map(\.event),
                       [.hears("hello"), .finishes("Ça va? Ünïcödé, 東京."), .finishes("one\ntwo")])
        XCTAssertEqual(read.session(at: 0).steps.map(\.after), [0.3, 0.4, 0.2])
        XCTAssertEqual(read.session(at: 1).permission, .microphoneDenied)
        XCTAssertEqual(read.session(at: 2).permission, .speechDenied)
        XCTAssertFalse(read.session(at: 2).onPhone)
        XCTAssertEqual(read.session(at: 2).steps.map(\.event), [.fails])
        for past in [3, 4, 100] {
            XCTAssertEqual(read.session(at: past), DictationScript.Session(permission: .granted, onPhone: true, steps: []))
        }
        XCTAssertEqual(DictationScript().session(at: 0).steps, [])
        XCTAssertNil(DictationScript(launchValue: "no script"))
        XCTAssertNil(DictationScript(launchValue: ""))
        // A step that names nothing is passed over.
        XCTAssertNil(DictationScript.Step(after: 1, hears: nil, finishes: nil, fails: nil).event)
        XCTAssertNil(DictationScript.Step(after: 1, hears: nil, finishes: nil, fails: false).event)
    }

    /// The stand-in's scripts, played through the session rule the way the phone plays them:
    /// what the simulator check expects the stand-in Mac to receive.
    func testTheSimulatorChecksScriptsSendWhatItExpects() {
        /// Plays the steps with a look every tenth of a second, and for 4 s after the last.
        func sent(_ steps: [DictationScript.Step]) -> (texts: [String], stopped: Bool) {
            var session = DictationSession(startedAt: 0)
            var texts: [String] = []
            func take(_ actions: [Action]) {
                for case .send(let text) in actions { texts.append(text) }
            }
            var time = 0.0
            var looked = 0.0
            func look(until end: Double) {
                while looked + 0.1 <= end + 0.0001 {
                    looked += 0.1
                    take(session.tick(at: looked))
                }
            }
            for step in steps {
                time += step.after
                look(until: time)
                switch step.event {
                case .hears(let text): take(session.heard(text, at: time))
                case .finishes(let text): take(session.finished(text, at: time))
                case .fails: take(session.failed(at: time))
                case nil: break
                }
            }
            look(until: time + 4)
            return (texts, !session.isListening)
        }

        var result = sent([.finishes("Hello there.", after: 0.5), .hears("how are you", after: 0.5)])
        XCTAssertEqual(result.texts, ["Hello there.", " how are you"])
        XCTAssertTrue(result.stopped)
        result = sent([.finishes("Ça va? Ünïcödé, 東京.", after: 0.5)])
        XCTAssertEqual(result.texts, ["Ça va? Ünïcödé, 東京."])
        result = sent([.finishes("one\ntwo", after: 0.5)])
        XCTAssertEqual(result.texts, ["one\ntwo"])
        result = sent([.hears("hello world", after: 0.5)])
        XCTAssertEqual(result.texts, ["hello world"])
        XCTAssertTrue(result.stopped)
        // Revised by a blank at its end for 8 s: still one phrase, sent once without the blank.
        XCTAssertEqual(DictationScript.helloWorldRevised.count, 21)
        XCTAssertEqual(DictationScript.helloWorldRevised.reduce(0) { $0 + $1.after }, 8.5, accuracy: 0.001)
        result = sent(DictationScript.helloWorldRevised)
        XCTAssertEqual(result.texts, ["hello world"])
        XCTAssertTrue(result.stopped)
        // Words that keep coming 0.6 s apart are one phrase until something stops listening.
        var growing = DictationSession(startedAt: 0)
        var words = "", time = 0.0
        for word in 1...50 {
            words += (word == 1 ? "" : " ") + "w\(word)"
            for _ in 0..<6 {
                time += 0.1
                XCTAssertEqual(growing.tick(at: time), [], "at \(time) s")
            }
            XCTAssertEqual(growing.heard(words, at: time), [])
        }
        XCTAssertEqual(growing.stop(at: time), [.send(words), .stopListening])
        // After a failure the stand-in's later steps change nothing.
        result = sent([.hears("half a", after: 0.4), .fails(after: 0.3), .hears("half a sentence", after: 0.3)])
        XCTAssertEqual(result.texts, ["half a"])
        XCTAssertTrue(result.stopped)
        result = sent([.fails(after: 0.5), .hears("too late", after: 0.3)])
        XCTAssertEqual(result.texts, [])
        XCTAssertTrue(result.stopped)
        result = sent([])
        XCTAssertEqual(result.texts, [])
        XCTAssertTrue(result.stopped)
    }
}

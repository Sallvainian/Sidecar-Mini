import XCTest
@testable import SidecarKit

/// The dictation history's decisions: what a listening session adds, newest first with no
/// repeats, the limit of 100, deleting one entry and all of them, the saved form on a settings
/// store of the test's own, and the sheet's wording and identifiers.
final class DictationHistoryTests: XCTestCase {
    /// A settings store of the test's own, so no test reads or writes the Mac's settings.
    private final class TestStore: SettingsStore {
        var values: [String: Any] = [:]
        /// Every key written, oldest first.
        var writes: [String] = []
        func object(forKey defaultName: String) -> Any? { values[defaultName] }
        func set(_ value: Any?, forKey defaultName: String) {
            values[defaultName] = value
            writes.append(defaultName)
        }
    }

    /// A moment `seconds` after a fixed one, so every entry's date can be told from the others.
    private func date(_ seconds: TimeInterval) -> Date {
        Date(timeIntervalSince1970: 1_800_000_000 + seconds)
    }

    /// A history that was told of these sessions in this order, one second apart from 0.
    private func after(sessions texts: [String]) -> DictationHistory {
        var history = DictationHistory()
        for (index, text) in texts.enumerated() {
            history.add(sessionText: text, at: date(TimeInterval(index)))
        }
        return history
    }

    // MARK: - Adding

    /// E07-REQ-07, -08: sessions "a", "b", then "a" again: the history reads "a", "b", and
    /// "a" carries the later date.
    func testTheNewestIsFirstAndARepeatMovesToTheTop() {
        var history = DictationHistory()
        XCTAssertEqual(history.entries, [])
        XCTAssertTrue(history.add(sessionText: "a", at: date(1)))
        XCTAssertTrue(history.add(sessionText: "b", at: date(2)))
        XCTAssertEqual(history.entries.map(\.text), ["b", "a"])
        XCTAssertEqual(history.entries.map(\.date), [date(2), date(1)])

        XCTAssertTrue(history.add(sessionText: "a", at: date(3)))
        XCTAssertEqual(history.entries.map(\.text), ["a", "b"])
        XCTAssertEqual(history.entries.map(\.date), [date(3), date(2)], "the repeated text does not carry the later date")

        // The match is exact: other capitals or accents are another text.
        XCTAssertTrue(history.add(sessionText: "A", at: date(4)))
        XCTAssertTrue(history.add(sessionText: "á", at: date(5)))
        XCTAssertEqual(history.entries.map(\.text), ["á", "A", "a", "b"])
        // The newest again changes only its date.
        XCTAssertTrue(history.add(sessionText: "á", at: date(6)))
        XCTAssertEqual(history.entries.map(\.text), ["á", "A", "a", "b"])
        XCTAssertEqual(history.entries.first?.date, date(6))
    }

    /// E07-REQ-07: the session's text is kept without the spaces and line breaks at its two
    /// ends; those inside it stay. A text that differs from an entry only by them is that entry.
    func testASessionsTextIsTrimmed() {
        var history = DictationHistory()
        XCTAssertTrue(history.add(sessionText: "  hello \n", at: date(1)))
        XCTAssertEqual(history.entries, [DictationHistory.Entry(text: "hello", date: date(1))])
        XCTAssertTrue(history.add(sessionText: "\n\tone\ntwo  three \r\n", at: date(2)))
        XCTAssertEqual(history.entries.first?.text, "one\ntwo  three")
        XCTAssertTrue(history.add(sessionText: "hello  ", at: date(3)))
        XCTAssertEqual(history.entries.map(\.text), ["hello", "one\ntwo  three"])
        XCTAssertEqual(history.entries.first?.date, date(3))
        // Accents, Japanese and a line break inside are kept as they are.
        XCTAssertTrue(history.add(sessionText: "Ça va? 東京.", at: date(4)))
        XCTAssertEqual(history.entries.first?.text, "Ça va? 東京.")
    }

    /// E07-REQ-07: a session that sent no text, or only spaces and line breaks, leaves the
    /// history as it was.
    func testASessionThatSentNothingAddsNothing() {
        var history = after(sessions: ["a", "b"])
        let before = history
        for nothing in ["", " ", "   ", "\n", " \n\t \r\n "] {
            XCTAssertFalse(history.add(sessionText: nothing, at: date(9)), "\"\(nothing)\"")
            XCTAssertEqual(history, before, "\"\(nothing)\"")
        }
        var empty = DictationHistory()
        XCTAssertFalse(empty.add(sessionText: "", at: date(9)))
        XCTAssertEqual(empty.entries, [])
    }

    /// E07-REQ-09: 101 different texts added to an empty history: 100 are kept, newest
    /// first, and the first one added is gone.
    func testTheHistoryKeepsTheHundredNewest() {
        XCTAssertEqual(DictationHistory.limit, 100)
        let texts = (1...101).map { "note \($0)" }
        var history = after(sessions: Array(texts.prefix(100)))
        XCTAssertEqual(history.entries.count, 100)
        XCTAssertEqual(history.entries.last?.text, "note 1")

        XCTAssertTrue(history.add(sessionText: "note 101", at: date(100)))
        XCTAssertEqual(history.entries.count, 100)
        XCTAssertEqual(history.entries.map(\.text), Array(texts.dropFirst().reversed()))
        XCTAssertFalse(history.entries.contains { $0.text == "note 1" }, "the oldest entry was kept past the limit")
    }

    /// E07-REQ-08, -09: a history of 100, its oldest text added again: still 100, that entry
    /// first, none dropped.
    func testARepeatInAFullHistoryDropsNothing() {
        let texts = (1...100).map { "note \($0)" }
        var history = after(sessions: texts)
        XCTAssertEqual(history.entries.last?.text, "note 1")

        XCTAssertTrue(history.add(sessionText: " note 1 ", at: date(500)))
        XCTAssertEqual(history.entries.count, 100)
        XCTAssertEqual(history.entries.map(\.text), ["note 1"] + texts.dropFirst().reversed())
        XCTAssertEqual(history.entries.first?.date, date(500))
        XCTAssertEqual(Set(history.entries.map(\.text)), Set(texts), "an entry was dropped")
    }

    // MARK: - Deleting

    /// E07-REQ-22: "c", "b", "a"; deleting "b" leaves "c", "a". A text that is not there
    /// changes nothing.
    func testDeletingOneEntryLeavesTheOthersInOrder() {
        var history = after(sessions: ["a", "b", "c"])
        XCTAssertEqual(history.entries.map(\.text), ["c", "b", "a"])
        XCTAssertTrue(history.delete("b"))
        XCTAssertEqual(history.entries.map(\.text), ["c", "a"])
        XCTAssertEqual(history.entries.map(\.date), [date(2), date(0)], "a kept entry's date changed")

        let before = history
        XCTAssertFalse(history.delete("b"), "an entry was deleted twice")
        XCTAssertFalse(history.delete("C"))
        XCTAssertFalse(history.delete(""))
        XCTAssertEqual(history, before)

        XCTAssertTrue(history.delete("c"))
        XCTAssertTrue(history.delete("a"))
        XCTAssertEqual(history.entries, [])
    }

    /// E07-REQ-23: Clear All empties the history. An empty one has nothing to clear.
    func testClearTakesEveryEntryOut() {
        var history = after(sessions: ["a", "b", "c"])
        XCTAssertTrue(history.clear())
        XCTAssertEqual(history.entries, [])
        XCTAssertFalse(history.clear())
        // It fills again from nothing.
        XCTAssertTrue(history.add(sessionText: "d", at: date(7)))
        XCTAssertEqual(history.entries.map(\.text), ["d"])
    }

    /// A list from anywhere obeys the rules once it is a history: no text twice, the first of
    /// two kept, and no more than 100.
    func testAHistoryMadeFromAListObeysTheRules() {
        typealias Entry = DictationHistory.Entry
        let doubled = DictationHistory(entries: [Entry(text: "a", date: date(3)), Entry(text: "b", date: date(2)),
                                                 Entry(text: "a", date: date(1))])
        XCTAssertEqual(doubled.entries, [Entry(text: "a", date: date(3)), Entry(text: "b", date: date(2))])
        let many = DictationHistory(entries: (1...130).map { Entry(text: "note \($0)", date: date(TimeInterval(-$0))) })
        XCTAssertEqual(many.entries.count, 100)
        XCTAssertEqual(many.entries.first?.text, "note 1")
        XCTAssertEqual(many.entries.last?.text, "note 100")
    }

    // MARK: - Kept between launches

    /// E07-REQ-10: the history saved to a settings store is read by a new value on the same
    /// store with the same texts, the same dates and the same order. Each change is written
    /// in the call that makes it, and one that changes nothing writes nothing.
    func testTheHistoryIsSavedByEachChangeAndReadBack() {
        let store = TestStore()
        XCTAssertEqual(DictationHistorySetting.key, "dictationHistory")
        var setting = DictationHistorySetting(store: store)
        XCTAssertEqual(setting.history.entries, [], "a phone that never dictated has a history")
        XCTAssertEqual(store.writes, [], "reading wrote")

        XCTAssertTrue(setting.add(sessionText: "first note", at: date(1)))
        XCTAssertEqual(store.writes, ["dictationHistory"])
        XCTAssertEqual(DictationHistorySetting(store: store).history, setting.history, "what is read back after the first session")
        XCTAssertTrue(setting.add(sessionText: " Ça va? 東京.\n", at: date(2.25)))
        XCTAssertTrue(setting.add(sessionText: "one\ntwo", at: date(3)))
        XCTAssertTrue(setting.add(sessionText: "first note", at: date(4.5)))
        XCTAssertEqual(store.writes.count, 4)

        let readBack = DictationHistorySetting(store: store).history
        XCTAssertEqual(readBack, setting.history)
        XCTAssertEqual(readBack.entries.map(\.text), ["first note", "one\ntwo", "Ça va? 東京."])
        XCTAssertEqual(readBack.entries.map(\.date), [date(4.5), date(3), date(2.25)])
        XCTAssertTrue(store.values["dictationHistory"] is Data, "the saved form is not data")

        // A session that sent nothing saves nothing.
        XCTAssertFalse(setting.add(sessionText: "  \n", at: date(5)))
        XCTAssertEqual(store.writes.count, 4, "a session that sent nothing was saved")
    }

    /// E07-REQ-22, -23, -24: deleting one entry and Clear All are saved. Deleting a text that
    /// is not there saves nothing, and neither does a Clear All that was cancelled, which
    /// calls nothing.
    func testDeletingAndClearingAreSaved() {
        let store = TestStore()
        var setting = DictationHistorySetting(store: store)
        for (index, text) in ["a", "b", "c"].enumerated() {
            setting.add(sessionText: text, at: date(TimeInterval(index)))
        }
        XCTAssertEqual(store.writes.count, 3)

        XCTAssertTrue(setting.delete("b"))
        XCTAssertEqual(store.writes.count, 4)
        XCTAssertEqual(DictationHistorySetting(store: store).history.entries.map(\.text), ["c", "a"])
        XCTAssertFalse(setting.delete("b"))
        XCTAssertFalse(setting.delete("nothing like it"))
        XCTAssertEqual(store.writes.count, 4, "deleting a text that is not there was saved")
        // Cancel calls nothing: what is saved is what it was.
        XCTAssertEqual(DictationHistorySetting(store: store).history.entries.map(\.text), ["c", "a"])

        XCTAssertTrue(setting.clear())
        XCTAssertEqual(store.writes.count, 5)
        XCTAssertEqual(setting.history.entries, [])
        XCTAssertEqual(DictationHistorySetting(store: store).history.entries, [], "the cleared history came back")
        XCTAssertTrue(store.values["dictationHistory"] is Data, "an emptied history is saved as a list with no entry")
        XCTAssertFalse(setting.clear())
        XCTAssertEqual(store.writes.count, 5, "clearing an empty history was saved")

        // It fills again and is kept.
        XCTAssertTrue(setting.add(sessionText: "d", at: date(9)))
        XCTAssertEqual(DictationHistorySetting(store: store).history.entries, [DictationHistory.Entry(text: "d", date: date(9))])
    }

    /// E07-REQ-10: with nothing saved, or a saved value that cannot be read, the history is
    /// empty, and the next session is saved over it.
    func testNothingSavedOrAValueThatCannotBeReadIsAnEmptyHistory() {
        XCTAssertEqual(DictationHistorySetting(store: TestStore()).history.entries, [])
        let junk: [Any] = ["first note", 7, true, ["a", "b"], Data("not json".utf8), Data("{\"text\":\"a\"}".utf8),
                           Data("[{\"text\":\"a\"}]".utf8), Data()]
        for value in junk {
            let store = TestStore()
            store.values[DictationHistorySetting.key] = value
            var setting = DictationHistorySetting(store: store)
            XCTAssertEqual(setting.history.entries, [], "\(value)")
            XCTAssertEqual(store.writes, [], "\(value): reading wrote")
            XCTAssertTrue(setting.add(sessionText: "a", at: date(1)), "\(value)")
            XCTAssertEqual(DictationHistorySetting(store: store).history.entries.map(\.text), ["a"], "\(value)")
        }
    }

    // MARK: - A session's text

    /// Plays one session of the simulator check's stand-in recogniser through the session
    /// rule the way the phone plays it, with a look every tenth of a second and for 4 s after
    /// the last step, and returns what the session sent the Mac and its text once it stopped.
    private func played(_ steps: [DictationScript.Step]) -> (sent: [String], text: String, stopped: Bool) {
        var session = DictationSession(startedAt: 0)
        var sent: [String] = []
        func take(_ actions: [DictationSession.Action]) {
            for case .send(let text) in actions { sent.append(text) }
        }
        var time = 0.0, looked = 0.0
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
        return (sent, session.sentText, !session.isListening)
    }

    /// E07-REQ-07: an entry is one listening session's whole text, never one phrase. The
    /// simulator check's three sessions, each one note finished half a second after the tap,
    /// give the history "third note", "second note", "first note"; a session of two phrases
    /// is one entry, joined as it was sent; a session that heard nothing adds none.
    func testEachListeningSessionIsOneEntry() {
        var history = DictationHistory()
        for (index, note) in ["first note", "second note", "third note"].enumerated() {
            let session = played([.finishes(note, after: 0.5)])
            XCTAssertEqual(session.sent, [note])
            XCTAssertTrue(session.stopped, "the session did not end by itself")
            XCTAssertTrue(history.add(sessionText: session.text, at: date(TimeInterval(index))))
        }
        XCTAssertEqual(history.entries.map(\.text), ["third note", "second note", "first note"])

        let two = played([.finishes("Hello there.", after: 0.5), .hears("how are you", after: 0.5)])
        XCTAssertEqual(two.sent, ["Hello there.", " how are you"])
        XCTAssertTrue(history.add(sessionText: two.text, at: date(10)))
        XCTAssertEqual(history.entries.first?.text, "Hello there. how are you")
        XCTAssertEqual(history.entries.count, 4, "the two phrases of one session made two entries")

        let silent = played([])
        XCTAssertTrue(silent.stopped)
        XCTAssertFalse(history.add(sessionText: silent.text, at: date(11)))
        let failed = played([.fails(after: 0.5), .hears("too late", after: 0.3)])
        XCTAssertFalse(history.add(sessionText: failed.text, at: date(12)))
        XCTAssertEqual(history.entries.count, 4)
    }

    // MARK: - Sending an entry again

    /// E07-REQ-11, INV-1: what a tap on an entry sends the Mac is one text message, code 25,
    /// with exactly the entry's text, accents, Japanese and a line break included. That the
    /// history is the same after a tap is the simulator check's to prove: making the message
    /// cannot change it, so nothing here could show that it did.
    func testAnEntrySentAgainIsItsTextAsItIsInTheTextMessage() throws {
        let history = after(sessions: ["first note", "Ça va? 東京.", "one\ntwo"])
        for entry in history.entries {
            let message = Message.dictatedText(entry.resent)
            let (type, payload) = message.encoded()
            XCTAssertEqual(type, .dictatedText, entry.text)
            XCTAssertEqual(type.rawValue, 25, "a resend uses another message code")
            guard case .dictatedText(let read)? = try Message.decode(type: type.rawValue, payload: payload) else {
                return XCTFail("\(entry.text): the Mac reads no dictated text")
            }
            XCTAssertEqual(Array(read.text.utf8), Array(entry.text.utf8), "the Mac is sent another text than the entry's")
        }
        XCTAssertEqual(history.entries.map(\.resent.text), ["one\ntwo", "Ça va? 東京.", "first note"])
    }

    // MARK: - The sheet

    /// The sheet's wording and the identifiers the simulator check finds its parts by.
    func testTheSheetsWordingAndIdentifiers() {
        XCTAssertEqual(DictationHistory.title, "Dictation History")
        XCTAssertEqual(DictationHistory.clearTitle, "Clear All")
        XCTAssertEqual(DictationHistory.doneTitle, "Done")
        XCTAssertEqual(DictationHistory.emptyLine, "No dictations yet")
        XCTAssertEqual(DictationHistory.clearQuestion, "Clear all dictations?")
        XCTAssertEqual(DictationHistory.cancelTitle, "Cancel")
        XCTAssertEqual(DictationHistory.deleteTitle, "Delete")
        XCTAssertEqual(DictationHistory.Identifier.sheet, "dictation-history")
        XCTAssertEqual(DictationHistory.Identifier.done, "dictation-history-done")
        XCTAssertEqual(DictationHistory.Identifier.clear, "dictation-history-clear")
        XCTAssertEqual(DictationHistory.Identifier.empty, "dictation-history-empty")
        XCTAssertEqual((0...2).map(DictationHistory.Identifier.entry), ["dictation-history-entry-0", "dictation-history-entry-1",
                                                                         "dictation-history-entry-2"])
    }
}

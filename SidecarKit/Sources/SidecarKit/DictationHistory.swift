import Foundation

// The dictation history: what the user dictated, kept on the phone so it can be sent to the
// Mac again. A long press on the deck's Microphone button opens it as a sheet over the deck.
// Every decision is in this file, so it is tested without a phone: what a listening session
// adds, the order, the limit, deleting one entry and all of them (`DictationHistory`), where
// the phone keeps it between launches (`DictationHistorySetting`), and the sheet's wording and
// identifiers. A resend changes nothing here: the entry's text goes to the Mac as it is, in
// the same text message a dictated phrase does (`DictatedText`, message code 25).

/// The dictations the phone keeps, newest first. One entry is one listening session's whole
/// text, from the tap that started it to whatever stopped it, never one phrase. No two entries
/// have the same text, so the text says which entry is meant.
public struct DictationHistory: Equatable, Sendable {
    /// The most entries kept. One added to a full history drops the oldest.
    public static let limit = 100

    public struct Entry: Codable, Equatable, Sendable {
        /// The session's text, with no space or line break at either end.
        public var text: String
        /// When it was dictated: when the session that last said it stopped.
        public var date: Date

        public init(text: String, date: Date) {
            self.text = text
            self.date = date
        }

        /// What a tap on the entry sends the Mac: its text as it is, in the text message a
        /// dictated phrase goes in (`DictatedText`, message code 25), and nothing else. The
        /// history is not told: a resend moves no entry and changes no date.
        public var resent: DictatedText {
            DictatedText(text: text)
        }
    }

    /// Newest first.
    public private(set) var entries: [Entry]

    /// A history that holds `entries`, newest first. Of two with the same text the first is
    /// kept, and those past `limit` are left out, so a list from anywhere obeys the rules.
    public init(entries: [Entry] = []) {
        var texts: Set<String> = []
        self.entries = Array(entries.filter { texts.insert($0.text).inserted }.prefix(Self.limit))
    }

    /// A listening session stopped at `date`, having sent `sessionText` to the Mac
    /// (`DictationSession.sentText`). The text loses the spaces and line breaks at its two
    /// ends and goes first. An entry with exactly that text is replaced by it, so the text is
    /// there once, with the later date. A session that sent nothing, or nothing but spaces
    /// and line breaks, adds nothing. Returns whether the history changed.
    @discardableResult
    public mutating func add(sessionText: String, at date: Date) -> Bool {
        let text = sessionText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return false }
        entries.removeAll { $0.text == text }
        entries.insert(Entry(text: text, date: date), at: 0)
        if entries.count > Self.limit { entries.removeLast(entries.count - Self.limit) }
        return true
    }

    /// Takes the entry with this text out. A text that is not there changes nothing. Returns
    /// whether the history changed.
    @discardableResult
    public mutating func delete(_ text: String) -> Bool {
        guard let index = entries.firstIndex(where: { $0.text == text }) else { return false }
        entries.remove(at: index)
        return true
    }

    /// Takes every entry out. Returns whether the history changed: false when it was empty.
    @discardableResult
    public mutating func clear() -> Bool {
        guard !entries.isEmpty else { return false }
        entries = []
        return true
    }

    // MARK: - The sheet's wording and identifiers

    /// The identifiers the simulator check finds the sheet's parts by.
    public enum Identifier {
        /// The sheet itself: there while the history is open.
        public static let sheet = "dictation-history"
        public static let done = "dictation-history-done"
        public static let clear = "dictation-history-clear"
        /// The line an empty history shows in the list's place.
        public static let empty = "dictation-history-empty"

        /// The entry at `place`, counted from 0, newest first.
        public static func entry(_ place: Int) -> String {
            "dictation-history-entry-\(place)"
        }
    }

    public static let title = "Dictation History"
    /// The button in the sheet's header, and the destructive button of the question it raises.
    public static let clearTitle = "Clear All"
    public static let doneTitle = "Done"
    /// What the sheet shows while the history holds nothing.
    public static let emptyLine = "No dictations yet"
    /// The question Clear All asks before anything is deleted.
    public static let clearQuestion = "Clear all dictations?"
    public static let cancelTitle = "Cancel"
    /// The button a swipe on an entry uncovers.
    public static let deleteTitle = "Delete"
}

/// The dictation history and where the phone keeps it between launches. It is read once, when
/// this is made, and each change is written to the store in the call that makes it.
///
/// The saved form is the entries as JSON under the setting `dictationHistory`. With no value
/// there, or one that is no such list, the history is empty.
public struct DictationHistorySetting {
    public static let key = "dictationHistory"

    private let store: SettingsStore
    public private(set) var history: DictationHistory

    public init(store: SettingsStore) {
        self.store = store
        if let data = store.object(forKey: Self.key) as? Data,
           let entries = try? JSONDecoder().decode([DictationHistory.Entry].self, from: data) {
            history = DictationHistory(entries: entries)
        } else {
            history = DictationHistory()
        }
    }

    /// `DictationHistory.add`, saved. Returns whether the history changed.
    @discardableResult
    public mutating func add(sessionText: String, at date: Date) -> Bool {
        let changed = history.add(sessionText: sessionText, at: date)
        return saved(changed)
    }

    /// `DictationHistory.delete`, saved. Returns whether the history changed.
    @discardableResult
    public mutating func delete(_ text: String) -> Bool {
        let changed = history.delete(text)
        return saved(changed)
    }

    /// `DictationHistory.clear`, saved. Returns whether the history changed.
    @discardableResult
    public mutating func clear() -> Bool {
        let changed = history.clear()
        return saved(changed)
    }

    /// Writes the history as it is now when a change changed it. One that changed nothing
    /// writes nothing. Called once the change is made: the history is read here.
    private func saved(_ changed: Bool) -> Bool {
        if changed, let data = try? JSONEncoder().encode(history.entries) {
            store.set(data, forKey: Self.key)
        }
        return changed
    }
}

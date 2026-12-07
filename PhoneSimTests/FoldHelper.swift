import Foundation
import Network

/// Folds, turns, taps and swipes the iPhone Duo simulator from a test, through AXe, and reads
/// and sets the simulator's clipboard, through simctl.
///
/// AXe runs on the Mac and a test runs inside the simulator, so the test cannot start it. The two
/// take turns through `PhoneSimTests/fold-helper.py`, which must be running on the Mac: the test
/// sends it one line over the Mac's loopback address (which the simulator shares), the helper
/// runs the matching AXe command, and the test waits for the one-line answer. With no helper
/// running every call throws, which fails the test: a skip would hide a fold the app missed.
///
/// The connection uses the Network framework, so App Transport Security does not apply.
enum FoldHelper {
    struct Failure: Error, CustomStringConvertible {
        /// How the error for a request AXe or the helper failed begins.
        static let axeCouldNot = "AXe could not do"
        /// What the error for a picture ends with when AXe failed every time it was asked.
        static let noPicture = "AXe took no picture in three asks"
        let description: String
    }

    /// The same number as `DEFAULT_PORT` in fold-helper.py.
    static let port: UInt16 = 52031

    /// "closed", "open" or degrees from 0 to 180. Returns when the screens have settled. The
    /// helper asks AXe up to three times and looks at the hinge and the screens after a try AXe
    /// reports as failed, for 300 s in all (`FOLD_WAIT` in fold-helper.py) and a little more
    /// for what it writes in its log, hence the longer wait.
    static func setHinge(_ angle: String) throws {
        try ask("hinge \(angle)", timeout: 360)
    }

    static func setHinge(_ degrees: Double) throws {
        try setHinge(String(Int(degrees.rounded())))
    }

    /// "left" or "right". Returns when the screen has reached the new orientation. The helper
    /// reads the orientation before the turn and after one AXe could not confirm, and may ask up
    /// to three times, 70 s for each of those: 490 s at the very longest.
    static func rotate(_ direction: String) throws {
        try ask("rotate \(direction)", timeout: 520)
    }

    /// Has AXe save a picture of the simulator's screen on the Mac, in the helper's screenshot
    /// folder, and returns where. A picture taken by the test itself comes out black on the
    /// iPhone Duo simulator. `name` is lower-case letters, digits and hyphens. The wait covers
    /// the three times the helper may ask AXe for it, 70 s each.
    ///
    /// When AXe failed all three, the simulator has stopped answering it: on GitHub that lasted
    /// two minutes, and the test's own reads of the screen stayed slow for a while after (run
    /// 47706241523). So before the error is thrown the helper waits, for up to 150 s, until AXe
    /// can read the simulator's screens again, and the error says how that went and ends with
    /// `Failure.noPicture`. Whoever catches it knows the simulator answers again, or does not.
    @discardableResult
    static func screenshot(_ name: String) throws -> String {
        do {
            return try ask("screenshot \(name)", timeout: 240)
        } catch let failure as Failure where failure.description.hasPrefix(Failure.axeCouldNot)
            && !failure.description.contains("unknown request") && !failure.description.contains("is not installed") {
            let after = (try? ask("screens-back", timeout: 200)) ?? "the helper did not say whether AXe can read the screens again"
            throw Failure(description: "\(failure.description) [\(after); \(Failure.noPicture)]")
        }
    }

    /// Has AXe tap the simulator's screen at one exact point, in points. A tap by the test itself
    /// goes to an element; this one goes to a place, such as the gap beside a key.
    static func tap(_ point: CGPoint) throws {
        try ask(String(format: "tap %.2f %.2f", locale: Locale(identifier: "en_US_POSIX"),
                       Double(point.x), Double(point.y)))
    }

    /// Has AXe slide one finger across the simulator's screen in a straight line, in points,
    /// taking one second. The touch starts at `start`, which is what decides who gets it, and
    /// lifts at `end`. Returns when the finger has lifted.
    static func swipe(from start: CGPoint, to end: CGPoint) throws {
        try ask(String(format: "swipe %.2f %.2f %.2f %.2f", locale: Locale(identifier: "en_US_POSIX"),
                       Double(start.x), Double(start.y), Double(end.x), Double(end.y)))
    }

    /// Has AXe tap the simulator's screen with two fingers at once, one at each point, in points.
    static func twoFingerTap(_ first: CGPoint, _ second: CGPoint) throws {
        try ask(String(format: "two-finger-tap %.2f %.2f %.2f %.2f", locale: Locale(identifier: "en_US_POSIX"),
                       Double(first.x), Double(first.y), Double(second.x), Double(second.y)))
    }

    /// Puts `text` on the simulator's clipboard, in place of what it held. The helper hands it
    /// to `xcrun simctl pbcopy`, which runs on the Mac; the Mac's own clipboard is not touched.
    /// The text travels as base64, so it may hold line breaks and emoji; with the helper's 1000
    /// bytes to a line, it may be about 700 bytes long.
    static func setClipboard(_ text: String) throws {
        try ask("pbcopy " + Data(text.utf8).base64EncodedString())
    }

    /// The text on the simulator's clipboard, "" when it holds none, read by the helper with
    /// `xcrun simctl pbpaste`. A test that read the clipboard itself would have iOS ask "Allow
    /// Paste" over the test; this read raises no question.
    static func clipboard() throws -> String {
        let reply = try ask("pbpaste")
        guard let data = Data(base64Encoded: reply.trimmingCharacters(in: .whitespaces)) else {
            throw Failure(description: "the fold helper's answer to pbpaste is not base64: \(reply.prefix(200))")
        }
        return String(decoding: data, as: UTF8.self)
    }

    /// How the screen in use is turned, as `axe displays` names it ("rot0", "rot90", ...).
    static func orientation() throws -> String {
        let reply = try ask("displays", timeout: 240)
        guard let json = try? JSONSerialization.jsonObject(with: Data(reply.utf8)) as? [String: Any],
              let panel = json["activePanel"] as? [String: Any],
              let orientation = panel["currentOrientation"] as? String else {
            throw Failure(description: "axe displays named no orientation: \(reply.prefix(300))")
        }
        return orientation
    }

    /// Sends one line and waits for the helper's one-line answer. Returns what follows "ok". The
    /// wait is longer than the 70 s the helper gives AXe for one command.
    @discardableResult
    static func ask(_ line: String, timeout: TimeInterval = 90) throws -> String {
        let connection = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: .tcp)
        let lock = NSLock()
        let done = DispatchSemaphore(value: 0)
        var outcome: Result<String, Failure>?
        func finish(_ result: Result<String, Failure>) {
            lock.lock()
            defer { lock.unlock() }
            guard outcome == nil else { return }
            outcome = result
            done.signal()
        }
        let missing = "the fold helper is not running on the Mac (start PhoneSimTests/fold-helper.py --udid <UDID>)"

        var buffer = Data()
        func receive() {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { data, _, isComplete, error in
                if let data { buffer.append(data) }
                if let end = buffer.firstIndex(of: 0x0A) {
                    finish(.success(String(decoding: buffer[..<end], as: UTF8.self)))
                } else if isComplete || error != nil {
                    finish(.failure(Failure(description: "the fold helper closed the connection without an answer to \"\(line)\"")))
                } else {
                    receive()
                }
            }
        }
        connection.stateUpdateHandler = { state in
            switch state {
            case .ready:
                connection.send(content: Data((line + "\n").utf8), completion: .contentProcessed { _ in })
                receive()
            case .waiting(let error), .failed(let error):
                finish(.failure(Failure(description: "\(missing): \(error)")))
            default:
                break
            }
        }
        connection.start(queue: DispatchQueue(label: "simulator-check.fold-helper"))
        defer { connection.cancel() }
        guard done.wait(timeout: .now() + timeout) == .success else {
            throw Failure(description: "the fold helper did not answer \"\(line)\" within \(Int(timeout)) s")
        }
        lock.lock()
        let result = outcome
        lock.unlock()
        let reply = try result!.get()
        if reply == "ok" { return "" }
        if reply.hasPrefix("ok ") { return String(reply.dropFirst(3)) }
        throw Failure(description: "\(Failure.axeCouldNot) \"\(line)\": \(reply)")
    }
}

import Network
import XCTest
@testable import SidecarKit

final class WireTests: XCTestCase {
    private func roundTrip(_ message: Message, file: StaticString = #filePath, line: UInt = #line) throws {
        let framed = message.framed()
        let length = framed.prefix(4).reduce(0) { $0 << 8 | Int($1) }
        XCTAssertEqual(length, framed.count - 4, file: file, line: line)
        let body = framed.dropFirst(4)
        let decoded = try Message.decode(type: body[body.startIndex], payload: Data(body.dropFirst()))
        XCTAssertEqual(decoded, message, file: file, line: line)
    }

    func testRoundTripsEveryMessage() throws {
        let screen = ScreenInfo(deviceName: "Phone", widthPixels: 1878, heightPixels: 2670, scale: 3, maxRefreshRate: 120)
        try roundTrip(.hello(screen))
        try roundTrip(.screenChanged(screen))
        try roundTrip(.videoFormat(VideoFormat(sps: Data([0x67, 1, 2, 3]), pps: Data([0x68, 9]))))
        try roundTrip(.videoFrame(VideoFrame(captureTime: .max - 7, isKeyframe: true, data: Data(repeating: 0xAB, count: 1000))))
        try roundTrip(.pointer(PointerEvent(phase: .drag, button: .right, x: 0.25, y: 0.75)))
        try roundTrip(.scroll(ScrollEvent(dx: -3.5, dy: 12)))
        try roundTrip(.keyframeRequest)
        try roundTrip(.pointerPosition(PointerPosition(x: 0.25, y: 0.75)))
    }

    func testUnknownTypeIsIgnored() throws {
        XCTAssertNil(try Message.decode(type: 200, payload: Data([1, 2, 3])))
    }

    /// INV-1: the desktop list is a new message, code 11. It encodes as that code and decodes
    /// to the same value, with and without a current desktop.
    func testTheDesktopListIsCode11AndRoundTrips() throws {
        XCTAssertEqual(MessageType.desktops.rawValue, 11)
        let withCurrent = DesktopList(ids: [11, 12, 13, 14], current: 12)
        let withoutCurrent = DesktopList(ids: [11, 12, 13, 14])
        for list in [withCurrent, withoutCurrent, DesktopList(ids: [.max, 0], current: .max), DesktopList(ids: [])] {
            XCTAssertEqual(Message.desktops(list).encoded().0, .desktops, "\(list)")
            try roundTrip(.desktops(list))
        }

        // The payload is the JSON the design gives: {"ids":[11,12,13,14],"current":12}.
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: Message.desktops(withCurrent).encoded().1) as? [String: Any])
        XCTAssertEqual(sent["ids"] as? [Int], [11, 12, 13, 14])
        XCTAssertEqual(sent["current"] as? Int, 12)
        XCTAssertEqual(sent.count, 2)
        XCTAssertEqual(try Message.decode(type: 11, payload: Data(#"{"ids":[11,12,13,14],"current":12}"#.utf8)),
                       .desktops(withCurrent))
        // No current desktop: the field is left out, and a null reads the same.
        XCTAssertEqual(try Message.decode(type: 11, payload: Data(#"{"ids":[11,12,13,14]}"#.utf8)), .desktops(withoutCurrent))
        XCTAssertEqual(try Message.decode(type: 11, payload: Data(#"{"ids":[11,12,13,14],"current":null}"#.utf8)),
                       .desktops(withoutCurrent))
        // A later version may add optional fields: this one skips what it does not know.
        XCTAssertEqual(try Message.decode(type: 11, payload: Data(#"{"ids":[11,12,13,14],"current":12,"names":["Work"]}"#.utf8)),
                       .desktops(withCurrent))
    }

    /// Desktop N is `ids[N - 1]`, and the current desktop's number is its place in the list.
    func testTheCurrentDesktopsNumberCountsFromOne() {
        XCTAssertEqual(DesktopList(ids: [11, 12, 13, 14], current: 12).currentNumber, 2)
        XCTAssertEqual(DesktopList(ids: [11, 12, 13, 14], current: 11).currentNumber, 1)
        XCTAssertEqual(DesktopList(ids: [11, 12, 13, 14], current: 14).currentNumber, 4)
        XCTAssertNil(DesktopList(ids: [11, 12, 13, 14]).currentNumber)
        XCTAssertNil(DesktopList(ids: [11, 12, 13, 14], current: 99).currentNumber, "a current desktop that is not in the list")
        XCTAssertNil(DesktopList(ids: [], current: 1).currentNumber)
    }

    /// INV-1: bad JSON in a desktop list throws, as it does for hello.
    func testABadDesktopListThrows() {
        for bad in ["", "not json", "{}", #"{"ids":"four"}"#, #"{"ids":[1,-2]}"#, #"{"ids":[1,2],"current":"two"}"#] {
            XCTAssertThrowsError(try Message.decode(type: MessageType.desktops.rawValue, payload: Data(bad.utf8)), bad)
            XCTAssertThrowsError(try Message.decode(type: MessageType.hello.rawValue, payload: Data(bad.utf8)), bad)
        }
    }

    /// INV-1: the desktop request is a new message, code 12, the next free number. A request
    /// for id 13 encodes as that code with the payload `{"id":13}` and decodes to the same
    /// value.
    func testTheDesktopRequestIsCode12AndRoundTrips() throws {
        XCTAssertEqual(MessageType.desktopRequest.rawValue, 12)
        let request = DesktopRequest(id: 13)
        let (type, payload) = Message.desktopRequest(request).encoded()
        XCTAssertEqual(type, .desktopRequest)
        XCTAssertEqual(String(decoding: payload, as: UTF8.self), #"{"id":13}"#)
        XCTAssertEqual(Message.desktopRequest(request).framed()[4], 12)
        XCTAssertEqual(try Message.decode(type: 12, payload: Data(#"{"id":13}"#.utf8)), .desktopRequest(request))
        for id: UInt64 in [0, 13, 1 << 40, .max] { try roundTrip(.desktopRequest(DesktopRequest(id: id))) }
        // A later version may add optional fields: this one skips what it does not know.
        XCTAssertEqual(try Message.decode(type: 12, payload: Data(#"{"id":13,"screen":"phone"}"#.utf8)), .desktopRequest(request))
    }

    /// INV-1: bad JSON in a desktop request throws, as it does for hello.
    func testABadDesktopRequestThrows() {
        for bad in ["", "not json", "{}", "13", #"{"id":"thirteen"}"#, #"{"id":-13}"#, #"{"id":13.5}"#, #"{"id":null}"#, #"{"ids":[13]}"#] {
            XCTAssertThrowsError(try Message.decode(type: MessageType.desktopRequest.rawValue, payload: Data(bad.utf8)), bad)
            XCTAssertThrowsError(try Message.decode(type: MessageType.hello.rawValue, payload: Data(bad.utf8)), bad)
        }
    }

    /// E03-REQ-14, INV-1: the sound message is a new message, code 13, the next free number. It
    /// encodes as that code with the payload `[u64 captureTime][pcm]` and decodes to the same
    /// value, for several capture times and lengths of sound.
    func testTheSoundMessageIsCode13AndRoundTrips() throws {
        XCTAssertEqual(MessageType.sound.rawValue, 13)
        // 20 ms of sound, as the Mac sends it: 960 moments of 4 bytes.
        let twentyMilliseconds = Data((0..<3840).map { UInt8(truncatingIfNeeded: $0 &* 31) })
        let frames = [
            SoundFrame(captureTime: 0, pcm: Data()),
            SoundFrame(captureTime: 1, pcm: Data([0x34, 0x12, 0xCC, 0xED])),
            SoundFrame(captureTime: 123_456_789_012_345, pcm: twentyMilliseconds),
            SoundFrame(captureTime: .max - 7, pcm: Data(repeating: 0x80, count: 4 * 48_000)),
            // Bytes that are no whole moment are carried as they are.
            SoundFrame(captureTime: 42, pcm: Data([1, 2, 3, 4, 5])),
        ]
        for frame in frames {
            XCTAssertEqual(Message.sound(frame).encoded().0, .sound, "\(frame.captureTime)")
            XCTAssertEqual(Message.sound(frame).framed()[4], 13, "the type byte")
            try roundTrip(.sound(frame))
        }

        // The payload: the capture time as 8 bytes, most significant first, then the sound.
        let payload = Message.sound(frames[1]).encoded().1
        XCTAssertEqual(Array(payload), [0, 0, 0, 0, 0, 0, 0, 1, 0x34, 0x12, 0xCC, 0xED])
        XCTAssertEqual(try Message.decode(type: 13, payload: Data([0, 0, 0, 0, 0, 0, 1, 0, 9, 8, 7, 6])),
                       .sound(SoundFrame(captureTime: 256, pcm: Data([9, 8, 7, 6]))))

        // The format is fixed: 48 kHz, two channels, 4 bytes a moment.
        XCTAssertEqual(SoundFrame.sampleRate, 48_000)
        XCTAssertEqual(SoundFrame.channels, 2)
        XCTAssertEqual(frames[2].sampleCount, 960)
        XCTAssertEqual(frames[2].duration, 0.020, accuracy: 1e-12)
        XCTAssertEqual(frames[4].sampleCount, 1, "bytes left over are not a moment of sound")
    }

    /// A sound message too short to hold its capture time is refused as truncated.
    func testASoundMessageShorterThanItsCaptureTimeThrows() {
        for length in 0..<8 {
            XCTAssertThrowsError(try Message.decode(type: MessageType.sound.rawValue, payload: Data(count: length)),
                                 "\(length) bytes") {
                XCTAssertEqual($0 as? WireError, .truncated, "\(length) bytes")
            }
        }
        XCTAssertEqual(try Message.decode(type: MessageType.sound.rawValue, payload: Data(count: 8)),
                       .sound(SoundFrame(captureTime: 0, pcm: Data())))
    }

    /// E03-REQ-11: a build from before this message reads a stream of picture, sound and input
    /// messages. It does not know code 13, so `Message.decode` gives it nil for each sound
    /// message and it goes on with the next one: every picture and input message comes out, in
    /// order, and nothing else does.
    func testABuildWithoutSoundReadsPastSoundMessages() throws {
        let sound = Message.sound(SoundFrame(captureTime: 5_000_000, pcm: Data(repeating: 7, count: 3840)))
        let others: [Message] = [
            .videoFormat(VideoFormat(sps: Data([0x67, 1, 2, 3]), pps: Data([0x68, 9]))),
            .videoFrame(VideoFrame(captureTime: 1_000_000, isKeyframe: true, data: Data(repeating: 0xAB, count: 500))),
            .pointer(PointerEvent(phase: .down, x: 0.25, y: 0.75)),
            .videoFrame(VideoFrame(captureTime: 2_000_000, isKeyframe: false, data: Data([1, 2, 3]))),
            .key(KeyEvent(keyCode: 4, isDown: true, modifiers: .command)),
            .scroll(ScrollEvent(dx: -3.5, dy: 12)),
            .relativePointer(RelativePointerEvent(kind: .move, dx: 4, dy: -2)),
            .videoFrame(VideoFrame(captureTime: 3_000_000, isKeyframe: false, data: Data())),
            .desktops(DesktopList(ids: [11, 12], current: 12)),
        ]
        // A sound message before, between and after the others, two in a row once, and one
        // with no sound in it.
        var stream = Data()
        stream.append(sound.framed())
        for (index, message) in others.enumerated() {
            stream.append(message.framed())
            stream.append(sound.framed())
            if index == 3 { stream.append(Message.sound(SoundFrame(captureTime: 0, pcm: Data())).framed()) }
        }

        // The older build's reader: the frame's length, its type, then `Message.decode`, which
        // in that build knows the codes up to 12.
        var read: [Message] = []
        var skipped = 0
        var rest = stream[...]
        while !rest.isEmpty {
            XCTAssertGreaterThanOrEqual(rest.count, 5, "the stream ends inside a message")
            let length = rest.prefix(4).reduce(0) { $0 << 8 | Int($1) }
            let body = rest.dropFirst(4).prefix(length)
            XCTAssertEqual(body.count, length, "the stream ends inside a message")
            rest = rest.dropFirst(4 + length)
            let type = body[body.startIndex]
            if let message = type <= 12 ? try Message.decode(type: type, payload: Data(body.dropFirst())) : nil {
                read.append(message)
            } else {
                skipped += 1
            }
        }
        XCTAssertEqual(read, others)
        XCTAssertEqual(skipped, others.count + 2, "the sound messages")
    }

    /// INV-1 and INV-2: adding codes 11 to 27 left codes 1 to 10 as they were, each message
    /// still encodes under its own code, the next code is still unknown, and the format
    /// version is still 1: both apps skip a code they do not know, so no version raise is
    /// needed.
    func testCodes1To10AreUnchangedAndTheVersionIsStill1() throws {
        let codes: [(MessageType, UInt8)] = [
            (.hello, 1), (.screenChanged, 2), (.videoFormat, 3), (.videoFrame, 4), (.pointer, 5), (.scroll, 6),
            (.keyframeRequest, 7), (.key, 8), (.relativePointer, 9), (.refused, 10), (.desktops, 11),
            (.desktopRequest, 12), (.sound, 13), (.displayChoice, 14), (.displayChoiceRequest, 15),
            (.displayPicturesRequest, 16), (.displayPicture, 17), (.displayLayout, 18), (.pointerPosition, 19),
            (.appListRequest, 20), (.appList, 21), (.appIcon, 22), (.appOpenRequest, 23), (.appOpenResult, 24),
            (.dictatedText, 25), (.copyRequest, 26), (.clipboardText, 27),
        ]
        for (type, code) in codes { XCTAssertEqual(type.rawValue, code, "\(type)") }
        let screen = ScreenInfo(deviceName: "Phone", widthPixels: 1878, heightPixels: 2670, scale: 3, maxRefreshRate: 120)
        let messages: [(Message, MessageType)] = [
            (.hello(screen), .hello), (.screenChanged(screen), .screenChanged),
            (.videoFormat(VideoFormat(sps: Data([1]), pps: Data([2]))), .videoFormat),
            (.videoFrame(VideoFrame(captureTime: 1, isKeyframe: false, data: Data([3]))), .videoFrame),
            (.pointer(PointerEvent(phase: .down, x: 0.5, y: 0.5)), .pointer), (.scroll(ScrollEvent(dx: 1, dy: 2)), .scroll),
            (.keyframeRequest, .keyframeRequest), (.key(KeyEvent(keyCode: 4, isDown: true)), .key),
            (.relativePointer(RelativePointerEvent(kind: .move, dx: 1, dy: 2)), .relativePointer),
            (.refused(Refusal(hostName: "Mac")), .refused),
            (.desktops(DesktopList(ids: [11, 12], current: 12)), .desktops),
            (.sound(SoundFrame(captureTime: 1, pcm: Data([1, 2, 3, 4]))), .sound),
            (.displayChoice(DisplayChoiceReport(choice: .builtIn)), .displayChoice),
            (.displayChoiceRequest(DisplayChoiceRequest(choice: .external)), .displayChoiceRequest),
            (.displayPicturesRequest(DisplayPicturesRequest(on: true)), .displayPicturesRequest),
            (.displayPicture(DisplayPicture(which: .external, jpeg: Data([0xFF, 0xD8, 0xFF, 0xD9]))), .displayPicture),
            (.displayLayout(DisplayLayoutReport(choice: .all, screens: [.init(id: 1, x: 0, y: 0.25, width: 1, height: 0.5)])), .displayLayout),
            (.pointerPosition(PointerPosition(x: 0.25, y: 0.75)), .pointerPosition),
            (.appListRequest, .appListRequest),
            (.appList(AppList(hostName: "Mac", apps: [MacApp(id: "/Applications/Safari.app", name: "Safari")])), .appList),
            (.appIcon(AppIcon(id: "/Applications/Safari.app", png: Data([0x89, 0x50, 0x4E, 0x47]))), .appIcon),
            (.appOpenRequest(AppOpenRequest(id: "/Applications/Safari.app")), .appOpenRequest),
            (.appOpenResult(AppOpenResult(id: "/Applications/Safari.app", opened: true)), .appOpenResult),
            (.dictatedText(DictatedText(text: "Hello there.")), .dictatedText),
            (.copyRequest, .copyRequest),
            (.clipboardText(ClipboardText(text: "Bring the quarterly numbers")), .clipboardText),
        ]
        for (message, type) in messages {
            XCTAssertEqual(message.encoded().0, type, "\(message)")
            try roundTrip(message)
        }
        XCTAssertNil(try Message.decode(type: 28, payload: Data(#"{"id":1}"#.utf8)), "code 28 is not a message yet")
        XCTAssertNil(try Message.decode(type: 0, payload: Data()))
        XCTAssertEqual(Wire.protocolVersion, 1)
    }

    // MARK: - The Displays sheet's messages, codes 14 to 17

    /// E04-REQ-14, INV-1: the Mac's current choice is a new message, code 14, the next free
    /// number. Built-in Display encodes as that code with the payload `{"choice":"builtIn"}`
    /// and decodes to the same value; so does each other choice.
    func testTheDisplayChoiceIsCode14AndRoundTrips() throws {
        XCTAssertEqual(MessageType.displayChoice.rawValue, 14)
        let report = DisplayChoiceReport(choice: .builtIn)
        let (type, payload) = Message.displayChoice(report).encoded()
        XCTAssertEqual(type, .displayChoice)
        XCTAssertEqual(String(decoding: payload, as: UTF8.self), #"{"choice":"builtIn"}"#)
        XCTAssertEqual(Message.displayChoice(report).framed()[4], 14, "the type byte")
        XCTAssertEqual(try Message.decode(type: 14, payload: Data(#"{"choice":"builtIn"}"#.utf8)), .displayChoice(report))
        XCTAssertEqual(try Message.decode(type: 14, payload: Data(#"{"choice":"external"}"#.utf8)),
                       .displayChoice(DisplayChoiceReport(choice: .external)))
        XCTAssertEqual(try Message.decode(type: 14, payload: Data(#"{"choice":"all"}"#.utf8)),
                       .displayChoice(DisplayChoiceReport(choice: .all)))
        for choice in DisplayChoice.allCases { try roundTrip(.displayChoice(DisplayChoiceReport(choice: choice))) }
        // A later version may add optional fields: this one skips what it does not know.
        XCTAssertEqual(try Message.decode(type: 14, payload: Data(#"{"choice":"builtIn","screens":3}"#.utf8)), .displayChoice(report))
    }

    /// E04-REQ-05, INV-1: the phone's pick is a new message, code 15. External Display encodes
    /// as that code with the payload `{"choice":"external"}` and decodes to the same value.
    func testTheDisplayChoiceRequestIsCode15AndRoundTrips() throws {
        XCTAssertEqual(MessageType.displayChoiceRequest.rawValue, 15)
        let request = DisplayChoiceRequest(choice: .external)
        let (type, payload) = Message.displayChoiceRequest(request).encoded()
        XCTAssertEqual(type, .displayChoiceRequest)
        XCTAssertEqual(String(decoding: payload, as: UTF8.self), #"{"choice":"external"}"#)
        XCTAssertEqual(Message.displayChoiceRequest(request).framed()[4], 15, "the type byte")
        XCTAssertEqual(try Message.decode(type: 15, payload: Data(#"{"choice":"external"}"#.utf8)), .displayChoiceRequest(request))
        for choice in DisplayChoice.allCases { try roundTrip(.displayChoiceRequest(DisplayChoiceRequest(choice: choice))) }
        XCTAssertEqual(try Message.decode(type: 15, payload: Data(#"{"choice":"external","from":"sheet"}"#.utf8)),
                       .displayChoiceRequest(request))
        // The same words under the other code are the other message.
        XCTAssertNotEqual(try Message.decode(type: 14, payload: payload), .displayChoiceRequest(request))
    }

    /// E04-REQ-03, INV-1: the request to start or stop the sheet's pictures is a new message,
    /// code 16, with the payload `{"on":true}` or `{"on":false}`.
    func testTheDisplayPicturesRequestIsCode16AndRoundTrips() throws {
        XCTAssertEqual(MessageType.displayPicturesRequest.rawValue, 16)
        for (on, words) in [(true, #"{"on":true}"#), (false, #"{"on":false}"#)] {
            let request = DisplayPicturesRequest(on: on)
            let (type, payload) = Message.displayPicturesRequest(request).encoded()
            XCTAssertEqual(type, .displayPicturesRequest)
            XCTAssertEqual(String(decoding: payload, as: UTF8.self), words)
            XCTAssertEqual(Message.displayPicturesRequest(request).framed()[4], 16, "the type byte")
            XCTAssertEqual(try Message.decode(type: 16, payload: Data(words.utf8)), .displayPicturesRequest(request))
            try roundTrip(.displayPicturesRequest(request))
        }
        XCTAssertEqual(try Message.decode(type: 16, payload: Data(#"{"on":true,"every":2}"#.utf8)),
                       .displayPicturesRequest(DisplayPicturesRequest(on: true)))
    }

    /// E04-REQ-03, INV-1: a sheet picture is a new message, code 17, with the payload
    /// `[u8 which][JPEG bytes]`: which is 0 for All Displays, 1 for Built-in Display and 2 for
    /// External Display. The picture's bytes are carried as they are, whatever they hold.
    func testTheDisplayPictureIsCode17AndRoundTrips() throws {
        XCTAssertEqual(MessageType.displayPicture.rawValue, 17)
        XCTAssertEqual(DisplayChoice.allCases.map(\.pictureCode), [0, 1, 2])
        XCTAssertEqual(DisplayPicture.longestSide, 480)
        let jpeg = Data([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0xFF, 0xD9])
        let pictures = [
            DisplayPicture(which: .all, jpeg: jpeg),
            DisplayPicture(which: .builtIn, jpeg: jpeg),
            DisplayPicture(which: .external, jpeg: jpeg),
            DisplayPicture(which: .builtIn, jpeg: Data()),
            DisplayPicture(which: .external, jpeg: Data((0..<40_000).map { UInt8(truncatingIfNeeded: $0 &* 7) })),
        ]
        for picture in pictures {
            XCTAssertEqual(Message.displayPicture(picture).encoded().0, .displayPicture, "\(picture.which)")
            XCTAssertEqual(Message.displayPicture(picture).framed()[4], 17, "the type byte")
            try roundTrip(.displayPicture(picture))
        }
        // The payload: one byte for the choice, then the picture.
        XCTAssertEqual(Array(Message.displayPicture(pictures[1]).encoded().1), [1] + Array(jpeg))
        XCTAssertEqual(Array(Message.displayPicture(pictures[2]).encoded().1), [2] + Array(jpeg))
        XCTAssertEqual(Array(Message.displayPicture(pictures[3]).encoded().1), [1])
        XCTAssertEqual(try Message.decode(type: 17, payload: Data([0, 9, 8, 7])),
                       .displayPicture(DisplayPicture(which: .all, jpeg: Data([9, 8, 7]))))
        XCTAssertEqual(try Message.decode(type: 17, payload: Data([2])),
                       .displayPicture(DisplayPicture(which: .external, jpeg: Data())))
    }

    /// INV-1: a malformed payload in any of the four throws, as bad JSON does for hello and a
    /// short payload does for sound. A choice with no name here is refused, not guessed at.
    func testABadDisplayMessageThrows() {
        let badChoices = ["", "not json", "{}", #""builtIn""#, #"{"choice":"sideways"}"#, #"{"choice":"BuiltIn"}"#,
                          #"{"choice":1}"#, #"{"choice":null}"#, #"{"choices":["builtIn"]}"#]
        for bad in badChoices {
            XCTAssertThrowsError(try Message.decode(type: MessageType.displayChoice.rawValue, payload: Data(bad.utf8)), bad)
            XCTAssertThrowsError(try Message.decode(type: MessageType.displayChoiceRequest.rawValue, payload: Data(bad.utf8)), bad)
            XCTAssertThrowsError(try Message.decode(type: MessageType.hello.rawValue, payload: Data(bad.utf8)), bad)
        }
        for bad in ["", "not json", "{}", "true", #"{"on":"yes"}"#, #"{"on":1}"#, #"{"on":null}"#, #"{"off":true}"#] {
            XCTAssertThrowsError(try Message.decode(type: MessageType.displayPicturesRequest.rawValue, payload: Data(bad.utf8)), bad)
        }
        // A picture with no byte to say which choice it is for, and one for a choice with no number.
        XCTAssertThrowsError(try Message.decode(type: MessageType.displayPicture.rawValue, payload: Data())) {
            XCTAssertEqual($0 as? WireError, .truncated)
        }
        for which: UInt8 in [3, 4, 0x7F, 0xFF] {
            XCTAssertThrowsError(try Message.decode(type: MessageType.displayPicture.rawValue, payload: Data([which, 0xFF, 0xD8])),
                                 "which \(which)") {
                XCTAssertEqual($0 as? WireError, .badValue, "which \(which)")
            }
        }
    }

    /// INV-1, INV-2: a build from before these messages reads a stream that holds them among
    /// picture, sound, desktop and input messages. It does not know codes 14 to 17, so
    /// `Message.decode` gives it nil for each and it goes on with the next one: every other
    /// message comes out, in order, and nothing else does. So a mismatched pair connects, with
    /// the sheet unmarked and its pictures empty.
    func testABuildWithoutTheDisplayMessagesReadsPastThem() throws {
        let new: [Message] = [
            .displayChoice(DisplayChoiceReport(choice: .builtIn)),
            .displayChoiceRequest(DisplayChoiceRequest(choice: .external)),
            .displayPicturesRequest(DisplayPicturesRequest(on: true)),
            .displayPicture(DisplayPicture(which: .builtIn, jpeg: Data(repeating: 0xD8, count: 20_000))),
            .displayPicture(DisplayPicture(which: .external, jpeg: Data())),
            .displayPicturesRequest(DisplayPicturesRequest(on: false)),
        ]
        let others: [Message] = [
            .videoFormat(VideoFormat(sps: Data([0x67, 1, 2, 3]), pps: Data([0x68, 9]))),
            .videoFrame(VideoFrame(captureTime: 1_000_000, isKeyframe: true, data: Data(repeating: 0xAB, count: 500))),
            .pointer(PointerEvent(phase: .down, x: 0.25, y: 0.75)),
            .sound(SoundFrame(captureTime: 5_000_000, pcm: Data(repeating: 7, count: 3840))),
            .key(KeyEvent(keyCode: 4, isDown: true, modifiers: .command)),
            .desktops(DesktopList(ids: [11, 12], current: 12)),
            .desktopRequest(DesktopRequest(id: 12)),
            .videoFrame(VideoFrame(captureTime: 3_000_000, isKeyframe: false, data: Data())),
        ]
        // A new message before, between and after the others, each kind in turn, and all six
        // in a row once.
        var stream = Data()
        var newSent = 0
        stream.append(new[0].framed()); newSent += 1
        for (index, message) in others.enumerated() {
            stream.append(message.framed())
            stream.append(new[(index + 1) % new.count].framed()); newSent += 1
            if index == 3 { for extra in new { stream.append(extra.framed()); newSent += 1 } }
        }

        // The older build's reader: the frame's length, its type, then `Message.decode`, which
        // in that build knows the codes up to 13.
        var read: [Message] = []
        var skipped = 0
        var rest = stream[...]
        while !rest.isEmpty {
            XCTAssertGreaterThanOrEqual(rest.count, 5, "the stream ends inside a message")
            let length = rest.prefix(4).reduce(0) { $0 << 8 | Int($1) }
            let body = rest.dropFirst(4).prefix(length)
            XCTAssertEqual(body.count, length, "the stream ends inside a message")
            rest = rest.dropFirst(4 + length)
            let type = body[body.startIndex]
            if let message = type <= 13 ? try Message.decode(type: type, payload: Data(body.dropFirst())) : nil {
                read.append(message)
            } else {
                XCTAssertTrue((14...17).contains(type), "skipped a message of code \(type)")
                skipped += 1
            }
        }
        XCTAssertEqual(read, others)
        XCTAssertEqual(skipped, newSent, "the Displays sheet's messages")
    }

    // MARK: - The screen layout of All Displays, code 18

    /// The message of the plan's example: All Displays with two screens, the Mac's main screen
    /// on the left and the phone's own on the right, a little lower and shorter.
    private var twoScreenLayout: DisplayLayoutReport {
        DisplayLayoutReport(choice: .all, screens: [
            DisplayLayoutReport.Screen(id: 1, x: 0, y: 0.18, width: 0.59, height: 0.64),
            DisplayLayoutReport.Screen(id: 7, x: 0.59, y: 0.24, width: 0.41, height: 0.5),
        ])
    }
    private let twoScreenWords = #"{"choice":"all","screens":[{"id":1,"x":0,"y":0.18,"width":0.59,"height":0.64},{"id":7,"x":0.59,"y":0.24,"width":0.41,"height":0.5}]}"#

    /// INV-1, E04-REQ-09, -12: the screen layout is a new message, code 18, the next free
    /// number. All Displays with two screens encodes as that code and decodes back unchanged,
    /// and its payload is the JSON the design gives.
    func testTheDisplayLayoutIsCode18AndRoundTrips() throws {
        XCTAssertEqual(MessageType.displayLayout.rawValue, 18)
        let report = twoScreenLayout
        let (type, payload) = Message.displayLayout(report).encoded()
        XCTAssertEqual(type, .displayLayout)
        XCTAssertEqual(Message.displayLayout(report).framed()[4], 18, "the type byte")
        try roundTrip(.displayLayout(report))
        XCTAssertEqual(try Message.decode(type: 18, payload: payload), .displayLayout(report))
        XCTAssertEqual(try Message.decode(type: 18, payload: Data(twoScreenWords.utf8)), .displayLayout(report))

        // The same fields with the same values, whatever order this build writes them in.
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: payload) as? [String: Any])
        XCTAssertEqual(Set(sent.keys), ["choice", "screens"])
        XCTAssertEqual(sent["choice"] as? String, "all")
        let screens = try XCTUnwrap(sent["screens"] as? [[String: Any]])
        XCTAssertEqual(screens.count, 2)
        XCTAssertEqual(screens.map { Set($0.keys) }, Array(repeating: ["id", "x", "y", "width", "height"], count: 2))
        XCTAssertEqual(screens.map { $0["id"] as? Int }, [1, 7])
        XCTAssertEqual(screens.compactMap { $0["x"] as? Double }, [0, 0.59])
        XCTAssertEqual(screens.compactMap { $0["y"] as? Double }, [0.18, 0.24])
        XCTAssertEqual(screens.compactMap { $0["width"] as? Double }, [0.59, 0.41])
        XCTAssertEqual(screens.compactMap { $0["height"] as? Double }, [0.64, 0.5])

        // One screen, many, none, the largest screen number, shares that are no round numbers.
        let others = [
            DisplayLayoutReport(choice: .all, screens: []),
            DisplayLayoutReport(choice: .all, screens: [.init(id: .max, x: 0, y: 0, width: 1, height: 1)]),
            DisplayLayoutReport(choice: .all, screens: (0..<6).map {
                .init(id: UInt32($0), x: Double($0) / 7, y: 1.0 / 3, width: 1.0 / 7, height: 0.1 + Double($0) / 13)
            }),
            DisplayLayoutReport(choice: .external, screens: [.init(id: 3, x: 0.125, y: 0.25, width: 0.5, height: 0.5)]),
        ]
        for other in others {
            XCTAssertEqual(Message.displayLayout(other).encoded().0, .displayLayout)
            try roundTrip(.displayLayout(other))
        }
        // A later version may add optional fields: this one skips what it does not know.
        XCTAssertEqual(try Message.decode(type: 18, payload: Data(#"{"choice":"all","screens":[{"id":1,"x":0,"y":0.18,"width":0.59,"height":0.64,"name":"Built-in"}],"scale":2}"#.utf8)),
                       .displayLayout(DisplayLayoutReport(choice: .all, screens: [report.screens[0]])))
        // The same words under another code are another message, or none.
        XCTAssertNotEqual(try Message.decode(type: 14, payload: payload), .displayLayout(report))
    }

    /// INV-1: a malformed screen layout throws, as bad JSON does for hello: no JSON, a field
    /// missing, a choice with no name here, a screen number that is none, a share that is no
    /// number.
    func testABadDisplayLayoutThrows() {
        let bad = [
            "", "not json", "{}", "[]", #"{"choice":"all"}"#, #"{"screens":[]}"#, #"{"choice":"sideways","screens":[]}"#,
            #"{"choice":"all","screens":{}}"#, #"{"choice":"all","screens":[1,2]}"#, #"{"choice":"all","screens":null}"#,
            #"{"choice":"all","screens":[{"id":1,"x":0,"y":0.18,"width":0.59}]}"#,
            #"{"choice":"all","screens":[{"x":0,"y":0.18,"width":0.59,"height":0.64}]}"#,
            #"{"choice":"all","screens":[{"id":-1,"x":0,"y":0.18,"width":0.59,"height":0.64}]}"#,
            #"{"choice":"all","screens":[{"id":1.5,"x":0,"y":0.18,"width":0.59,"height":0.64}]}"#,
            #"{"choice":"all","screens":[{"id":4294967296,"x":0,"y":0.18,"width":0.59,"height":0.64}]}"#,
            #"{"choice":"all","screens":[{"id":1,"x":"left","y":0.18,"width":0.59,"height":0.64}]}"#,
            #"{"choice":"all","screens":[{"id":1,"x":0,"y":null,"width":0.59,"height":0.64}]}"#,
        ]
        for words in bad {
            XCTAssertThrowsError(try Message.decode(type: MessageType.displayLayout.rawValue, payload: Data(words.utf8)), words)
        }
    }

    /// INV-1, INV-2: a build from before this message reads a stream that holds it among
    /// picture, sound, input and Displays-sheet messages. It does not know code 18, so
    /// `Message.decode` gives it nil for each and it goes on with the next one: every other
    /// message comes out, in order, and nothing else does. So a mismatched pair connects.
    func testABuildWithoutTheDisplayLayoutReadsPastIt() throws {
        let layout = Message.displayLayout(twoScreenLayout)
        let others: [Message] = [
            .videoFormat(VideoFormat(sps: Data([0x67, 1, 2, 3]), pps: Data([0x68, 9]))),
            .displayChoice(DisplayChoiceReport(choice: .all)),
            .videoFrame(VideoFrame(captureTime: 1_000_000, isKeyframe: true, data: Data(repeating: 0xAB, count: 500))),
            .pointer(PointerEvent(phase: .down, x: 0.25, y: 0.75)),
            .sound(SoundFrame(captureTime: 5_000_000, pcm: Data(repeating: 7, count: 3840))),
            .displayPicture(DisplayPicture(which: .all, jpeg: Data(repeating: 0xD8, count: 2000))),
            .desktops(DesktopList(ids: [11, 12], current: 12)),
            .videoFrame(VideoFrame(captureTime: 3_000_000, isKeyframe: false, data: Data())),
        ]
        // A layout before, between and after the others, two in a row once, and one with no
        // screens in it.
        var stream = Data()
        stream.append(layout.framed())
        for (index, message) in others.enumerated() {
            stream.append(message.framed())
            stream.append(layout.framed())
            if index == 3 { stream.append(Message.displayLayout(DisplayLayoutReport(choice: .all, screens: [])).framed()) }
        }

        // The older build's reader: the frame's length, its type, then `Message.decode`, which
        // in that build knows the codes up to 17.
        var read: [Message] = []
        var skipped = 0
        var rest = stream[...]
        while !rest.isEmpty {
            XCTAssertGreaterThanOrEqual(rest.count, 5, "the stream ends inside a message")
            let length = rest.prefix(4).reduce(0) { $0 << 8 | Int($1) }
            let body = rest.dropFirst(4).prefix(length)
            XCTAssertEqual(body.count, length, "the stream ends inside a message")
            rest = rest.dropFirst(4 + length)
            let type = body[body.startIndex]
            if let message = type <= 17 ? try Message.decode(type: type, payload: Data(body.dropFirst())) : nil {
                read.append(message)
            } else {
                XCTAssertEqual(type, 18, "skipped a message of code \(type)")
                skipped += 1
            }
        }
        XCTAssertEqual(read, others)
        XCTAssertEqual(skipped, others.count + 2, "the screen layouts")
    }

    // MARK: - The Mac's pointer position, code 19

    /// E05-REQ-13, INV-1: the pointer position is a new message, code 19, the next free number.
    /// (0.25, 0.75) encodes as that code with the two numbers as 4 bytes each, `3E800000
    /// 3F400000`, and decodes to the same value. So does a pointer that is off the picture,
    /// (−0.1, 1.1): numbers below 0 and above 1 arrive as they were sent.
    func testThePointerPositionIsCode19AndRoundTrips() throws {
        XCTAssertEqual(MessageType.pointerPosition.rawValue, 19)
        let inside = PointerPosition(x: 0.25, y: 0.75)
        let (type, payload) = Message.pointerPosition(inside).encoded()
        XCTAssertEqual(type, .pointerPosition)
        XCTAssertEqual(Array(payload), [0x3E, 0x80, 0, 0, 0x3F, 0x40, 0, 0])
        // On the wire: the length, the code, then the two numbers. 13 bytes.
        XCTAssertEqual(Array(Message.pointerPosition(inside).framed()), [0, 0, 0, 9, 19, 0x3E, 0x80, 0, 0, 0x3F, 0x40, 0, 0])
        XCTAssertEqual(try Message.decode(type: 19, payload: Data([0x3E, 0x80, 0, 0, 0x3F, 0x40, 0, 0])), .pointerPosition(inside))
        try roundTrip(.pointerPosition(inside))

        // Off the picture on the left and below it: not moved to the nearest edge.
        let outside = PointerPosition(x: -0.1, y: 1.1)
        guard case .pointerPosition(let back)? = try Message.decode(type: 19, payload: Message.pointerPosition(outside).encoded().1) else {
            return XCTFail("a pointer off the picture did not decode as a pointer position")
        }
        XCTAssertEqual(back.x, -0.1)
        XCTAssertEqual(back.y, 1.1)
        XCTAssertEqual(back, outside)

        // The corners, the edges, far off the picture, and numbers that are no round ones.
        let others: [(Float, Float)] = [(0, 0), (1, 1), (0, 1), (0.5, 0.5), (1.0 / 3, 2.0 / 3), (-3.5, 12), (1e30, -1e30)]
        for (x, y) in others {
            XCTAssertEqual(Message.pointerPosition(PointerPosition(x: x, y: y)).encoded().0, .pointerPosition)
            try roundTrip(.pointerPosition(PointerPosition(x: x, y: y)))
        }
        // The same bytes under the touch's code are another message, or none.
        XCTAssertNotEqual(try? Message.decode(type: MessageType.scroll.rawValue, payload: payload), .pointerPosition(inside))
    }

    /// E05-REQ-13: which positions are in the picture. Both numbers 0…1 with the edges
    /// included; `place` is the same two numbers, and nil for a pointer that is off the picture.
    func testAPointerPositionIsInThePictureFrom0To1WithTheEdges() {
        for (x, y): (Float, Float) in [(0, 0), (1, 1), (0, 1), (1, 0), (0.25, 0.75), (0.5, 0.5)] {
            let position = PointerPosition(x: x, y: y)
            XCTAssertTrue(position.isInPicture, "\(x), \(y)")
            XCTAssertEqual(position.place, CGPoint(x: CGFloat(x), y: CGFloat(y)), "\(x), \(y)")
        }
        for (x, y): (Float, Float) in [(-0.1, 0.5), (1.1, 0.5), (0.5, -0.2), (0.5, 1.3), (-0.0001, 0), (1, 1.0001), (2, 2),
                                       (.nan, 0.5), (0.5, .infinity)] {
            let position = PointerPosition(x: x, y: y)
            XCTAssertFalse(position.isInPicture, "\(x), \(y)")
            XCTAssertNil(position.place, "\(x), \(y)")
        }
    }

    /// E05-REQ-13: a pointer position shorter than its two numbers is refused as truncated,
    /// and one that carries NaN or infinity as a bad value, so the phone never places its view
    /// by a number that is none.
    func testABadPointerPositionThrows() {
        for length in 0..<8 {
            XCTAssertThrowsError(try Message.decode(type: MessageType.pointerPosition.rawValue, payload: Data(count: length)),
                                 "\(length) bytes") {
                XCTAssertEqual($0 as? WireError, .truncated, "\(length) bytes")
            }
        }
        XCTAssertEqual(try Message.decode(type: MessageType.pointerPosition.rawValue, payload: Data(count: 8)),
                       .pointerPosition(PointerPosition(x: 0, y: 0)))
        for bad: Float in [.nan, .infinity, -.infinity] {
            for position in [PointerPosition(x: bad, y: 0.5), PointerPosition(x: 0.5, y: bad)] {
                let (type, payload) = Message.pointerPosition(position).encoded()
                XCTAssertThrowsError(try Message.decode(type: type.rawValue, payload: payload), "\(position)") {
                    XCTAssertEqual($0 as? WireError, .badValue, "\(position)")
                }
            }
        }
    }

    /// INV-1, INV-2: a build from before this message reads a stream that holds it among a
    /// picture's format, a picture, sound and a desktop list. It does not know code 19, so
    /// `Message.decode` gives it nil for each and it goes on with the next one: every other
    /// message comes out, in order, and nothing else does. So an older phone paired with a
    /// newer Mac shows the picture and zooms as before, without following the pointer.
    func testABuildWithoutThePointerPositionReadsPastIt() throws {
        let position = Message.pointerPosition(PointerPosition(x: 0.25, y: 0.75))
        let others: [Message] = [
            .videoFormat(VideoFormat(sps: Data([0x67, 1, 2, 3]), pps: Data([0x68, 9]))),
            .videoFrame(VideoFrame(captureTime: 1_000_000, isKeyframe: true, data: Data(repeating: 0xAB, count: 500))),
            .sound(SoundFrame(captureTime: 5_000_000, pcm: Data(repeating: 7, count: 3840))),
            .desktops(DesktopList(ids: [11, 12], current: 12)),
            .displayLayout(twoScreenLayout),
            .videoFrame(VideoFrame(captureTime: 3_000_000, isKeyframe: false, data: Data([1, 2, 3]))),
        ]
        // A position before, between and after the others, two in a row once, and one that is
        // off the picture.
        var stream = Data()
        stream.append(position.framed())
        for (index, message) in others.enumerated() {
            stream.append(message.framed())
            stream.append(position.framed())
            if index == 1 { stream.append(Message.pointerPosition(PointerPosition(x: -0.1, y: 1.1)).framed()) }
        }

        // The older build's reader: the frame's length, its type, then `Message.decode`, which
        // in that build knows the codes up to 18.
        var read: [Message] = []
        var skipped = 0
        var rest = stream[...]
        while !rest.isEmpty {
            XCTAssertGreaterThanOrEqual(rest.count, 5, "the stream ends inside a message")
            let length = rest.prefix(4).reduce(0) { $0 << 8 | Int($1) }
            let body = rest.dropFirst(4).prefix(length)
            XCTAssertEqual(body.count, length, "the stream ends inside a message")
            rest = rest.dropFirst(4 + length)
            let type = body[body.startIndex]
            if let message = type <= 18 ? try Message.decode(type: type, payload: Data(body.dropFirst())) : nil {
                read.append(message)
            } else {
                XCTAssertEqual(type, 19, "skipped a message of code \(type)")
                skipped += 1
            }
        }
        XCTAssertEqual(read, others)
        XCTAssertEqual(skipped, others.count + 2, "the pointer positions")
        // The picture right after a pointer position came out whole.
        XCTAssertEqual(read[1], others[1])
    }

    /// INV-1: adding code 18 left codes 14 to 17 as they were. The picture message is compared
    /// with its bytes written out by hand, length and code included, and the three JSON
    /// messages still read and write the words a build without code 18 sends.
    func testCodes14To17KeepTheirBytes() throws {
        let picture = Message.displayPicture(DisplayPicture(which: .all, jpeg: Data([0xFF, 0xD8, 0xFF, 0xD9])))
        XCTAssertEqual(Array(picture.framed()), [0, 0, 0, 6, 17, 0, 0xFF, 0xD8, 0xFF, 0xD9])
        XCTAssertEqual(try Message.decode(type: 17, payload: Data([0, 0xFF, 0xD8, 0xFF, 0xD9])), picture)
        XCTAssertEqual(Array(Message.displayPicture(DisplayPicture(which: .external, jpeg: Data([9]))).framed()), [0, 0, 0, 3, 17, 2, 9])

        let words: [(UInt8, String, Message)] = [
            (14, #"{"choice":"all"}"#, .displayChoice(DisplayChoiceReport(choice: .all))),
            (14, #"{"choice":"builtIn"}"#, .displayChoice(DisplayChoiceReport(choice: .builtIn))),
            (15, #"{"choice":"all"}"#, .displayChoiceRequest(DisplayChoiceRequest(choice: .all))),
            (15, #"{"choice":"external"}"#, .displayChoiceRequest(DisplayChoiceRequest(choice: .external))),
            (16, #"{"on":true}"#, .displayPicturesRequest(DisplayPicturesRequest(on: true))),
            (16, #"{"on":false}"#, .displayPicturesRequest(DisplayPicturesRequest(on: false))),
        ]
        for (code, text, message) in words {
            XCTAssertEqual(try Message.decode(type: code, payload: Data(text.utf8)), message, "code \(code)")
            let framed = message.framed()
            XCTAssertEqual(Array(framed.prefix(5)), [0, 0, 0, UInt8(text.utf8.count + 1), code], "code \(code): length and code")
            XCTAssertEqual(String(decoding: framed.dropFirst(5), as: UTF8.self), text, "code \(code)")
        }
    }

    /// INV-1: codes 1 to 13 keep their layouts byte for byte. Each message that is plain bytes
    /// is compared with its bytes written out by hand, length and code included, and each
    /// message that is JSON still reads the words an older build sends.
    func testCodes1To13KeepTheirBytes() throws {
        let bytes: [(Message, [UInt8])] = [
            (.videoFormat(VideoFormat(sps: Data([0x67, 1, 2]), pps: Data([0x68, 9]))),
             [0, 0, 0, 10, 3, 0, 3, 0x67, 1, 2, 0, 2, 0x68, 9]),
            (.videoFrame(VideoFrame(captureTime: 0x0102030405060708, isKeyframe: true, data: Data([0xAA, 0xBB]))),
             [0, 0, 0, 12, 4, 1, 2, 3, 4, 5, 6, 7, 8, 1, 0xAA, 0xBB]),
            (.pointer(PointerEvent(phase: .drag, button: .right, x: 0.25, y: 0.75)),
             [0, 0, 0, 11, 5, 2, 1, 0x3E, 0x80, 0, 0, 0x3F, 0x40, 0, 0]),
            (.scroll(ScrollEvent(dx: -3.5, dy: 12)), [0, 0, 0, 9, 6, 0xC0, 0x60, 0, 0, 0x41, 0x40, 0, 0]),
            (.keyframeRequest, [0, 0, 0, 1, 7]),
            (.key(KeyEvent(keyCode: 0x0123, isDown: true, isRepeat: true, modifiers: [.shift, .command])),
             [0, 0, 0, 5, 8, 0x01, 0x23, 3, 9]),
            (.relativePointer(RelativePointerEvent(kind: .down, button: .right, dx: 4, dy: -2, modifiers: .option)),
             [0, 0, 0, 12, 9, 1, 1, 4, 0x40, 0x80, 0, 0, 0xC0, 0, 0, 0]),
            (.sound(SoundFrame(captureTime: 256, pcm: Data([9, 8, 7, 6]))),
             [0, 0, 0, 13, 13, 0, 0, 0, 0, 0, 0, 1, 0, 9, 8, 7, 6]),
        ]
        for (message, expected) in bytes {
            XCTAssertEqual(Array(message.framed()), expected, "\(message)")
            XCTAssertEqual(try Message.decode(type: expected[4], payload: Data(expected.dropFirst(5))), message, "\(message)")
        }

        let screenWords = #"{"deviceName":"Phone","widthPixels":1878,"heightPixels":2670,"scale":3,"maxRefreshRate":120,"protocolVersion":1}"#
        let screen = ScreenInfo(deviceName: "Phone", widthPixels: 1878, heightPixels: 2670, scale: 3, maxRefreshRate: 120)
        let words: [(UInt8, String, Message)] = [
            (1, screenWords, .hello(screen)),
            (2, screenWords, .screenChanged(screen)),
            (10, #"{"hostName":"Mac","protocolVersion":1}"#, .refused(Refusal(hostName: "Mac", protocolVersion: 1))),
            (11, #"{"ids":[11,12,13,14],"current":12}"#, .desktops(DesktopList(ids: [11, 12, 13, 14], current: 12))),
            (12, #"{"id":13}"#, .desktopRequest(DesktopRequest(id: 13))),
        ]
        for (code, text, message) in words {
            XCTAssertEqual(try Message.decode(type: code, payload: Data(text.utf8)), message, "code \(code)")
            let (type, payload) = message.encoded()
            XCTAssertEqual(type.rawValue, code)
            // The same fields with the same values, whatever order this build writes them in.
            let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: payload) as? NSDictionary, "code \(code)")
            let known = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(text.utf8)) as? NSDictionary, "code \(code)")
            XCTAssertEqual(sent, known, "code \(code)")
        }
    }

    // MARK: - The launcher's messages, codes 20 to 24

    private let safari = MacApp(id: "/Applications/Safari.app", name: "Safari")

    /// INV-1, E06-REQ-04: the request for the Mac's apps is code 20 and empty, and a reader
    /// ignores any bytes a later version puts in it.
    func testTheAppListRequestIsCode20AndRoundTrips() throws {
        XCTAssertEqual(MessageType.appListRequest.rawValue, 20)
        let (type, payload) = Message.appListRequest.encoded()
        XCTAssertEqual(type, .appListRequest)
        XCTAssertTrue(payload.isEmpty)
        XCTAssertEqual(Array(Message.appListRequest.framed()), [0, 0, 0, 1, 20])
        try roundTrip(.appListRequest)
        XCTAssertEqual(try Message.decode(type: 20, payload: Data()), .appListRequest)
        XCTAssertEqual(try Message.decode(type: 20, payload: Data([1, 2, 3])), .appListRequest, "bytes in it are ignored")
        XCTAssertEqual(try Message.decode(type: 20, payload: Data(#"{"since":4}"#.utf8)), .appListRequest)
    }

    /// INV-1, E06-REQ-05: the app list is code 21, JSON with the Mac's name and each app's id
    /// and name, in the Mac's order. The name may be left out, and the list may be empty.
    func testTheAppListIsCode21AndRoundTrips() throws {
        XCTAssertEqual(MessageType.appList.rawValue, 21)
        let tools = [MacApp(id: "/Applications/Tool.app", name: "Tool"), MacApp(id: "/Applications/Utilities/Tool.app", name: "Tool")]
        for list in [AppList(hostName: "Sallvain's MacBook Pro", apps: [safari] + tools), AppList(apps: [safari]),
                     AppList(hostName: "Mac", apps: []), AppList(hostName: "", apps: [MacApp(id: "", name: "")])] {
            XCTAssertEqual(Message.appList(list).encoded().0, .appList)
            try roundTrip(.appList(list))
        }
        // The words of the design, as another build sends them.
        let words = #"{"hostName":"Sallvain's MacBook Pro","apps":[{"id":"/Applications/Safari.app","name":"Safari"}]}"#
        XCTAssertEqual(try Message.decode(type: 21, payload: Data(words.utf8)),
                       .appList(AppList(hostName: "Sallvain's MacBook Pro", apps: [safari])))
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(
            with: Message.appList(AppList(hostName: "Sallvain's MacBook Pro", apps: [safari])).encoded().1) as? NSDictionary)
        XCTAssertEqual(sent, try XCTUnwrap(JSONSerialization.jsonObject(with: Data(words.utf8)) as? NSDictionary))
        // No name: the field is optional. A field this build does not know is ignored.
        XCTAssertEqual(try Message.decode(type: 21, payload: Data(#"{"apps":[]}"#.utf8)), .appList(AppList(apps: [])))
        XCTAssertEqual(try Message.decode(type: 21, payload: Data(#"{"apps":[{"id":"a","name":"A","open":true}],"more":1}"#.utf8)),
                       .appList(AppList(apps: [MacApp(id: "a", name: "A")])))
        // The apps keep the Mac's order.
        guard case .appList(let read)? = try Message.decode(type: 21, payload: Message.appList(AppList(apps: tools + [safari])).encoded().1) else {
            return XCTFail("not an app list")
        }
        XCTAssertEqual(read.apps.map(\.id), ["/Applications/Tool.app", "/Applications/Utilities/Tool.app", "/Applications/Safari.app"])
    }

    /// INV-1, E06-REQ-05: an icon is code 22, the app's id with its length in front and then
    /// the PNG. An id of no bytes and one of 300 bytes both round-trip, and so does an id with
    /// letters that take more than one byte.
    func testTheAppIconIsCode22AndRoundTrips() throws {
        XCTAssertEqual(MessageType.appIcon.rawValue, 22)
        XCTAssertEqual(AppIcon.longestSide, 180)
        let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        let long = "/Applications/" + String(repeating: "a", count: 282) + ".app"
        XCTAssertEqual(long.utf8.count, 300)
        for id in ["", "/Applications/Safari.app", long, "/Applications/Übersicht — 写真.app"] {
            let icon = AppIcon(id: id, png: png)
            XCTAssertEqual(Message.appIcon(icon).encoded().0, .appIcon)
            try roundTrip(.appIcon(icon))
            try roundTrip(.appIcon(AppIcon(id: id, png: Data())))
        }
        try roundTrip(.appIcon(AppIcon(id: "/Applications/Safari.app", png: Data(repeating: 0xAB, count: 60_000))))
        // The bytes, written out by hand: length and code, the id's length, the id, the PNG.
        XCTAssertEqual(Array(Message.appIcon(AppIcon(id: "/A.app", png: Data([1, 2, 3]))).framed()),
                       [0, 0, 0, 12, 22, 0, 6, 0x2F, 0x41, 0x2E, 0x61, 0x70, 0x70, 1, 2, 3])
        XCTAssertEqual(try Message.decode(type: 22, payload: Data([0, 6, 0x2F, 0x41, 0x2E, 0x61, 0x70, 0x70, 1, 2, 3])),
                       .appIcon(AppIcon(id: "/A.app", png: Data([1, 2, 3]))))
        XCTAssertEqual(Array(Message.appIcon(AppIcon(id: "", png: Data([9]))).framed()), [0, 0, 0, 4, 22, 0, 0, 9])
        // 300 bytes of id need both bytes of the length: 0x012C.
        XCTAssertEqual(Array(Message.appIcon(AppIcon(id: long, png: png)).encoded().1.prefix(2)), [0x01, 0x2C])
        // An id too long for the length is cut after the last whole letter that fits, so what
        // is sent still reads as an icon: here 65,535 bytes would end inside a two-byte "é".
        let tooLong = "a" + String(repeating: "é", count: 40_000)
        XCTAssertEqual(tooLong.utf8.count, 80_001)
        guard case .appIcon(let cut)? = try Message.decode(type: 22, payload: Message.appIcon(AppIcon(id: tooLong, png: png)).encoded().1) else {
            return XCTFail("not an icon")
        }
        XCTAssertEqual(cut.id, "a" + String(repeating: "é", count: 32_767))
        XCTAssertEqual(cut.id.utf8.count, 65_535)
        XCTAssertEqual(cut.png, png)
    }

    /// INV-1, E06-REQ-08, -25: the open request is code 23 and its answer code 24, both JSON
    /// with the app's id; the answer says whether the app opened.
    func testTheAppOpenRequestAndResultAreCodes23And24AndRoundTrip() throws {
        XCTAssertEqual(MessageType.appOpenRequest.rawValue, 23)
        XCTAssertEqual(MessageType.appOpenResult.rawValue, 24)
        let words: [(UInt8, String, Message)] = [
            (23, #"{"id":"/Applications/Safari.app"}"#, .appOpenRequest(AppOpenRequest(id: "/Applications/Safari.app"))),
            (24, #"{"id":"/Applications/Safari.app","opened":false}"#,
             .appOpenResult(AppOpenResult(id: "/Applications/Safari.app", opened: false))),
            (24, #"{"id":"/Applications/Safari.app","opened":true}"#,
             .appOpenResult(AppOpenResult(id: "/Applications/Safari.app", opened: true))),
        ]
        for (code, text, message) in words {
            XCTAssertEqual(try Message.decode(type: code, payload: Data(text.utf8)), message, "code \(code)")
            let (type, payload) = message.encoded()
            XCTAssertEqual(type.rawValue, code)
            let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: payload) as? NSDictionary, "code \(code)")
            let known = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(text.utf8)) as? NSDictionary, "code \(code)")
            XCTAssertEqual(sent, known, "code \(code)")
            try roundTrip(message)
        }
        try roundTrip(.appOpenRequest(AppOpenRequest(id: "")))
        try roundTrip(.appOpenRequest(AppOpenRequest(id: "/Applications/Übersicht — 写真.app")))
    }

    /// INV-1: a launcher message that is cut short or is not what its code promises throws,
    /// which ends the session as a bad hello does.
    func testABadLauncherMessageThrows() {
        // An icon: no length at all, half a length, a length longer than what follows, and an
        // id that is not UTF-8.
        for bytes in [[UInt8](), [0], [0, 5, 0x2F, 0x41], [0, 1]] {
            XCTAssertThrowsError(try Message.decode(type: 22, payload: Data(bytes)), "\(bytes)") {
                XCTAssertEqual($0 as? WireError, .truncated, "\(bytes)")
            }
        }
        for bytes in [[UInt8]([0, 2, 0xC3, 0x28]), [0, 1, 0xFF, 1, 2, 3], [0, 3, 0xE2, 0x82, 0x41]] {
            XCTAssertThrowsError(try Message.decode(type: 22, payload: Data(bytes)), "\(bytes)") {
                XCTAssertEqual($0 as? WireError, .badValue, "\(bytes)")
            }
        }
        // The three JSON messages: no bytes, words that are no JSON, a missing field, a field
        // of the wrong kind.
        let bad: [(UInt8, [String])] = [
            (21, ["", "apps", "{}", #"{"hostName":"Mac"}"#, #"{"apps":"Safari"}"#, #"{"apps":[{"id":"a"}]}"#,
                  #"{"apps":[{"name":"A"}]}"#, #"{"apps":[],"hostName":7}"#]),
            (23, ["", "id", "{}", #"{"id":7}"#, #"{"path":"/Applications/Safari.app"}"#]),
            (24, ["", "{}", #"{"id":"a"}"#, #"{"opened":true}"#, #"{"id":"a","opened":"yes"}"#]),
        ]
        for (code, texts) in bad {
            for text in texts {
                XCTAssertThrowsError(try Message.decode(type: code, payload: Data(text.utf8)), "code \(code): \(text)")
            }
        }
    }

    /// INV-1, INV-2, E06-REQ-13: a build from before the launcher reads a stream that holds
    /// its five messages among a picture's format, pictures, sound and a pointer position. It
    /// does not know codes 20 to 24, so `Message.decode` gives it nil for each and it goes on
    /// with the next one: every other message comes out, in order, and nothing else does. So
    /// an older Mac skips the phone's request, sends no list, and the phone says so after 5 s.
    func testABuildWithoutTheLauncherReadsPastItsMessages() throws {
        let launcher: [Message] = [
            .appListRequest,
            .appList(AppList(hostName: "Mac", apps: [safari, MacApp(id: "/Applications/Tool.app", name: "Tool")])),
            .appIcon(AppIcon(id: safari.id, png: Data(repeating: 0x5A, count: 4_000))),
            .appOpenRequest(AppOpenRequest(id: safari.id)),
            .appOpenResult(AppOpenResult(id: safari.id, opened: false)),
        ]
        let others: [Message] = [
            .videoFormat(VideoFormat(sps: Data([0x67, 1, 2, 3]), pps: Data([0x68, 9]))),
            .videoFrame(VideoFrame(captureTime: 1_000_000, isKeyframe: true, data: Data(repeating: 0xAB, count: 500))),
            .sound(SoundFrame(captureTime: 5_000_000, pcm: Data(repeating: 7, count: 3840))),
            .pointerPosition(PointerPosition(x: 0.25, y: 0.75)),
            .videoFrame(VideoFrame(captureTime: 3_000_000, isKeyframe: false, data: Data([1, 2, 3]))),
        ]
        var stream = Data()
        for (index, message) in others.enumerated() {
            stream.append(launcher[index].framed())
            stream.append(message.framed())
        }
        // Two launcher messages in a row at the end.
        stream.append(launcher[2].framed())
        stream.append(launcher[4].framed())

        // The older build's reader: the frame's length, its type, then `Message.decode`, which
        // in that build knows the codes up to 19.
        var read: [Message] = []
        var skipped: [UInt8] = []
        var rest = stream[...]
        while !rest.isEmpty {
            XCTAssertGreaterThanOrEqual(rest.count, 5, "the stream ends inside a message")
            let length = rest.prefix(4).reduce(0) { $0 << 8 | Int($1) }
            let body = rest.dropFirst(4).prefix(length)
            XCTAssertEqual(body.count, length, "the stream ends inside a message")
            rest = rest.dropFirst(4 + length)
            let type = body[body.startIndex]
            if let message = type <= 19 ? try Message.decode(type: type, payload: Data(body.dropFirst())) : nil {
                read.append(message)
            } else {
                skipped.append(type)
            }
        }
        XCTAssertEqual(read, others)
        XCTAssertEqual(skipped, [20, 21, 22, 23, 24, 22, 24])
    }

    /// INV-1: adding codes 20 to 24 left codes 18 and 19 as they were: the pointer position
    /// byte for byte, the layout by the words a build without the launcher sends.
    func testCodes18And19KeepTheirBytes() throws {
        let position = Message.pointerPosition(PointerPosition(x: 0.25, y: 0.75))
        XCTAssertEqual(Array(position.framed()), [0, 0, 0, 9, 19, 0x3E, 0x80, 0, 0, 0x3F, 0x40, 0, 0])
        XCTAssertEqual(try Message.decode(type: 19, payload: Data([0x3E, 0x80, 0, 0, 0x3F, 0x40, 0, 0])), position)
        let words = #"{"choice":"all","screens":[{"id":1,"x":0,"y":0.25,"width":1,"height":0.5}]}"#
        let layout = Message.displayLayout(DisplayLayoutReport(choice: .all, screens: [.init(id: 1, x: 0, y: 0.25, width: 1, height: 0.5)]))
        XCTAssertEqual(try Message.decode(type: 18, payload: Data(words.utf8)), layout)
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: layout.encoded().1) as? NSDictionary)
        XCTAssertEqual(sent, try XCTUnwrap(JSONSerialization.jsonObject(with: Data(words.utf8)) as? NSDictionary))
    }

    // MARK: - Dictated text, code 25

    /// INV-1, E07-REQ-04: dictated text is a new message, code 25, the next free number. It
    /// encodes as that code with the payload `{"text":"…"}` and decodes to exactly the text it
    /// was given: accents, capitals, non-Latin letters, emoji, a line break and a leading
    /// space included, letter for letter and not only to text that reads the same.
    func testTheDictatedTextIsCode25AndRoundTrips() throws {
        XCTAssertEqual(MessageType.dictatedText.rawValue, 25)
        let exact = "Ça va? Ünïcödé, 東京."
        let texts = [exact, "one\ntwo", " how are you", "", "😀 👨‍👩‍👧‍👦 🇫🇷", "e\u{301} is not é", "one\r\ntwo\ttab",
                     #"a "quoted" \ back / slash"#, String(repeating: "東京 ", count: 2_000)]
        for text in texts {
            let message = Message.dictatedText(DictatedText(text: text))
            let (type, payload) = message.encoded()
            XCTAssertEqual(type, .dictatedText)
            try roundTrip(message)
            guard case .dictatedText(let read)? = try Message.decode(type: 25, payload: payload) else {
                return XCTFail("code 25 did not decode to dictated text")
            }
            // Two texts that only read the same compare equal in Swift; these are the same
            // letter for letter.
            XCTAssertEqual(Array(read.text.unicodeScalars), Array(text.unicodeScalars), text)
            XCTAssertEqual(Array(read.text.utf8), Array(text.utf8), text)
        }

        // The payload is the JSON the design gives: {"text":"Ça va? Ünïcödé, 東京."}.
        let words = #"{"text":"Ça va? Ünïcödé, 東京."}"#
        XCTAssertEqual(try Message.decode(type: 25, payload: Data(words.utf8)), .dictatedText(DictatedText(text: exact)))
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: Message.dictatedText(DictatedText(text: exact)).encoded().1) as? [String: Any])
        XCTAssertEqual(sent["text"] as? String, exact)
        XCTAssertEqual(sent.count, 1)
        // A later version may add optional fields: this one skips what it does not know.
        XCTAssertEqual(try Message.decode(type: 25, payload: Data(#"{"text":"hi","language":"fr-FR"}"#.utf8)),
                       .dictatedText(DictatedText(text: "hi")))
    }

    /// INV-1: dictated text that is not what code 25 promises throws, like the other requests,
    /// which ends the session as a bad hello does.
    func testABadDictatedTextThrows() {
        for text in ["", "text", "{}", #"{"text":7}"#, #"{"text":null}"#, #"{"words":"hi"}"#, #"{"text":"cut"#, #"["hi"]"#] {
            XCTAssertThrowsError(try Message.decode(type: 25, payload: Data(text.utf8)), text)
        }
        // Bytes that are not UTF-8.
        XCTAssertThrowsError(try Message.decode(type: 25, payload: Data([0x7B, 0x22, 0x74, 0x65, 0x78, 0x74, 0x22, 0x3A, 0x22, 0xC3, 0x28, 0x22, 0x7D])))
    }

    /// INV-1, INV-2: a build that knows the codes up to 24 reads a stream that holds dictated
    /// text among keys, a pointer move, an app request and pictures. It does not know code 25,
    /// so `Message.decode` gives it nil for each and it goes on with the next one: every other
    /// message comes out, in order, and nothing else does. So an older Mac types nothing and
    /// nothing else breaks, with no version raise.
    func testABuildWithoutDictationReadsPastDictatedText() throws {
        let dictated: [Message] = [
            .dictatedText(DictatedText(text: "Hello there.")),
            .dictatedText(DictatedText(text: " how are you")),
            .dictatedText(DictatedText(text: "Ça va? Ünïcödé, 東京.")),
            .dictatedText(DictatedText(text: "one\ntwo")),
            .dictatedText(DictatedText(text: String(repeating: "long ", count: 1_000))),
        ]
        let others: [Message] = [
            .key(KeyEvent(keyCode: MacKey.h, isDown: true)),
            .key(KeyEvent(keyCode: MacKey.h, isDown: false)),
            .relativePointer(RelativePointerEvent(kind: .move, dx: 3, dy: -2)),
            .appOpenRequest(AppOpenRequest(id: "/Applications/Safari.app")),
            .videoFrame(VideoFrame(captureTime: 3_000_000, isKeyframe: false, data: Data([1, 2, 3]))),
        ]
        var stream = Data()
        for (index, message) in others.enumerated() {
            stream.append(dictated[index].framed())
            stream.append(message.framed())
        }
        // Two dictated texts in a row at the end.
        stream.append(dictated[1].framed())
        stream.append(dictated[3].framed())

        // The older build's reader: the frame's length, its type, then `Message.decode`, which
        // in that build knows the codes up to 24.
        var read: [Message] = []
        var skipped: [UInt8] = []
        var rest = stream[...]
        while !rest.isEmpty {
            XCTAssertGreaterThanOrEqual(rest.count, 5, "the stream ends inside a message")
            let length = rest.prefix(4).reduce(0) { $0 << 8 | Int($1) }
            let body = rest.dropFirst(4).prefix(length)
            XCTAssertEqual(body.count, length, "the stream ends inside a message")
            rest = rest.dropFirst(4 + length)
            let type = body[body.startIndex]
            if let message = type <= 24 ? try Message.decode(type: type, payload: Data(body.dropFirst())) : nil {
                read.append(message)
            } else {
                skipped.append(type)
            }
        }
        XCTAssertEqual(read, others)
        XCTAssertEqual(skipped, [25, 25, 25, 25, 25, 25, 25])
        XCTAssertEqual(Wire.protocolVersion, 1)
    }

    /// INV-1: adding code 25 left the key message and the launcher's requests as they were,
    /// byte for byte: dictated text is no key message and changes none.
    func testCodes8And20To24KeepTheirBytes() throws {
        let key = Message.key(KeyEvent(keyCode: MacKey.returnKey, isDown: true, isRepeat: true, modifiers: [.shift, .command]))
        XCTAssertEqual(Array(key.framed()), [0, 0, 0, 5, 8, 0, 0x24, 3, 9])
        XCTAssertEqual(try Message.decode(type: 8, payload: Data([0, 0x24, 3, 9])), key)
        XCTAssertEqual(Array(Message.appListRequest.framed()), [0, 0, 0, 1, 20])
        let icon = Message.appIcon(AppIcon(id: "/A", png: Data([0x89, 0x50])))
        XCTAssertEqual(Array(icon.framed()), [0, 0, 0, 7, 22, 0, 2, 0x2F, 0x41, 0x89, 0x50])
        XCTAssertEqual(try Message.decode(type: 22, payload: Data([0, 2, 0x2F, 0x41, 0x89, 0x50])), icon)
        let words: [(UInt8, String, Message)] = [
            (21, #"{"hostName":"Mac","apps":[{"id":"/Applications/Safari.app","name":"Safari"}]}"#,
             .appList(AppList(hostName: "Mac", apps: [MacApp(id: "/Applications/Safari.app", name: "Safari")]))),
            (23, #"{"id":"/Applications/Safari.app"}"#, .appOpenRequest(AppOpenRequest(id: "/Applications/Safari.app"))),
            (24, #"{"id":"/Applications/Safari.app","opened":false}"#,
             .appOpenResult(AppOpenResult(id: "/Applications/Safari.app", opened: false))),
        ]
        for (code, text, message) in words {
            XCTAssertEqual(try Message.decode(type: code, payload: Data(text.utf8)), message, "code \(code)")
            XCTAssertEqual(message.encoded().0.rawValue, code)
            let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: message.encoded().1) as? NSDictionary, "code \(code)")
            XCTAssertEqual(sent, try XCTUnwrap(JSONSerialization.jsonObject(with: Data(text.utf8)) as? NSDictionary), "code \(code)")
        }
    }

    // MARK: - The More menu's Copy, codes 26 and 27, and the text Paste and Type send in code 25

    /// The text the More menu's tests send: two lines and an emoji.
    private static let twoLines = "line one\nline two 🙂"

    /// INV-1, E08-REQ-22: the Copy request is a new message, code 26, the next free number,
    /// with nothing in it, and the Mac's answer is code 27 with the payload `{"text":"…"}`
    /// when it has text and `{"reason":"…"}` when it has none, the reason being one of three
    /// words. Each comes back through the framing as it went in, and so does the text message,
    /// code 25, that Paste and Type send, with two lines and an emoji in it, letter for letter.
    func testTheCopyRequestIsCode26AndItsAnswerCode27AndBothRoundTrip() throws {
        XCTAssertEqual(MessageType.copyRequest.rawValue, 26)
        XCTAssertEqual(MessageType.clipboardText.rawValue, 27)
        XCTAssertEqual(Array(Message.copyRequest.framed()), [0, 0, 0, 1, 26], "the request is empty")
        XCTAssertEqual(try Message.decode(type: 26, payload: Data()), .copyRequest)
        // Bytes a later version puts in the request are not read.
        XCTAssertEqual(try Message.decode(type: 26, payload: Data(#"{"format":"rich"}"#.utf8)), .copyRequest)
        try roundTrip(.copyRequest)

        XCTAssertEqual(ClipboardText.Reason.allCases.map(\.rawValue), ["nothingSelected", "secret", "tooLarge"])
        let texts = ["Bring the quarterly numbers", Self.twoLines, "Ça va? Ünïcödé, 東京.", "one\r\ntwo\ttab",
                     #"a "quoted" \ back / slash"#, "😀 👨‍👩‍👧‍👦 🇫🇷"]
        for text in texts {
            let message = Message.clipboardText(ClipboardText(text: text))
            XCTAssertEqual(message.encoded().0, .clipboardText)
            try roundTrip(message)
            guard case .clipboardText(let read)? = try Message.decode(type: 27, payload: message.encoded().1) else {
                return XCTFail("code 27 did not decode to clipboard text")
            }
            XCTAssertEqual(Array((read.text ?? "").utf8), Array(text.utf8), text)
            XCTAssertNil(read.reason, text)
            // The payload holds the text and nothing else.
            let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: message.encoded().1) as? [String: Any])
            XCTAssertEqual(sent["text"] as? String, text)
            XCTAssertEqual(sent.count, 1, text)
        }
        XCTAssertEqual(try Message.decode(type: 27, payload: Data(#"{"text":"Bring the quarterly numbers"}"#.utf8)),
                       .clipboardText(ClipboardText(text: "Bring the quarterly numbers")))

        for reason in ClipboardText.Reason.allCases {
            let message = Message.clipboardText(ClipboardText(reason: reason))
            try roundTrip(message)
            // With one field the payload's bytes are fixed: {"reason":"secret"}.
            let words = #"{"reason":""# + reason.rawValue + #""}"#
            XCTAssertEqual(String(decoding: message.encoded().1, as: UTF8.self), words)
            XCTAssertEqual(try Message.decode(type: 27, payload: Data(words.utf8)), message)
            guard case .clipboardText(let read)? = try Message.decode(type: 27, payload: Data(words.utf8)) else {
                return XCTFail("code 27 did not decode to clipboard text")
            }
            XCTAssertNil(read.text, words)
            XCTAssertEqual(read.reason, reason.rawValue)
        }

        // What Paste and Type send: code 25, as dictation does, with the same letters back.
        let typed = Message.dictatedText(DictatedText(text: Self.twoLines))
        XCTAssertEqual(typed.encoded().0.rawValue, 25)
        try roundTrip(typed)
        guard case .dictatedText(let read)? = try Message.decode(type: 25, payload: typed.encoded().1) else {
            return XCTFail("code 25 did not decode to text")
        }
        XCTAssertEqual(Array(read.text.utf8), Array(Self.twoLines.utf8))

        XCTAssertNil(try Message.decode(type: 28, payload: Data()), "code 28 is not a message yet")
        XCTAssertEqual(Wire.protocolVersion, 1)
    }

    /// INV-1: an answer that is not what code 27 promises throws, which ends the session as a
    /// bad hello does; fields this build does not know are skipped, and a reason it does not
    /// know is kept as it came, for `PhoneCopy` to read as nothing selected.
    func testABadClipboardTextThrowsAndUnknownFieldsAreSkipped() throws {
        for text in ["", "text", #"{"text":7}"#, #"{"text":["hi"]}"#, #"{"reason":7}"#, #"{"text":"cut"#, #"["hi"]"#, "7"] {
            XCTAssertThrowsError(try Message.decode(type: 27, payload: Data(text.utf8)), text)
        }
        // Bytes that are not UTF-8.
        XCTAssertThrowsError(try Message.decode(type: 27, payload: Data([0x7B, 0x22, 0x74, 0x65, 0x78, 0x74, 0x22, 0x3A, 0x22, 0xC3, 0x28, 0x22, 0x7D])))

        XCTAssertEqual(try Message.decode(type: 27, payload: Data(#"{"text":"hi","format":"plain","count":2}"#.utf8)),
                       .clipboardText(ClipboardText(text: "hi")))
        XCTAssertEqual(try Message.decode(type: 27, payload: Data(#"{"reason":"secret","source":"1Password"}"#.utf8)),
                       .clipboardText(ClipboardText(reason: .secret)))
        XCTAssertEqual(try Message.decode(type: 27, payload: Data(#"{"reason":"picture"}"#.utf8)),
                       .clipboardText(ClipboardText(text: nil, reason: "picture")))
        // Neither field: an answer with no text and no reason.
        XCTAssertEqual(try Message.decode(type: 27, payload: Data("{}".utf8)), .clipboardText(ClipboardText(text: nil, reason: nil)))
    }

    /// INV-1, INV-2: a build that knows the codes up to 25 reads a stream that holds Copy
    /// requests and their answers among keys, a pointer move, dictated text and pictures. It
    /// does not know codes 26 and 27, so `Message.decode` gives it nil for each and it goes on
    /// with the next one: every other message comes out, in order, and nothing else does. So
    /// an older Mac answers a Copy with nothing and nothing else breaks, with no version raise.
    func testABuildWithoutCopyReadsPastCodes26And27() throws {
        let copies: [Message] = [
            .copyRequest,
            .clipboardText(ClipboardText(text: "Bring the quarterly numbers")),
            .clipboardText(ClipboardText(reason: .nothingSelected)),
            .clipboardText(ClipboardText(reason: .secret)),
            .clipboardText(ClipboardText(reason: .tooLarge)),
            .clipboardText(ClipboardText(text: String(repeating: "long ", count: 1_000))),
        ]
        let others: [Message] = [
            .key(KeyEvent(keyCode: MacKey.c, isDown: true, modifiers: .command)),
            .key(KeyEvent(keyCode: MacKey.c, isDown: false, modifiers: .command)),
            .relativePointer(RelativePointerEvent(kind: .move, dx: 3, dy: -2)),
            .dictatedText(DictatedText(text: Self.twoLines)),
            .videoFormat(VideoFormat(sps: Data([0x67, 1, 2, 3]), pps: Data([0x68, 9]))),
            .videoFrame(VideoFrame(captureTime: 3_000_000, isKeyframe: false, data: Data([1, 2, 3]))),
        ]
        var stream = Data()
        for (index, message) in others.enumerated() {
            stream.append(copies[index].framed())
            stream.append(message.framed())
        }
        // A request and an answer in a row at the end.
        stream.append(copies[0].framed())
        stream.append(copies[1].framed())

        // The older build's reader: the frame's length, its type, then `Message.decode`, which
        // in that build knows the codes up to 25.
        var read: [Message] = []
        var skipped: [UInt8] = []
        var rest = stream[...]
        while !rest.isEmpty {
            XCTAssertGreaterThanOrEqual(rest.count, 5, "the stream ends inside a message")
            let length = rest.prefix(4).reduce(0) { $0 << 8 | Int($1) }
            let body = rest.dropFirst(4).prefix(length)
            XCTAssertEqual(body.count, length, "the stream ends inside a message")
            rest = rest.dropFirst(4 + length)
            let type = body[body.startIndex]
            if let message = type <= 25 ? try Message.decode(type: type, payload: Data(body.dropFirst())) : nil {
                read.append(message)
            } else {
                skipped.append(type)
            }
        }
        XCTAssertEqual(read, others)
        XCTAssertEqual(skipped, [26, 27, 27, 27, 27, 27, 26, 27])
        XCTAssertEqual(Wire.protocolVersion, 1)
    }

    /// E08-REQ-22: the most text Copy, Paste and Type move, 1,048,576 bytes, fits one message
    /// even when every byte of it is one the JSON writer spells out with six: the frame stays
    /// under the size both apps refuse, in the text message (code 25) and in the Copy answer
    /// (code 27), and the text comes back as it went in.
    func testOneMegabyteOfTheWorstTextFitsOneMessage() throws {
        // A control character is written as \u0001: six bytes for one.
        let worst = String(repeating: "\u{01}", count: TextLimit.bytes)
        XCTAssertEqual(worst.utf8.count, 1_048_576)
        XCTAssertTrue(TextLimit.allows(worst))
        for message in [Message.dictatedText(DictatedText(text: worst)), .clipboardText(ClipboardText(text: worst))] {
            let framed = message.framed()
            XCTAssertGreaterThan(framed.count, 6 * TextLimit.bytes, "the test's text is not the worst case")
            XCTAssertLessThan(framed.count - 4, Wire.maxMessageSize, "\(message.encoded().0)")
            let body = framed.dropFirst(4)
            let decoded = try Message.decode(type: body[body.startIndex], payload: Data(body.dropFirst()))
            XCTAssertTrue(decoded == message, "\(message.encoded().0) did not come back as it went in")
        }
    }

    func testTruncatedPayloadThrows() {
        XCTAssertThrowsError(try Message.decode(type: MessageType.pointer.rawValue, payload: Data([1, 0, 0])))
        XCTAssertThrowsError(try Message.decode(type: MessageType.videoFormat.rawValue, payload: Data([0, 9, 1])))
    }

    /// The Mac turns these numbers into screen points and whole pixels; NaN and infinity would
    /// crash it there, so a message carrying one is refused like any other bad value.
    func testNonFiniteInputIsRejected() {
        for bad: Float in [.nan, .infinity, -.infinity] {
            let messages: [Message] = [
                .pointer(PointerEvent(phase: .drag, x: bad, y: 0.5)),
                .pointer(PointerEvent(phase: .drag, x: 0.5, y: bad)),
                .scroll(ScrollEvent(dx: bad, dy: 1)),
                .scroll(ScrollEvent(dx: 1, dy: bad)),
                .relativePointer(RelativePointerEvent(kind: .move, dx: bad, dy: 1)),
                .relativePointer(RelativePointerEvent(kind: .move, dx: 1, dy: bad)),
                .pointerPosition(PointerPosition(x: bad, y: 0.5)),
                .pointerPosition(PointerPosition(x: 0.5, y: bad)),
            ]
            for message in messages {
                let (type, payload) = message.encoded()
                XCTAssertThrowsError(try Message.decode(type: type.rawValue, payload: payload), "\(message)") {
                    XCTAssertEqual($0 as? WireError, .badValue, "\(message)")
                }
            }
        }
    }

    /// Huge but finite numbers are still valid messages; the Mac limits them when it uses them.
    func testHugeFiniteInputStillDecodes() throws {
        try roundTrip(.pointer(PointerEvent(phase: .hover, x: 1e30, y: -1e30)))
        try roundTrip(.scroll(ScrollEvent(dx: .greatestFiniteMagnitude, dy: -.greatestFiniteMagnitude)))
        try roundTrip(.relativePointer(RelativePointerEvent(kind: .move, dx: 1e30, dy: -1e30)))
    }

    func testClampedNeverLeavesTheIntegerRange() {
        XCTAssertEqual(Float(12.4).clamped(to: Int32.self), 12)
        XCTAssertEqual(Float(-12.6).clamped(to: Int64.self), -13)
        XCTAssertEqual(Float(0).clamped(to: Int32.self), 0)

        XCTAssertEqual(Float(1e30).clamped(to: Int32.self), .max)
        XCTAssertEqual(Float(-1e30).clamped(to: Int32.self), .min)
        XCTAssertEqual(Float(1e30).clamped(to: Int64.self), .max)
        XCTAssertEqual(Float(-1e30).clamped(to: Int64.self), .min)
        XCTAssertEqual(Float.greatestFiniteMagnitude.clamped(to: Int64.self), .max)

        // Exactly one past the largest Int32 (2^31), and the largest Float below it.
        XCTAssertEqual(Float(2_147_483_648).clamped(to: Int32.self), .max)
        XCTAssertEqual(Float(2_147_483_520).clamped(to: Int32.self), 2_147_483_520)
        XCTAssertEqual(Float(-2_147_483_648).clamped(to: Int32.self), .min)
        XCTAssertEqual(Float(9_223_372_036_854_775_808).clamped(to: Int64.self), .max)
        XCTAssertEqual(Float(-9_223_372_036_854_775_808).clamped(to: Int64.self), .min)

        // Never reach the Mac off the wire, but the conversion must not crash on them either.
        XCTAssertEqual(Float.infinity.clamped(to: Int32.self), .max)
        XCTAssertEqual((-Float.infinity).clamped(to: Int64.self), .min)
        XCTAssertEqual(Float.nan.clamped(to: Int32.self), 0)
        XCTAssertEqual(Float.nan.clamped(to: Int64.self), 0)
    }
}

/// Real TLS handshakes over localhost with the same parameters the apps use.
final class PairingTLSTests: XCTestCase {
    private let queue = DispatchQueue(label: "tls-test")
    private var listener: NWListener!
    private var hostSide: [FramedConnection] = []

    private func startHost(_ keys: [HostKey], onMessage: @escaping (Message) -> Void) throws -> NWEndpoint {
        listener = try NWListener(using: Trust.serverParameters(keys), on: .any)
        listener.newConnectionHandler = { [unowned self] nw in
            let connection = FramedConnection(connection: nw, queue: queue)
            connection.onEvent = { if case .message(let m) = $0 { onMessage(m) } }
            hostSide.append(connection)
            connection.start()
        }
        let ready = expectation(description: "listening")
        listener.stateUpdateHandler = { if case .ready = $0 { ready.fulfill() } }
        listener.start(queue: queue)
        wait(for: [ready], timeout: 5)
        return .hostPort(host: "127.0.0.1", port: listener.port!)
    }

    /// Connects with `grant` and returns the error it closed with, or nil if a message got through.
    private func attempt(_ endpoint: NWEndpoint, _ key: HostKey, delivered: XCTestExpectation?) -> Error? {
        let client = FramedConnection(endpoint: endpoint, parameters: Trust.clientParameters(key), queue: queue)
        let done = expectation(description: "attempt \(key.hostID)")
        var failure: Error?
        client.onEvent = { [unowned client] event in
            switch event {
            case .ready:
                client.send(.keyframeRequest)
                if delivered != nil { done.fulfill() }
            case .closed(let error):
                failure = error
                if delivered == nil { done.fulfill() }
            case .message:
                break
            }
        }
        client.start()
        wait(for: [done] + (delivered.map { [$0] } ?? []), timeout: 5)
        client.cancel()
        return failure
    }

    func testOnlyPairedKeysConnect() throws {
        let a = HostKey(hostID: "mac-a", hostName: "Mac A", secret: Trust.makeSecret())
        let b = HostKey(hostID: "mac-b", hostName: "Mac B", secret: Trust.makeSecret())
        // A phone listening with two Macs' keys; the second Mac connects.
        let delivered = expectation(description: "listener received a message from Mac B")
        let endpoint = try startHost([a, b]) { if $0 == .keyframeRequest { delivered.fulfill() } }

        // The listener picks the key by the connecting side's identity (its host ID).
        XCTAssertNil(attempt(endpoint, b, delivered: delivered))

        // Right identity, wrong key: refused during the TLS handshake.
        var forged = b
        forged.secret = Trust.makeSecret()
        let forgedError = attempt(endpoint, forged, delivered: nil)
        guard case .tls? = forgedError as? NWError else { return XCTFail("expected a TLS failure, got \(String(describing: forgedError))") }

        // A Mac whose key never synced here: also refused.
        let stranger = HostKey(hostID: "stranger", hostName: "?", secret: Trust.makeSecret())
        guard case .tls? = attempt(endpoint, stranger, delivered: nil) as? NWError else { return XCTFail("stranger connected") }
    }

    /// Both apps let a new connection replace the live session only once it reports `.ready`, so
    /// a connection without the right key must close without ever reporting it, on either side.
    func testWithoutTheKeyNeitherSideBecomesReady() throws {
        let real = HostKey(hostID: "mac", hostName: "Mac", secret: Trust.makeSecret())
        var forged = real
        forged.secret = Trust.makeSecret()
        let stranger = HostKey(hostID: "stranger", hostName: "?", secret: Trust.makeSecret())

        var becameReady: [String] = []  // touched only on `queue`
        let listeningSideClosed = expectation(description: "listening side closed all three")
        listeningSideClosed.expectedFulfillmentCount = 3
        listener = try NWListener(using: Trust.serverParameters([real]), on: .any)
        listener.newConnectionHandler = { [unowned self] nw in
            let connection = FramedConnection(connection: nw, queue: queue)
            connection.onEvent = { event in
                switch event {
                case .ready: becameReady.append("listening side")
                case .closed: listeningSideClosed.fulfill()
                case .message: break
                }
            }
            hostSide.append(connection)
            connection.start()
        }
        let listening = expectation(description: "listening")
        listener.stateUpdateHandler = { if case .ready = $0 { listening.fulfill() } }
        listener.start(queue: queue)
        wait(for: [listening], timeout: 5)
        let endpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: listener.port!)

        // Right name with the wrong key, then a name the listener has never heard of.
        var connectingSide: [FramedConnection] = []
        for key in [forged, stranger] {
            let client = FramedConnection(endpoint: endpoint, parameters: Trust.clientParameters(key), queue: queue)
            let closed = expectation(description: "connecting side closed (\(key.hostID))")
            client.onEvent = { event in
                switch event {
                case .ready: becameReady.append("connecting side (\(key.hostID))")
                case .closed: closed.fulfill()
                case .message: break
                }
            }
            connectingSide.append(client)
            client.start()
            wait(for: [closed], timeout: 5)
        }

        // Any device on the network: a plain connection that isn't speaking TLS at all.
        let plain = NWConnection(to: endpoint, using: .tcp)
        plain.stateUpdateHandler = { state in
            if case .ready = state {
                plain.send(content: Data("not a TLS handshake\r\n\r\n".utf8), completion: .idempotent)
            }
        }
        plain.start(queue: queue)

        wait(for: [listeningSideClosed], timeout: 5)
        plain.cancel()
        XCTAssertEqual(queue.sync { becameReady }, [])
    }

    /// E08-REQ-22: the More menu's messages cross a real connection unchanged. Both ways of
    /// reaching the Mac, Wi-Fi and the tunnel through the USB cable, carry one kind of
    /// connection, `FramedConnection`; here two of them talk over localhost with the apps' own
    /// encryption. The phone's side sends the Copy request and a text of two lines with an
    /// emoji; the Mac's side answers with text and with each of the three reasons. Every
    /// message arrives equal to what was sent, in order.
    func testTheCopyAndTextMessagesCrossARealConnectionUnchanged() throws {
        let key = HostKey(hostID: "mac", hostName: "Mac", secret: Trust.makeSecret())
        let toMac: [Message] = [.copyRequest, .dictatedText(DictatedText(text: "line one\nline two 🙂")), .copyRequest]
        let toPhone: [Message] = [.clipboardText(ClipboardText(text: "Bring the quarterly numbers"))]
            + ClipboardText.Reason.allCases.map { .clipboardText(ClipboardText(reason: $0)) }
            + [.clipboardText(ClipboardText(text: "line one\nline two 🙂"))]

        var macGot: [Message] = []    // touched only on `queue`
        var phoneGot: [Message] = []  // touched only on `queue`
        let macHasAll = expectation(description: "the Mac's side received every message")
        let phoneHasAll = expectation(description: "the phone's side received every message")

        listener = try NWListener(using: Trust.serverParameters([key]), on: .any)
        listener.newConnectionHandler = { [unowned self] nw in
            let connection = FramedConnection(connection: nw, queue: queue)
            connection.onEvent = { [unowned connection] event in
                guard case .message(let message) = event else { return }
                macGot.append(message)
                guard macGot.count == toMac.count else { return }
                toPhone.forEach { connection.send($0) }
                macHasAll.fulfill()
            }
            hostSide.append(connection)
            connection.start()
        }
        let listening = expectation(description: "listening")
        listener.stateUpdateHandler = { if case .ready = $0 { listening.fulfill() } }
        listener.start(queue: queue)
        wait(for: [listening], timeout: 5)

        let phone = FramedConnection(endpoint: .hostPort(host: "127.0.0.1", port: listener.port!),
                                     parameters: Trust.clientParameters(key), queue: queue)
        phone.onEvent = { [unowned phone] event in
            switch event {
            case .ready:
                toMac.forEach { phone.send($0) }
            case .message(let message):
                phoneGot.append(message)
                if phoneGot.count == toPhone.count { phoneHasAll.fulfill() }
            case .closed:
                break
            }
        }
        phone.start()
        wait(for: [macHasAll, phoneHasAll], timeout: 10)
        phone.cancel()

        XCTAssertEqual(queue.sync { macGot }, toMac)
        XCTAssertEqual(queue.sync { phoneGot }, toPhone)
    }

    func testHostWithNoPairingsRefusesEveryone() throws {
        let endpoint = try startHost([]) { _ in XCTFail("unpaired client delivered a message") }
        let anyone = HostKey(hostID: "nobody", hostName: "?", secret: Trust.makeSecret())
        guard case .tls? = attempt(endpoint, anyone, delivered: nil) as? NWError else { return XCTFail("expected TLS failure") }
    }
}

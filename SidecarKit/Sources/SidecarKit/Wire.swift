import Foundation

/// Wire format: every message is `[u32 length][u8 type][payload]`, big-endian,
/// where `length` counts the type byte plus the payload.
public enum Wire {
    /// Macs advertise this; phones browse for it.
    public static let serviceType = "_sidecarmini._tcp"
    /// Phones advertise this while the app is open, so the Mac's menu can list them.
    public static let phoneServiceType = "_sidecarmini-phone._tcp"
    public static let defaultPort: UInt16 = 52020
    /// The phone listens here on loopback; the Mac reaches it through the USB cable via usbmuxd.
    public static let usbPort: UInt16 = 52021
    public static let protocolVersion = 1
    public static let maxMessageSize = 32 << 20
}

public enum MessageType: UInt8 {
    case hello = 1           // client → host: ScreenInfo (JSON)
    case screenChanged = 2   // client → host: ScreenInfo (JSON), e.g. after fold/rotate
    case videoFormat = 3     // host → client: H.264 SPS + PPS
    case videoFrame = 4      // host → client: one AVCC access unit
    case pointer = 5         // client → host
    case scroll = 6          // client → host
    case keyframeRequest = 7 // client → host, empty
    case key = 8             // client → host: on-screen keyboard
    case relativePointer = 9 // client → host: trackpad (moves the Mac's own cursor)
    case refused = 10        // host → client: Refusal (JSON), sent just before the host closes
    case desktops = 11       // host → client: DesktopList (JSON), the desktops of the phone's screen
    case desktopRequest = 12 // client → host: DesktopRequest (JSON), the desktop the phone asks for
    case sound = 13          // host → client: SoundFrame, a stretch of the host's sound
    case displayChoice = 14  // host → client: DisplayChoiceReport (JSON), what the phone's screen shows now
    case displayChoiceRequest = 15   // client → host: DisplayChoiceRequest (JSON), the choice the phone picks
    case displayPicturesRequest = 16 // client → host: DisplayPicturesRequest (JSON), sheet pictures on or off
    case displayPicture = 17 // host → client: DisplayPicture, one small picture for the Displays sheet
    case displayLayout = 18  // host → client: DisplayLayoutReport (JSON), where each Mac screen is in the picture
    case pointerPosition = 19 // host → client: PointerPosition, where the Mac's pointer is in the picture
    case appListRequest = 20 // client → host, empty: the phone's launcher sheet asks for the Mac's apps
    case appList = 21        // host → client: AppList (JSON), the Mac's apps by name
    case appIcon = 22        // host → client: AppIcon, one app's icon
    case appOpenRequest = 23 // client → host: AppOpenRequest (JSON), the app the phone asks the Mac to open
    case appOpenResult = 24  // host → client: AppOpenResult (JSON), whether that app was opened
    case dictatedText = 25   // client → host: DictatedText (JSON), text the Mac types as it is written
    case copyRequest = 26    // client → host, empty: the More menu's Copy asks for the Mac's selected text
    case clipboardText = 27  // host → client: ClipboardText (JSON), that text, or why there is none
}

/// The client's drawable area in device pixels. The host sizes the virtual display from this.
public struct ScreenInfo: Codable, Equatable {
    public var deviceName: String
    public var widthPixels: Int
    public var heightPixels: Int
    public var scale: Double
    public var maxRefreshRate: Int
    public var protocolVersion: Int

    public init(deviceName: String, widthPixels: Int, heightPixels: Int, scale: Double, maxRefreshRate: Int) {
        self.deviceName = deviceName
        self.widthPixels = widthPixels
        self.heightPixels = heightPixels
        self.scale = scale
        self.maxRefreshRate = maxRefreshRate
        self.protocolVersion = Wire.protocolVersion
    }
}

/// Why the host is ending the session, so the client can tell its user instead of just dropping
/// back to its list. It is the one message two builds on different format versions exchange, so
/// every version must keep decoding it: only ever add optional fields.
public struct Refusal: Codable, Equatable {
    public var hostName: String
    /// The format version the host speaks (`Wire.protocolVersion` on its side).
    public var protocolVersion: Int

    public init(hostName: String, protocolVersion: Int = Wire.protocolVersion) {
        self.hostName = hostName
        self.protocolVersion = protocolVersion
    }

    /// What the client shows its user. `thisDevice` is how the client refers to itself in the
    /// middle of a sentence, such as "this iPhone".
    public func message(thisDevice: String, clientVersion: Int = Wire.protocolVersion) -> String {
        if clientVersion < protocolVersion {
            return "Sidecar Mini on \(thisDevice) is older than on \(hostName). Update it on \(thisDevice), then connect again."
        }
        if clientVersion > protocolVersion {
            return "Sidecar Mini on \(hostName) is older than on \(thisDevice). Update it on \(hostName), then connect again."
        }
        return "\(hostName) ended the connection."
    }
}

/// The desktops of the screen the phone shows, in the Mac's order, as the Mac sends them: once
/// the phone's display is ready, then again each time the list changes.
///
/// On the wire: `{"ids":[11,12,13,14],"current":12}`. Desktop N is `ids[N - 1]`. The ids are
/// macOS's own, so moving a desktop changes the list even when the same place stays current.
/// A build that knows this message decodes it strictly, and a list it cannot decode ends the
/// session as a bad hello does, so later versions may only add optional fields.
public struct DesktopList: Codable, Equatable, Sendable {
    public var ids: [UInt64]
    /// The desktop the screen shows now. Nil while it shows something that is not one of
    /// `ids`, such as an app in full screen.
    public var current: UInt64?

    public init(ids: [UInt64], current: UInt64? = nil) {
        self.ids = ids
        self.current = current
    }

    /// The current desktop's number, counted from 1 as in "Desktop 2". Nil when there is no
    /// current desktop or it is not in `ids`.
    public var currentNumber: Int? {
        current.flatMap { ids.firstIndex(of: $0) }.map { $0 + 1 }
    }
}

/// The phone asks the Mac to show one desktop on the phone's screen: sent when a grey tile of
/// the desktop strip is tapped.
///
/// On the wire: `{"id":13}`. The id is the desktop's own, from the `DesktopList` the phone
/// holds, not its number: if a desktop was moved or removed since that list, the Mac still
/// finds the right one or finds none, where a number would name the wrong desktop. The Mac
/// answers with nothing of its own. The phone learns where the Mac is from the next
/// `DesktopList`, so a switch that fails leaves the strip showing the truth.
/// A build that knows this message decodes it strictly, as it does a hello, so later versions
/// may only add optional fields. A build that does not know code 12 skips it.
public struct DesktopRequest: Codable, Equatable, Sendable {
    public var id: UInt64

    public init(id: UInt64) {
        self.id = id
    }
}

/// What the phone's screen shows, as the phone's Displays sheet and the Mac menu's "Use As"
/// name it. On the wire each is its raw value.
public enum DisplayChoice: String, Codable, CaseIterable, Sendable {
    /// Every Mac screen in one picture.
    case all
    /// A copy of the Mac's main display: the Mac menu's "Mirror of Main Display".
    case builtIn
    /// A separate extra screen: the Mac menu's "Extended Display".
    case external

    /// The number that names the choice in a `DisplayPicture`.
    public var pictureCode: UInt8 {
        switch self {
        case .all: 0
        case .builtIn: 1
        case .external: 2
        }
    }

    public init?(pictureCode: UInt8) {
        guard let choice = Self.allCases.first(where: { $0.pictureCode == pictureCode }) else { return nil }
        self = choice
    }
}

/// The choice the Mac applies to the phone's screen now, as the Mac sends it: once the phone's
/// display is ready, then again each time the choice changes, whoever changed it, and after
/// each pick the phone sends, applied or not.
///
/// On the wire: `{"choice":"builtIn"}`. It is what is really so (what macOS says of the phone's
/// display, and whether the Mac is drawing every screen), never what was asked for, so the
/// phone marks a choice only from this message. A build that knows
/// this message decodes it strictly, as it does a hello: a choice it has no name for ends the
/// session, so later versions may only add optional fields. A build that does not know code 14
/// skips it, and its sheet marks no choice.
public struct DisplayChoiceReport: Codable, Equatable, Sendable {
    public var choice: DisplayChoice

    public init(choice: DisplayChoice) {
        self.choice = choice
    }
}

/// The phone asks the Mac for one choice: sent when a choice of the Displays sheet is tapped.
///
/// On the wire: `{"choice":"external"}`. The Mac answers with a `DisplayChoiceReport` of the
/// choice it has afterwards, so a pick the Mac could not apply leaves the sheet marking the
/// truth. A build that knows this message decodes it strictly, so later versions may only add
/// optional fields. A build that does not know code 15 skips it.
public struct DisplayChoiceRequest: Codable, Equatable, Sendable {
    public var choice: DisplayChoice

    public init(choice: DisplayChoice) {
        self.choice = choice
    }
}

/// The phone asks the Mac to start or stop sending the Displays sheet's pictures: on when the
/// sheet opens, off when it closes.
///
/// On the wire: `{"on":true}`. The Mac sends no pictures until it is asked to, and a new
/// session starts with them off. A build that knows this message decodes it strictly, so later
/// versions may only add optional fields. A build that does not know code 16 skips it, and
/// the sheet's pictures stay empty.
public struct DisplayPicturesRequest: Codable, Equatable, Sendable {
    public var on: Bool

    public init(on: Bool) {
        self.on = on
    }
}

/// One small picture for the Displays sheet, as the Mac sends it about once a second while the
/// phone asked for pictures: `which` is the choice it belongs under.
///
/// The format is fixed and is not sent: a JPEG, at most 480 pixels on its longer side. On the
/// wire: `[u8 which][JPEG bytes]`, where which is 0 for All Displays, 1 for Built-in Display
/// and 2 for External Display. A number that names no choice is a bad value. A build that does
/// not know code 17 skips it. A picture in another format takes a new code.
public struct DisplayPicture: Equatable, Sendable {
    /// The longest a picture's longer side is, in pixels.
    public static let longestSide = 480

    public var which: DisplayChoice
    public var jpeg: Data

    public init(which: DisplayChoice, jpeg: Data) {
        self.which = which
        self.jpeg = jpeg
    }
}

/// Where each Mac screen is in the picture while the phone shows every Mac screen at once (All
/// Displays), as the Mac sends it after each layout it starts drawing: when All Displays
/// begins, and again each time a screen is added, removed, moved or resized.
///
/// On the wire: `{"choice":"all","screens":[{"id":1,"x":0,"y":0.18,"width":0.59,"height":0.64},
/// {"id":7,"x":0.59,"y":0.24,"width":0.41,"height":0.5}]}`. `choice` is the choice the layout
/// belongs to. Each screen has macOS's number for it and its rectangle as shares of the
/// picture: `x` and `width` of the picture's width, `y` and `height` of its height, from the
/// top left corner. The Mac alone uses the layout, to draw the picture and to send each touch
/// to the screen under the finger, so the phone needs nothing from this message to show the
/// picture or to send its touches. `DisplayChoiceReport` (code 14) stays the one report of the
/// current choice, and the Mac sends nothing when it stops drawing every screen. A build that
/// knows this message decodes it strictly, so later versions may only add optional fields. A
/// build that does not know code 18 skips it.
public struct DisplayLayoutReport: Codable, Equatable, Sendable {
    public struct Screen: Codable, Equatable, Sendable {
        public var id: UInt32
        public var x: Double
        public var y: Double
        public var width: Double
        public var height: Double

        public init(id: UInt32, x: Double, y: Double, width: Double, height: Double) {
            self.id = id
            self.x = x
            self.y = y
            self.width = width
            self.height = height
        }
    }

    public var choice: DisplayChoice
    public var screens: [Screen]

    public init(choice: DisplayChoice, screens: [Screen]) {
        self.choice = choice
        self.screens = screens
    }
}

/// Where the Mac's pointer is in the picture the phone shows, as the Mac sends it: once the
/// phone's display is ready, then again each time the pointer has moved, whoever moved it (the
/// phone's trackpad, a touch on the picture, or the Mac's own mouse). The phone uses it to keep
/// the pointer in sight while the picture is magnified (`PictureZoom`).
///
/// On the wire: `[f32 x][f32 y]`. 0…1 is inside the picture; below 0 or above 1 the pointer is
/// off the picture on that side. NaN and infinity are refused. `x` is a share of the picture's
/// width from its left edge and `y` of its height from its top, as in `PointerEvent`, and the
/// Mac sends the numbers as they are, never moved to the nearest edge, so the phone can tell a
/// pointer on another screen from one at the picture's edge. A build that does not know code
/// 19 skips it, so an older phone zooms without following the pointer.
public struct PointerPosition: Equatable, Sendable {
    public var x: Float
    public var y: Float

    public init(x: Float, y: Float) {
        self.x = x
        self.y = y
    }

    /// Whether the pointer is on the picture: both numbers 0…1, the edges included.
    public var isInPicture: Bool {
        (0...1).contains(x) && (0...1).contains(y)
    }

    /// The same two numbers as a place in the picture; nil when the pointer is not in it.
    public var place: CGPoint? {
        isInPicture ? CGPoint(x: CGFloat(x), y: CGFloat(y)) : nil
    }
}

/// One app on the Mac, as the phone's launcher sheet lists it.
///
/// `id` is the app's real place on the Mac, such as "/Applications/Safari.app", with every
/// link followed to the app it points to. So two apps with one name stay apart, and the Mac can
/// check an id the phone sends back against the list it sent. `name` is what the sheet shows
/// under the icon.
public struct MacApp: Codable, Equatable, Hashable, Sendable {
    public var id: String
    public var name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

/// The Mac's apps, as the Mac sends them each time the phone asks (code 20): every name in one
/// message, before any icon, so the launcher sheet can list the apps at once.
///
/// On the wire: `{"hostName":"Sallvain's MacBook Pro","apps":[{"id":"/Applications/Safari.app",
/// "name":"Safari"}]}`. `hostName` is the Mac's name for the sheet's title, "Apps on …"; it may
/// be left out. The apps are in the order the Mac found them: the phone sorts them. An empty
/// `apps` is an answer too: the Mac has none. A build that knows this message decodes it
/// strictly, as it does a hello, so later versions may only add optional fields. A build that
/// does not know code 21 skips it.
public struct AppList: Codable, Equatable, Sendable {
    public var hostName: String?
    public var apps: [MacApp]

    public init(hostName: String? = nil, apps: [MacApp]) {
        self.hostName = hostName
        self.apps = apps
    }
}

/// One app's icon, as the Mac sends it after the names (code 21): each icon once a session, one
/// message an icon, and only while little is waiting to be sent, so the picture keeps moving.
///
/// The format is fixed and is not sent: a PNG, at most 180 pixels a side. On the wire:
/// `[u16 id length][id, UTF-8][PNG bytes]`, where id is the app's `MacApp.id`. An id that is
/// not UTF-8 is a bad value. An id may be empty. One longer than 65,535 bytes does not fit the
/// length and is cut after the last whole letter that does; no place on a Mac is that long
/// (macOS stops at 1,024). A build that does not know code 22 skips it. An icon in another
/// format takes a new code.
public struct AppIcon: Equatable, Sendable {
    /// The most pixels an icon has on each side.
    public static let longestSide = 180

    public var id: String
    public var png: Data

    public init(id: String, png: Data) {
        self.id = id
        self.png = png
    }
}

/// The phone asks the Mac to open one app, or to bring it forward when it is open already: sent
/// when an app in the launcher sheet is tapped.
///
/// On the wire: `{"id":"/Applications/Safari.app"}`. The id is the app's `MacApp.id` from the
/// list the Mac sent. The Mac opens only an app whose id is in the list it last sent this
/// phone, and always answers with an `AppOpenResult`. A build that knows this message decodes
/// it strictly, so later versions may only add optional fields. A build that does not know
/// code 23 skips it.
public struct AppOpenRequest: Codable, Equatable, Sendable {
    public var id: String

    public init(id: String) {
        self.id = id
    }
}

/// The Mac's answer to each `AppOpenRequest`: whether the app was opened.
///
/// On the wire: `{"id":"/Applications/Safari.app","opened":false}`. `id` is the id the phone
/// asked for. `opened` is true when the app opened or came forward, also when its window could
/// not be moved to the phone's screen; false when it could not be opened, or when its id is not
/// in the list the Mac last sent this phone. The phone shows "Couldn't open …" only for false.
/// A build that knows this message decodes it strictly, so later versions may only add optional
/// fields. A build that does not know code 24 skips it.
public struct AppOpenResult: Codable, Equatable, Sendable {
    public var id: String
    public var opened: Bool

    public init(id: String, opened: Bool) {
        self.id = id
        self.opened = opened
    }
}

/// Text the phone asks the Mac to type where its text cursor is, character for character: sent
/// for each phrase the phone's dictation hears (`DictationSession`).
///
/// On the wire: `{"text":"Ça va? Ünïcödé, 東京."}`, as UTF-8. The text is typed as it is
/// written, whatever keyboard layout the Mac uses, and a line break in it is a press of
/// Return (`DictationTyping`). The key message (code 8) cannot carry it: that one sends key
/// codes, which the Mac's layout turns into characters. The Mac answers with nothing. A build
/// that knows this message decodes it strictly, so later versions may only add optional
/// fields. A build that does not know code 25 skips it and types nothing.
public struct DictatedText: Codable, Equatable, Sendable {
    public var text: String

    public init(text: String) {
        self.text = text
    }
}

/// The Mac's answer to a Copy request (code 26, which is empty): the text the Mac copied, or
/// the reason there is none.
///
/// On the wire: `{"text":"Bring the quarterly numbers"}` with text, as UTF-8, and
/// `{"reason":"nothingSelected"}` without. `reason` is one of `Reason`'s three words. The Mac
/// sends at most `TextLimit.bytes` of text and never text its clipboard marks as a secret
/// (`MacCopy`). The phone acts on this message only while a Copy of its own waits for it
/// (`PhoneCopy`). A build that knows this message decodes it strictly, so later versions may
/// only add optional fields; a reason this build does not know reads as nothing selected. A
/// build that does not know code 27 skips it.
public struct ClipboardText: Codable, Equatable, Sendable {
    /// Why the Mac sent no text.
    public enum Reason: String, CaseIterable, Sendable {
        /// The Mac's clipboard did not change after ⌘C, or changed to something that is not text.
        case nothingSelected
        /// The clipboard marks the text as a secret, as password managers do. It stays on the Mac.
        case secret
        /// The text is more than `TextLimit.bytes` long.
        case tooLarge
    }

    public var text: String?
    public var reason: String?

    public init(text: String) {
        self.text = text
        self.reason = nil
    }

    public init(reason: Reason) {
        self.text = nil
        self.reason = reason.rawValue
    }

    public init(text: String?, reason: String?) {
        self.text = text
        self.reason = reason
    }
}

public enum PointerPhase: UInt8 {
    case hover = 0, down = 1, drag = 2, up = 3
}

public enum PointerButton: UInt8 {
    case left = 0, right = 1
}

/// `x` and `y` are 0...1 across the shared display, so neither side needs the other's resolution.
public struct PointerEvent: Equatable {
    public var phase: PointerPhase
    public var button: PointerButton
    public var x: Float
    public var y: Float

    public init(phase: PointerPhase, button: PointerButton = .left, x: Float, y: Float) {
        self.phase = phase
        self.button = button
        self.x = x
        self.y = y
    }
}

/// Scroll distance in points; positive `dy` scrolls content down (natural direction).
public struct ScrollEvent: Equatable {
    public var dx: Float
    public var dy: Float

    public init(dx: Float, dy: Float) {
        self.dx = dx
        self.dy = dy
    }
}

extension Float {
    /// The nearest whole number that `T` can hold: a value past either end becomes `T.max` or
    /// `T.min`, and NaN becomes 0. Plain `T(value)` crashes on all of those, and scroll and
    /// trackpad distances arrive from the other device.
    public func clamped<T: FixedWidthInteger>(to _: T.Type) -> T {
        guard !isNaN else { return 0 }
        let whole = rounded()
        // `Float(T.max)` rounds up to one past `T.max` for the wide integer types, hence `>=`.
        if whole >= Float(T.max) { return .max }
        if whole <= Float(T.min) { return .min }
        return T(whole)
    }
}

public struct KeyModifiers: OptionSet, Equatable {
    public let rawValue: UInt8
    public init(rawValue: UInt8) { self.rawValue = rawValue }

    public static let shift = KeyModifiers(rawValue: 1 << 0)
    public static let control = KeyModifiers(rawValue: 1 << 1)
    public static let option = KeyModifiers(rawValue: 1 << 2)
    public static let command = KeyModifiers(rawValue: 1 << 3)
    public static let function = KeyModifiers(rawValue: 1 << 4)
}

/// A key on the phone's keyboard, as a macOS virtual key code (see `MacKey`).
/// The Mac's current input source turns it into a character, like a hardware keyboard.
public struct KeyEvent: Equatable {
    public var keyCode: UInt16
    public var isDown: Bool
    public var isRepeat: Bool
    public var modifiers: KeyModifiers

    public init(keyCode: UInt16, isDown: Bool, isRepeat: Bool = false, modifiers: KeyModifiers = []) {
        self.keyCode = keyCode
        self.isDown = isDown
        self.isRepeat = isRepeat
        self.modifiers = modifiers
    }
}

public enum RelativePointerKind: UInt8 {
    case move = 0, down = 1, up = 2
}

/// Trackpad input: moves or clicks the Mac's cursor wherever it is, on any display.
/// `dx`/`dy` are in Mac points, already accelerated by the client.
public struct RelativePointerEvent: Equatable {
    public var kind: RelativePointerKind
    public var button: PointerButton
    public var dx: Float
    public var dy: Float
    public var modifiers: KeyModifiers

    public init(kind: RelativePointerKind, button: PointerButton = .left, dx: Float = 0, dy: Float = 0,
                modifiers: KeyModifiers = []) {
        self.kind = kind
        self.button = button
        self.dx = dx
        self.dy = dy
        self.modifiers = modifiers
    }
}

public struct VideoFormat: Equatable {
    public var sps: Data
    public var pps: Data

    public init(sps: Data, pps: Data) {
        self.sps = sps
        self.pps = pps
    }
}

public struct VideoFrame: Equatable {
    /// Host clock, nanoseconds. Only meaningful when compared with other host timestamps.
    public var captureTime: UInt64
    public var isKeyframe: Bool
    /// AVCC: NAL units each prefixed with a 4-byte big-endian length.
    public var data: Data

    public init(captureTime: UInt64, isKeyframe: Bool, data: Data) {
        self.captureTime = captureTime
        self.isKeyframe = isKeyframe
        self.data = data
    }
}

/// A stretch of the Mac's sound, as the Mac sends it while Share sound is on: about 20 ms at a
/// time, one message after another with no gap between them.
///
/// The format is fixed and is not sent: 48 kHz, stereo, 16-bit signed whole numbers,
/// little-endian, left then right for each moment of sound (4 bytes a moment). On the wire:
/// `[u64 captureTime][pcm]`. A build that does not know code 13 skips it, so an older phone shows
/// the picture and stays silent. Sound in another format, such as a compressed one, takes a new
/// code.
public struct SoundFrame: Equatable {
    public static let sampleRate = 48_000
    public static let channels = 2
    /// One moment of sound: a 16-bit number for the left ear and one for the right.
    public static let bytesPerSample = 4

    /// When the first moment of `pcm` was captured: host clock, nanoseconds, the same clock as
    /// `VideoFrame.captureTime`, so the phone can play the sound with the picture captured with it.
    public var captureTime: UInt64
    public var pcm: Data

    public init(captureTime: UInt64, pcm: Data) {
        self.captureTime = captureTime
        self.pcm = pcm
    }

    /// How many moments of sound `pcm` holds; bytes left over at its end are not counted.
    public var sampleCount: Int { pcm.count / Self.bytesPerSample }
    /// How long `pcm` plays, in seconds.
    public var duration: Double { Double(sampleCount) / Double(Self.sampleRate) }
}

public enum Message: Equatable {
    case hello(ScreenInfo)
    case screenChanged(ScreenInfo)
    case videoFormat(VideoFormat)
    case videoFrame(VideoFrame)
    case pointer(PointerEvent)
    case scroll(ScrollEvent)
    case keyframeRequest
    case key(KeyEvent)
    case relativePointer(RelativePointerEvent)
    case refused(Refusal)
    case desktops(DesktopList)
    case desktopRequest(DesktopRequest)
    case sound(SoundFrame)
    case displayChoice(DisplayChoiceReport)
    case displayChoiceRequest(DisplayChoiceRequest)
    case displayPicturesRequest(DisplayPicturesRequest)
    case displayPicture(DisplayPicture)
    case displayLayout(DisplayLayoutReport)
    case pointerPosition(PointerPosition)
    case appListRequest
    case appList(AppList)
    case appIcon(AppIcon)
    case appOpenRequest(AppOpenRequest)
    case appOpenResult(AppOpenResult)
    case dictatedText(DictatedText)
    case copyRequest
    case clipboardText(ClipboardText)
}

public enum WireError: Error, Equatable {
    case truncated
    case badValue
    case badLength(Int)
}

extension Message {
    public func encoded() -> (MessageType, Data) {
        var w = ByteWriter()
        switch self {
        case .hello(let info):
            return (.hello, (try? JSONEncoder().encode(info)) ?? Data())
        case .screenChanged(let info):
            return (.screenChanged, (try? JSONEncoder().encode(info)) ?? Data())
        case .videoFormat(let f):
            w.u16(UInt16(f.sps.count)); w.bytes(f.sps)
            w.u16(UInt16(f.pps.count)); w.bytes(f.pps)
            return (.videoFormat, w.data)
        case .videoFrame(let f):
            w.u64(f.captureTime); w.u8(f.isKeyframe ? 1 : 0); w.bytes(f.data)
            return (.videoFrame, w.data)
        case .pointer(let p):
            w.u8(p.phase.rawValue); w.u8(p.button.rawValue); w.f32(p.x); w.f32(p.y)
            return (.pointer, w.data)
        case .scroll(let s):
            w.f32(s.dx); w.f32(s.dy)
            return (.scroll, w.data)
        case .keyframeRequest:
            return (.keyframeRequest, Data())
        case .key(let k):
            w.u16(k.keyCode); w.u8((k.isDown ? 1 : 0) | (k.isRepeat ? 2 : 0)); w.u8(k.modifiers.rawValue)
            return (.key, w.data)
        case .relativePointer(let p):
            w.u8(p.kind.rawValue); w.u8(p.button.rawValue); w.u8(p.modifiers.rawValue); w.f32(p.dx); w.f32(p.dy)
            return (.relativePointer, w.data)
        case .refused(let refusal):
            return (.refused, (try? JSONEncoder().encode(refusal)) ?? Data())
        case .desktops(let list):
            return (.desktops, (try? JSONEncoder().encode(list)) ?? Data())
        case .desktopRequest(let request):
            return (.desktopRequest, (try? JSONEncoder().encode(request)) ?? Data())
        case .sound(let f):
            w.u64(f.captureTime); w.bytes(f.pcm)
            return (.sound, w.data)
        case .displayChoice(let report):
            return (.displayChoice, (try? JSONEncoder().encode(report)) ?? Data())
        case .displayChoiceRequest(let request):
            return (.displayChoiceRequest, (try? JSONEncoder().encode(request)) ?? Data())
        case .displayPicturesRequest(let request):
            return (.displayPicturesRequest, (try? JSONEncoder().encode(request)) ?? Data())
        case .displayPicture(let picture):
            w.u8(picture.which.pictureCode); w.bytes(picture.jpeg)
            return (.displayPicture, w.data)
        case .displayLayout(let report):
            return (.displayLayout, (try? JSONEncoder().encode(report)) ?? Data())
        case .pointerPosition(let p):
            w.f32(p.x); w.f32(p.y)
            return (.pointerPosition, w.data)
        case .appListRequest:
            return (.appListRequest, Data())
        case .appList(let list):
            return (.appList, (try? JSONEncoder().encode(list)) ?? Data())
        case .appIcon(let icon):
            // Cut between letters, never inside one: half a letter is not UTF-8, and the
            // reader refuses that.
            var text = icon.id
            while text.utf8.count > Int(UInt16.max) { text.removeLast() }
            let id = Data(text.utf8)
            w.u16(UInt16(id.count)); w.bytes(id); w.bytes(icon.png)
            return (.appIcon, w.data)
        case .appOpenRequest(let request):
            return (.appOpenRequest, (try? JSONEncoder().encode(request)) ?? Data())
        case .appOpenResult(let result):
            return (.appOpenResult, (try? JSONEncoder().encode(result)) ?? Data())
        case .dictatedText(let text):
            return (.dictatedText, (try? JSONEncoder().encode(text)) ?? Data())
        case .copyRequest:
            return (.copyRequest, Data())
        case .clipboardText(let text):
            return (.clipboardText, (try? JSONEncoder().encode(text)) ?? Data())
        }
    }

    /// Returns nil for message types this build doesn't know, so newer peers can add messages.
    public static func decode(type rawType: UInt8, payload: Data) throws -> Message? {
        guard let type = MessageType(rawValue: rawType) else { return nil }
        var r = ByteReader(payload)
        switch type {
        case .hello:
            return .hello(try JSONDecoder().decode(ScreenInfo.self, from: payload))
        case .screenChanged:
            return .screenChanged(try JSONDecoder().decode(ScreenInfo.self, from: payload))
        case .videoFormat:
            let sps = try r.bytes(Int(r.u16()))
            let pps = try r.bytes(Int(r.u16()))
            return .videoFormat(VideoFormat(sps: sps, pps: pps))
        case .videoFrame:
            let time = try r.u64()
            let flags = try r.u8()
            return .videoFrame(VideoFrame(captureTime: time, isKeyframe: flags & 1 != 0, data: r.rest()))
        case .pointer:
            guard let phase = PointerPhase(rawValue: try r.u8()),
                  let button = PointerButton(rawValue: try r.u8()) else { throw WireError.badValue }
            return .pointer(PointerEvent(phase: phase, button: button, x: try r.finiteF32(), y: try r.finiteF32()))
        case .scroll:
            return .scroll(ScrollEvent(dx: try r.finiteF32(), dy: try r.finiteF32()))
        case .keyframeRequest:
            return .keyframeRequest
        case .key:
            let code = try r.u16()
            let flags = try r.u8()
            return .key(KeyEvent(keyCode: code, isDown: flags & 1 != 0, isRepeat: flags & 2 != 0,
                                 modifiers: KeyModifiers(rawValue: try r.u8())))
        case .relativePointer:
            guard let kind = RelativePointerKind(rawValue: try r.u8()),
                  let button = PointerButton(rawValue: try r.u8()) else { throw WireError.badValue }
            let modifiers = KeyModifiers(rawValue: try r.u8())
            return .relativePointer(RelativePointerEvent(kind: kind, button: button,
                                                         dx: try r.finiteF32(), dy: try r.finiteF32(),
                                                         modifiers: modifiers))
        case .refused:
            return .refused(try JSONDecoder().decode(Refusal.self, from: payload))
        case .desktops:
            return .desktops(try JSONDecoder().decode(DesktopList.self, from: payload))
        case .desktopRequest:
            return .desktopRequest(try JSONDecoder().decode(DesktopRequest.self, from: payload))
        case .sound:
            let time = try r.u64()
            return .sound(SoundFrame(captureTime: time, pcm: r.rest()))
        case .displayChoice:
            return .displayChoice(try JSONDecoder().decode(DisplayChoiceReport.self, from: payload))
        case .displayChoiceRequest:
            return .displayChoiceRequest(try JSONDecoder().decode(DisplayChoiceRequest.self, from: payload))
        case .displayPicturesRequest:
            return .displayPicturesRequest(try JSONDecoder().decode(DisplayPicturesRequest.self, from: payload))
        case .displayPicture:
            guard let which = DisplayChoice(pictureCode: try r.u8()) else { throw WireError.badValue }
            return .displayPicture(DisplayPicture(which: which, jpeg: r.rest()))
        case .displayLayout:
            return .displayLayout(try JSONDecoder().decode(DisplayLayoutReport.self, from: payload))
        case .pointerPosition:
            return .pointerPosition(PointerPosition(x: try r.finiteF32(), y: try r.finiteF32()))
        case .appListRequest:
            // Empty today. Bytes a later version puts in it are not read.
            return .appListRequest
        case .appList:
            return .appList(try JSONDecoder().decode(AppList.self, from: payload))
        case .appIcon:
            let idBytes = try r.bytes(Int(r.u16()))
            guard let id = String(data: idBytes, encoding: .utf8) else { throw WireError.badValue }
            return .appIcon(AppIcon(id: id, png: r.rest()))
        case .appOpenRequest:
            return .appOpenRequest(try JSONDecoder().decode(AppOpenRequest.self, from: payload))
        case .appOpenResult:
            return .appOpenResult(try JSONDecoder().decode(AppOpenResult.self, from: payload))
        case .dictatedText:
            return .dictatedText(try JSONDecoder().decode(DictatedText.self, from: payload))
        case .copyRequest:
            // Empty today. Bytes a later version puts in it are not read.
            return .copyRequest
        case .clipboardText:
            return .clipboardText(try JSONDecoder().decode(ClipboardText.self, from: payload))
        }
    }

    /// The full framed bytes ready to write to a stream.
    public func framed() -> Data {
        let (type, payload) = encoded()
        var w = ByteWriter(capacity: payload.count + 5)
        w.u32(UInt32(payload.count + 1))
        w.u8(type.rawValue)
        w.bytes(payload)
        return w.data
    }
}

struct ByteWriter {
    private(set) var data: Data

    init(capacity: Int = 64) { data = Data(capacity: capacity) }

    mutating func u8(_ v: UInt8) { data.append(v) }
    mutating func u16(_ v: UInt16) { withUnsafeBytes(of: v.bigEndian) { data.append(contentsOf: $0) } }
    mutating func u32(_ v: UInt32) { withUnsafeBytes(of: v.bigEndian) { data.append(contentsOf: $0) } }
    mutating func u64(_ v: UInt64) { withUnsafeBytes(of: v.bigEndian) { data.append(contentsOf: $0) } }
    mutating func f32(_ v: Float) { u32(v.bitPattern) }
    mutating func bytes(_ d: Data) { data.append(d) }
}

struct ByteReader {
    private let data: Data
    private var offset: Int

    init(_ data: Data) {
        self.data = data
        offset = data.startIndex
    }

    private mutating func take(_ n: Int) throws -> Data {
        guard n >= 0, data.endIndex - offset >= n else { throw WireError.truncated }
        defer { offset += n }
        return data[offset..<offset + n]
    }

    private mutating func integer<T: FixedWidthInteger>(_: T.Type) throws -> T {
        try take(MemoryLayout<T>.size).reduce(0) { $0 << 8 | T($1) }
    }

    mutating func u8() throws -> UInt8 { try integer(UInt8.self) }
    mutating func u16() throws -> UInt16 { try integer(UInt16.self) }
    mutating func u32() throws -> UInt32 { try integer(UInt32.self) }
    mutating func u64() throws -> UInt64 { try integer(UInt64.self) }
    mutating func f32() throws -> Float { Float(bitPattern: try u32()) }
    /// A position or distance in an input message. NaN and infinity are refused: no touch produces
    /// them, and the Mac would crash or lose track of the cursor turning them into screen points.
    /// The Mac's pointer position (code 19) is read the same way: the phone places its view by it.
    mutating func finiteF32() throws -> Float {
        let value = try f32()
        guard value.isFinite else { throw WireError.badValue }
        return value
    }
    mutating func bytes(_ n: Int) throws -> Data { Data(try take(n)) }
    mutating func rest() -> Data { Data(data[offset...]) }
}

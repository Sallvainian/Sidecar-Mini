import Foundation

/// macOS virtual key codes (ANSI positions) for the keys the phone keyboard offers.
public enum MacKey {
    public static let a: UInt16 = 0x00, s: UInt16 = 0x01, d: UInt16 = 0x02, f: UInt16 = 0x03
    public static let h: UInt16 = 0x04, g: UInt16 = 0x05, z: UInt16 = 0x06, x: UInt16 = 0x07
    public static let c: UInt16 = 0x08, v: UInt16 = 0x09, b: UInt16 = 0x0B, q: UInt16 = 0x0C
    public static let w: UInt16 = 0x0D, e: UInt16 = 0x0E, r: UInt16 = 0x0F, y: UInt16 = 0x10
    public static let t: UInt16 = 0x11, o: UInt16 = 0x1F, u: UInt16 = 0x20, i: UInt16 = 0x22
    public static let p: UInt16 = 0x23, l: UInt16 = 0x25, j: UInt16 = 0x26, k: UInt16 = 0x28
    public static let n: UInt16 = 0x2D, m: UInt16 = 0x2E
    public static let one: UInt16 = 0x12, two: UInt16 = 0x13, three: UInt16 = 0x14, four: UInt16 = 0x15
    public static let five: UInt16 = 0x17, six: UInt16 = 0x16, seven: UInt16 = 0x1A, eight: UInt16 = 0x1C
    public static let nine: UInt16 = 0x19, zero: UInt16 = 0x1D
    public static let equal: UInt16 = 0x18, minus: UInt16 = 0x1B, rightBracket: UInt16 = 0x1E
    public static let leftBracket: UInt16 = 0x21, quote: UInt16 = 0x27, semicolon: UInt16 = 0x29
    public static let backslash: UInt16 = 0x2A, comma: UInt16 = 0x2B, slash: UInt16 = 0x2C
    public static let period: UInt16 = 0x2F, grave: UInt16 = 0x32
    public static let returnKey: UInt16 = 0x24, tab: UInt16 = 0x30, space: UInt16 = 0x31
    public static let delete: UInt16 = 0x33, escape: UInt16 = 0x35
    public static let command: UInt16 = 0x37, shift: UInt16 = 0x38, option: UInt16 = 0x3A
    public static let control: UInt16 = 0x3B, function: UInt16 = 0x3F
    public static let leftArrow: UInt16 = 0x7B, rightArrow: UInt16 = 0x7C
    public static let downArrow: UInt16 = 0x7D, upArrow: UInt16 = 0x7E
}

/// One key on the phone keyboard.
public struct KeySpec: Equatable {
    public enum Action: Equatable {
        /// Sends `keyCode`. Labels show the shifted form while Shift is active.
        case key(UInt16)
        /// Latches a modifier for the next key (double-tap locks it).
        case modifier(KeyModifiers)
        /// Space: types a space when tapped; touch-and-hold turns the keyboard into a trackpad.
        case space
        /// Up and down arrows stacked in one slot.
        case verticalArrows
    }

    public let label: String
    public let shiftedLabel: String?
    public let action: Action
    /// Width in key units; every row adds up to `KeyboardLayout.rowUnits`.
    public let width: Double

    public init(_ label: String, _ shiftedLabel: String? = nil, _ action: Action, width: Double = 1) {
        self.label = label
        self.shiftedLabel = shiftedLabel
        self.action = action
        self.width = width
    }
}

/// A compact Mac (US ANSI) layout sized for half of a phone screen: five rows of 15 units.
public enum KeyboardLayout {
    public static let rowUnits = 15.0

    private static func letters(_ pairs: [(String, UInt16)]) -> [KeySpec] {
        pairs.map { KeySpec($0.0, $0.0.uppercased(), .key($0.1)) }
    }

    public static let rows: [[KeySpec]] = [
        [KeySpec("`", "~", .key(MacKey.grave)),
         KeySpec("1", "!", .key(MacKey.one)), KeySpec("2", "@", .key(MacKey.two)),
         KeySpec("3", "#", .key(MacKey.three)), KeySpec("4", "$", .key(MacKey.four)),
         KeySpec("5", "%", .key(MacKey.five)), KeySpec("6", "^", .key(MacKey.six)),
         KeySpec("7", "&", .key(MacKey.seven)), KeySpec("8", "*", .key(MacKey.eight)),
         KeySpec("9", "(", .key(MacKey.nine)), KeySpec("0", ")", .key(MacKey.zero)),
         KeySpec("-", "_", .key(MacKey.minus)), KeySpec("=", "+", .key(MacKey.equal)),
         KeySpec("⌫", nil, .key(MacKey.delete), width: 2)],

        [KeySpec("⇥", nil, .key(MacKey.tab), width: 1.5)]
            + letters([("q", MacKey.q), ("w", MacKey.w), ("e", MacKey.e), ("r", MacKey.r), ("t", MacKey.t),
                       ("y", MacKey.y), ("u", MacKey.u), ("i", MacKey.i), ("o", MacKey.o), ("p", MacKey.p)])
            + [KeySpec("[", "{", .key(MacKey.leftBracket)), KeySpec("]", "}", .key(MacKey.rightBracket)),
               KeySpec("\\", "|", .key(MacKey.backslash), width: 1.5)],

        [KeySpec("esc", nil, .key(MacKey.escape), width: 1.75)]
            + letters([("a", MacKey.a), ("s", MacKey.s), ("d", MacKey.d), ("f", MacKey.f), ("g", MacKey.g),
                       ("h", MacKey.h), ("j", MacKey.j), ("k", MacKey.k), ("l", MacKey.l)])
            + [KeySpec(";", ":", .key(MacKey.semicolon)), KeySpec("'", "\"", .key(MacKey.quote)),
               KeySpec("⏎", nil, .key(MacKey.returnKey), width: 2.25)],

        [KeySpec("⇧", nil, .modifier(.shift), width: 2.25)]
            + letters([("z", MacKey.z), ("x", MacKey.x), ("c", MacKey.c), ("v", MacKey.v), ("b", MacKey.b),
                       ("n", MacKey.n), ("m", MacKey.m)])
            + [KeySpec(",", "<", .key(MacKey.comma)), KeySpec(".", ">", .key(MacKey.period)),
               KeySpec("/", "?", .key(MacKey.slash)), KeySpec("⇧", nil, .modifier(.shift), width: 2.75)],

        [KeySpec("fn", nil, .modifier(.function), width: 1.25),
         KeySpec("⌃", nil, .modifier(.control), width: 1.25),
         KeySpec("⌥", nil, .modifier(.option), width: 1.25),
         KeySpec("⌘", nil, .modifier(.command), width: 1.5),
         KeySpec("", nil, .space, width: 5.25),
         KeySpec("⌘", nil, .modifier(.command), width: 1.5),
         KeySpec("←", nil, .key(MacKey.leftArrow)),
         KeySpec("↑↓", nil, .verticalArrows),
         KeySpec("→", nil, .key(MacKey.rightArrow))],
    ]
}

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
    /// The volume keys. A plain key event with these codes changes nothing on the Mac; the Mac
    /// app turns them into the event a real volume key makes (`VolumeKey`).
    public static let volumeUp: UInt16 = 0x48, volumeDown: UInt16 = 0x49
}

/// Which characters each key produces on a US keyboard, and whether Shift is needed.
public enum USKeyMap {
    public static let characters: [Character: (code: UInt16, shift: Bool)] = {
        var map: [Character: (UInt16, Bool)] = [:]
        let letters: [(Character, UInt16)] = [
            ("a", MacKey.a), ("b", MacKey.b), ("c", MacKey.c), ("d", MacKey.d), ("e", MacKey.e), ("f", MacKey.f),
            ("g", MacKey.g), ("h", MacKey.h), ("i", MacKey.i), ("j", MacKey.j), ("k", MacKey.k), ("l", MacKey.l),
            ("m", MacKey.m), ("n", MacKey.n), ("o", MacKey.o), ("p", MacKey.p), ("q", MacKey.q), ("r", MacKey.r),
            ("s", MacKey.s), ("t", MacKey.t), ("u", MacKey.u), ("v", MacKey.v), ("w", MacKey.w), ("x", MacKey.x),
            ("y", MacKey.y), ("z", MacKey.z),
        ]
        for (character, code) in letters {
            map[character] = (code, false)
            map[Character(character.uppercased())] = (code, true)
        }
        // (unshifted, shifted, key)
        let pairs: [(Character, Character, UInt16)] = [
            ("1", "!", MacKey.one), ("2", "@", MacKey.two), ("3", "#", MacKey.three), ("4", "$", MacKey.four),
            ("5", "%", MacKey.five), ("6", "^", MacKey.six), ("7", "&", MacKey.seven), ("8", "*", MacKey.eight),
            ("9", "(", MacKey.nine), ("0", ")", MacKey.zero), ("-", "_", MacKey.minus), ("=", "+", MacKey.equal),
            ("[", "{", MacKey.leftBracket), ("]", "}", MacKey.rightBracket), ("\\", "|", MacKey.backslash),
            (";", ":", MacKey.semicolon), ("'", "\"", MacKey.quote), (",", "<", MacKey.comma),
            (".", ">", MacKey.period), ("/", "?", MacKey.slash), ("`", "~", MacKey.grave),
        ]
        for (plain, shifted, code) in pairs {
            map[plain] = (code, false)
            map[shifted] = (code, true)
        }
        return map
    }()
}

public enum KeyboardLayer: Equatable {
    case letters, numbers, symbols
}

/// One key on the phone keyboard.
public struct KeySpec: Equatable {
    public enum Action: Equatable {
        /// Sends `code` with the active modifiers plus `adding` (e.g. Shift for "!").
        case key(UInt16, adding: KeyModifiers)
        /// Tap: applies to the next key (double-tap locks). Hold: applies while held, like a real keyboard.
        case modifier(KeyModifiers)
        /// Types a space when tapped; touch-and-hold turns the keyboard into a trackpad.
        case space
        case layer(KeyboardLayer)
        /// Empty room, used to center a short row.
        case spacer
    }

    public let label: String
    public let shiftedLabel: String?
    public let action: Action
    /// Width in key units; every row adds up to `KeyboardLayout.rowUnits`.
    public let width: Double
    /// Letters, digits and punctuation look different from function keys like ⇧ or esc.
    public let isCharacter: Bool
    /// Whether the key fills its row's height or is one of two keys stacked in one column.
    public let half: Half

    public enum Half: Equatable {
        case full
        /// The upper key of a stacked pair; the key after it in the row must be `bottom`.
        case top
        /// The lower key of a stacked pair; it shares the column of the `top` key before it.
        case bottom
    }

    public init(_ label: String, shiftedLabel: String? = nil, _ action: Action, width: Double = 1,
                isCharacter: Bool = false, half: Half = .full) {
        self.label = label
        self.shiftedLabel = shiftedLabel
        self.action = action
        self.width = width
        self.isCharacter = isCharacter
        self.half = half
    }

    /// A key that types `character` (US layout). Letters show uppercase while Shift is on.
    public static func character(_ character: Character, width: Double = 1) -> KeySpec {
        guard let mapping = USKeyMap.characters[character] else {
            preconditionFailure("no US key for \(character)")
        }
        let isLetter = character.isLetter
        return KeySpec(String(character), shiftedLabel: isLetter ? character.uppercased() : nil,
                       .key(mapping.code, adding: mapping.shift ? .shift : []), width: width, isCharacter: true)
    }

    public static func named(_ label: String, _ code: UInt16, width: Double = 1, half: Half = .full) -> KeySpec {
        KeySpec(label, .key(code, adding: []), width: width, half: half)
    }

    public static func spacer(_ width: Double) -> KeySpec {
        KeySpec("", .spacer, width: width)
    }
}

/// A compact US layout for the laptop deck: three character rows and a bottom row that ends
/// with the arrow keys, each 10 units wide. Numbers and symbols live on their own layers. esc and
/// tab are on the deck's button row (`DeckButton`), not here.
public enum KeyboardLayout {
    public static let rowUnits = 10.0

    /// How many units a row takes across. The lower key of a stacked pair shares the column of
    /// the upper key before it, so it adds nothing.
    public static func units(of row: [KeySpec]) -> Double {
        row.reduce(0) { $0 + ($1.half == .bottom ? 0 : $1.width) }
    }

    private static func characters(_ string: String) -> [KeySpec] {
        string.map { KeySpec.character($0) }
    }

    private static func bottomRow(switchTo layer: KeyboardLayer, label: String) -> [KeySpec] {
        [KeySpec(label, .layer(layer), width: 1.1),
         KeySpec("⌃", .modifier(.control), width: 0.85),
         KeySpec("⌥", .modifier(.option), width: 0.85),
         KeySpec("⌘", .modifier(.command), width: 0.95),
         KeySpec("space", .space, width: 2.9),
         .named("⏎", MacKey.returnKey, width: 1.35),
         .named("←", MacKey.leftArrow, width: 0.65),
         // ↑ sits above ↓ in one column.
         .named("↑", MacKey.upArrow, width: 0.7, half: .top),
         .named("↓", MacKey.downArrow, width: 0.7, half: .bottom),
         .named("→", MacKey.rightArrow, width: 0.65)]
    }

    public static func rows(for layer: KeyboardLayer) -> [[KeySpec]] {
        switch layer {
        case .letters:
            return [
                characters("qwertyuiop"),
                [.spacer(0.5)] + characters("asdfghjkl") + [.spacer(0.5)],
                [KeySpec("⇧", .modifier(.shift), width: 1.5)] + characters("zxcvbnm") + [.named("⌫", MacKey.delete, width: 1.5)],
                bottomRow(switchTo: .numbers, label: "123"),
            ]
        case .numbers:
            return [
                characters("1234567890"),
                characters("-/:;()$&@\""),
                [KeySpec("#+=", .layer(.symbols), width: 1.5)] + characters(".,?!'`~") + [.named("⌫", MacKey.delete, width: 1.5)],
                bottomRow(switchTo: .letters, label: "ABC"),
            ]
        case .symbols:
            return [
                characters("[]{}#%^*+="),
                characters("_\\|<>~`'\":"),
                [KeySpec("123", .layer(.numbers), width: 1.5)] + characters(".,?!&@$") + [.named("⌫", MacKey.delete, width: 1.5)],
                bottomRow(switchTo: .letters, label: "ABC"),
            ]
        }
    }
}

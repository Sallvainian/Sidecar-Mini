import Carbon.HIToolbox
import XCTest
@testable import SidecarKit

final class KeyboardTests: XCTestCase {
    /// Our key codes must match Apple's published virtual key constants.
    func testKeyCodesMatchCarbon() {
        let pairs: [(UInt16, Int)] = [
            (MacKey.a, kVK_ANSI_A), (MacKey.s, kVK_ANSI_S), (MacKey.d, kVK_ANSI_D), (MacKey.f, kVK_ANSI_F),
            (MacKey.h, kVK_ANSI_H), (MacKey.g, kVK_ANSI_G), (MacKey.z, kVK_ANSI_Z), (MacKey.x, kVK_ANSI_X),
            (MacKey.c, kVK_ANSI_C), (MacKey.v, kVK_ANSI_V), (MacKey.b, kVK_ANSI_B), (MacKey.q, kVK_ANSI_Q),
            (MacKey.w, kVK_ANSI_W), (MacKey.e, kVK_ANSI_E), (MacKey.r, kVK_ANSI_R), (MacKey.y, kVK_ANSI_Y),
            (MacKey.t, kVK_ANSI_T), (MacKey.o, kVK_ANSI_O), (MacKey.u, kVK_ANSI_U), (MacKey.i, kVK_ANSI_I),
            (MacKey.p, kVK_ANSI_P), (MacKey.l, kVK_ANSI_L), (MacKey.j, kVK_ANSI_J), (MacKey.k, kVK_ANSI_K),
            (MacKey.n, kVK_ANSI_N), (MacKey.m, kVK_ANSI_M),
            (MacKey.one, kVK_ANSI_1), (MacKey.two, kVK_ANSI_2), (MacKey.three, kVK_ANSI_3), (MacKey.four, kVK_ANSI_4),
            (MacKey.five, kVK_ANSI_5), (MacKey.six, kVK_ANSI_6), (MacKey.seven, kVK_ANSI_7), (MacKey.eight, kVK_ANSI_8),
            (MacKey.nine, kVK_ANSI_9), (MacKey.zero, kVK_ANSI_0),
            (MacKey.equal, kVK_ANSI_Equal), (MacKey.minus, kVK_ANSI_Minus), (MacKey.rightBracket, kVK_ANSI_RightBracket),
            (MacKey.leftBracket, kVK_ANSI_LeftBracket), (MacKey.quote, kVK_ANSI_Quote), (MacKey.semicolon, kVK_ANSI_Semicolon),
            (MacKey.backslash, kVK_ANSI_Backslash), (MacKey.comma, kVK_ANSI_Comma), (MacKey.slash, kVK_ANSI_Slash),
            (MacKey.period, kVK_ANSI_Period), (MacKey.grave, kVK_ANSI_Grave),
            (MacKey.returnKey, kVK_Return), (MacKey.tab, kVK_Tab), (MacKey.space, kVK_Space), (MacKey.delete, kVK_Delete),
            (MacKey.escape, kVK_Escape), (MacKey.command, kVK_Command), (MacKey.shift, kVK_Shift), (MacKey.option, kVK_Option),
            (MacKey.control, kVK_Control), (MacKey.function, kVK_Function),
            (MacKey.leftArrow, kVK_LeftArrow), (MacKey.rightArrow, kVK_RightArrow),
            (MacKey.downArrow, kVK_DownArrow), (MacKey.upArrow, kVK_UpArrow),
        ]
        for (ours, apple) in pairs {
            XCTAssertEqual(Int(ours), apple)
        }
    }

    func testEveryRowFillsTheWidth() {
        for layer in [KeyboardLayer.letters, .numbers, .symbols] {
            for (index, row) in KeyboardLayout.rows(for: layer).enumerated() {
                XCTAssertEqual(row.reduce(0) { $0 + $1.width }, KeyboardLayout.rowUnits, accuracy: 0.001, "\(layer) row \(index)")
            }
        }
    }

    func testCharactersUseUSKeys() {
        XCTAssertEqual(KeySpec.character("!").action, .key(MacKey.one, adding: .shift))
        XCTAssertEqual(KeySpec.character("q").action, .key(MacKey.q, adding: []))
        XCTAssertEqual(KeySpec.character("\"").action, .key(MacKey.quote, adding: .shift))
        XCTAssertEqual(KeySpec.character("q").shiftedLabel, "Q")
    }

    func testInputMessagesRoundTrip() throws {
        for message: Message in [
            .key(KeyEvent(keyCode: MacKey.c, isDown: true, isRepeat: true, modifiers: [.command, .shift])),
            .relativePointer(RelativePointerEvent(kind: .move, dx: -12.5, dy: 3, modifiers: [.option])),
            .relativePointer(RelativePointerEvent(kind: .down, button: .right)),
        ] {
            let (type, payload) = message.encoded()
            XCTAssertEqual(try Message.decode(type: type.rawValue, payload: payload), message)
        }
    }
}

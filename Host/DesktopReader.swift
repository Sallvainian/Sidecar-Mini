import ApplicationServices
import Darwin
import SidecarKit

/// Asks macOS about its desktops for the rules in `SidecarKit/DesktopRules.swift`, which decide
/// what the phone is sent. Nothing is decided here.
///
/// macOS has no public way to list desktops. The two functions that do are private, so no
/// header declares them (`Host/CGVirtualDisplay.h` is for the virtual display only): each is
/// looked up by name whenever it is needed, and they are called only when both were found.
/// UNVERIFIED on a real Mac: that they are present, and that their answer has the shape
/// `DesktopListRule` reads. Finding a function by name does not prove it takes the arguments
/// written here: if a macOS release kept a name and changed its arguments, the call would crash
/// instead of sending nothing. That too is UNVERIFIED.
enum DesktopReader {
    /// `int CGSMainConnectionID(void)`: this app's connection to the window server.
    private typealias MainConnection = @convention(c) () -> Int32
    /// `CFArrayRef CGSCopyManagedDisplaySpaces(int connection)`: every screen's desktops. The
    /// caller owns the array.
    private typealias CopySpaces = @convention(c) (Int32) -> Unmanaged<CFArray>?

    /// What the rules may ask about the phone's display `displayID`.
    static func source(for displayID: CGDirectDisplayID) -> DesktopSource {
        DesktopSource(
            hasFunction: { lookUp($0) != nil },
            description: {
                guard let main = lookUp(DesktopFunctions.mainConnection),
                      let copy = lookUp(DesktopFunctions.copySpaces) else { return nil }
                let connection = unsafeBitCast(main, to: MainConnection.self)()
                let spaces = unsafeBitCast(copy, to: CopySpaces.self)(connection)?.takeRetainedValue()
                return spaces as? [[String: Any]]
            },
            screen: {
                let mirrored = CGDisplayMirrorsDisplay(displayID)
                return (identifier(of: displayID), mirrored == kCGNullDirectDisplay ? nil : identifier(of: mirrored))
            })
    }

    /// The function of that name in any library this app has loaded, or nil when there is none.
    private static func lookUp(_ name: String) -> UnsafeMutableRawPointer? {
        // -2 is RTLD_DEFAULT, which Swift does not import: search every loaded library.
        dlsym(UnsafeMutableRawPointer(bitPattern: -2), name)
    }

    /// The identifier macOS's description uses for a screen: the display's UUID as text.
    private static func identifier(of display: CGDirectDisplayID) -> String? {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(display)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String?
    }
}

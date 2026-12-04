import Foundation

/// The Mac's rules for which connection may become the one streaming session.
public enum SessionRules {
    public enum Transport: String {
        case wifi = "Wi-Fi"
        case usb = "USB"
    }

    /// A device that connects over Wi-Fi and then says nothing would otherwise wait here for good.
    public static let maxPending = 4

    /// USB is preferred: a new Wi-Fi connection is refused while the session that is streaming
    /// (`clientTransport`, nil when there is none) runs over USB.
    public static func refusesConnection(over transport: Transport, clientTransport: Transport?) -> Bool {
        transport == .wifi && clientTransport == .usb
    }

    /// USB takes over from Wi-Fi, but never interrupts an existing USB session. Without
    /// Screen Recording every attempt would fail and reconnect in a loop, so wait for it.
    public static func wantsUSBConnection(clientTransport: Transport?, hasScreenRecording: Bool,
                                          captureDenied: Bool) -> Bool {
        clientTransport != .usb && hasScreenRecording && !captureDenied
    }

    /// Which of the connections still in the handshake (`pending`, oldest first) is dropped to
    /// make room for one more: none until the list is full, then the oldest Wi-Fi one. Only Wi-Fi
    /// ones are dropped, as a USB one has a cable and a device entry to release.
    public static func pendingToEvict(_ pending: [Transport]) -> Int? {
        guard pending.count >= maxPending else { return nil }
        return pending.firstIndex(of: .wifi)
    }

    /// Seconds before the cable is tried again after a version refusal. Only installing an app
    /// fixes it, and every try makes the phone show the reason again; replugging tries at once.
    public static let versionRetryPause: TimeInterval = 300

    /// Whether a new connection over `transport` may put "Connecting…" on the status line. The
    /// cable reconnects by itself, so it must not wipe the reason the last session ended
    /// (`failureShown`); a Wi-Fi connection is somebody asking to connect, so it may.
    public static func showsConnecting(over transport: Transport, failureShown: Bool) -> Bool {
        transport == .wifi || !failureShown
    }

    /// The status line for a phone whose format version (`ScreenInfo.protocolVersion`) differs
    /// from this Mac's: it names the side with the lower number as the one to update. Nil when
    /// the two match and the session may go ahead.
    public static func versionRefusal(phoneVersion: Int, deviceName: String,
                                      macVersion: Int = Wire.protocolVersion) -> String? {
        if phoneVersion < macVersion { return "\(deviceName) needs a newer Sidecar Mini" }
        if phoneVersion > macVersion { return "This Mac needs a newer Sidecar Mini" }
        return nil
    }
}

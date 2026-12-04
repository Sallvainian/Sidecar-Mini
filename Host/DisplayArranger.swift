import AppKit
import Combine
import CoreGraphics
import SidecarKit

/// Reads and changes where displays sit relative to each other, the same arrangement
/// System Settings → Displays edits. Coordinates are global points; the main display is at (0, 0).
@MainActor
final class DisplayArranger: ObservableObject {
    struct Display: Identifiable, Equatable {
        let id: CGDirectDisplayID
        let name: String
        let frame: CGRect
        let isMain: Bool
    }

    @Published private(set) var displays: [Display] = []
    /// The display the user may drag (ours). Others stay put.
    @Published var movableID: CGDirectDisplayID?

    private var timer: Timer?

    func startWatching() {
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    func stopWatching() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        var count: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &count)
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetActiveDisplayList(count, &ids, &count)
        let names = Dictionary(NSScreen.screens.compactMap { screen -> (CGDirectDisplayID, String)? in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
            return (CGDirectDisplayID(number.uint32Value), screen.localizedName)
        }, uniquingKeysWith: { first, _ in first })
        let updated = ids.prefix(Int(count))
            // A mirrored display shares its frame with the one it mirrors; show only the source.
            .filter { CGDisplayMirrorsDisplay($0) == kCGNullDirectDisplay }
            .map { Display(id: $0, name: names[$0] ?? "Display \($0)", frame: CGDisplayBounds($0), isMain: CGDisplayIsMain($0) != 0) }
        if updated != displays { displays = updated }
    }

    /// Where `frame` would land if dropped at `origin`: flush against the nearest edge of
    /// another display, overlapping it by at least a little so macOS keeps them adjacent.
    func snappedOrigin(for id: CGDirectDisplayID, proposed origin: CGPoint) -> CGPoint {
        guard let moving = displays.first(where: { $0.id == id }) else { return origin }
        return DisplaySnapping.snappedOrigin(moving: moving.frame,
                                             others: displays.filter { $0.id != id }.map { $0.frame },
                                             proposed: origin)
    }

    /// Moves a display and saves the arrangement so macOS keeps it next time.
    @discardableResult
    func move(_ id: CGDirectDisplayID, to origin: CGPoint) -> Bool {
        var config: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&config) == .success, let config else { return false }
        guard CGConfigureDisplayOrigin(config, id, Int32(origin.x), Int32(origin.y)) == .success else {
            CGCancelDisplayConfiguration(config)
            return false
        }
        let ok = CGCompleteDisplayConfiguration(config, .permanently) == .success
        refresh()
        return ok
    }
}

import AppKit
import ApplicationServices
import SidecarKit

/// What the launcher asks of macOS: which apps are in the Applications folders, each app's
/// icon, opening an app, and putting its front window on the screen the phone shows. Every
/// decision is `AppLauncherMacRules`' (in `SidecarKit`, tested there); this file only asks
/// macOS and does what those rules say, with public calls alone: `FileManager`, `NSWorkspace`
/// and the Accessibility API (`AXUIElement`).
///
/// UNVERIFIED on a real Mac: nothing here is run by any test. It is compiled, and that is all.
enum MacAppLauncher {
    // MARK: - Which apps

    /// Every entry in the Mac's Applications folders that is an app or leads to one, and
    /// Finder, for `AppLauncherMacRules.listed` to choose from. The folders are read on
    /// another thread, so the picture and the phone's touches go on meanwhile.
    /// UNVERIFIED on a real Mac.
    static func findApps() async -> [AppLauncherMacRules.Found] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return await Task.detached(priority: .userInitiated) { scan(home: home) }.value
    }

    /// Looks through the folders `AppLauncherMacRules.folders` names, subfolders too, without
    /// looking inside any app. UNVERIFIED on a real Mac.
    private static func scan(home: String) -> [AppLauncherMacRules.Found] {
        let files = FileManager.default
        var found: [AppLauncherMacRules.Found] = []
        // Finder is in none of the folders.
        if files.fileExists(atPath: AppLauncherMacRules.finder) {
            found.append(entry(at: URL(fileURLWithPath: AppLauncherMacRules.finder), in: nil))
        }
        let keys: [URLResourceKey] = [.isAliasFileKey, .isSymbolicLinkKey]
        for folder in AppLauncherMacRules.folders(home: home) {
            let root = URL(fileURLWithPath: folder, isDirectory: true)
            guard let walk = files.enumerator(at: root, includingPropertiesForKeys: keys,
                                              options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { continue }
            for case let url as URL in walk {
                let isApp = url.pathExtension.lowercased() == "app"
                // Never inside an app: what is in there is the app's own.
                if isApp { walk.skipDescendants() }
                let values = try? url.resourceValues(forKeys: Set(keys))
                let isLink = values?.isAliasFile == true || values?.isSymbolicLink == true
                guard isApp || isLink else { continue }
                found.append(entry(at: url, in: folder))
            }
        }
        return found
    }

    /// One entry as the rules want it: where it was found, the real place it leads to with
    /// every alias and link followed, and the name macOS shows for what is there.
    private static func entry(at url: URL, in folder: String?) -> AppLauncherMacRules.Found {
        // An alias is a small file that points somewhere; a link is followed the same way.
        // Neither is followed onto a disk that is not connected, and nothing is asked on screen.
        let pointed = (try? URL(resolvingAliasFileAt: url, options: [.withoutUI, .withoutMounting])) ?? url
        let real = pointed.resolvingSymlinksInPath().path
        return AppLauncherMacRules.Found(folder: folder, path: url.path, realPath: real,
                                         displayName: FileManager.default.displayName(atPath: real))
    }

    // MARK: - Icons

    /// An app's icon as a PNG, `AppIcon.longestSide` pixels on each side; nil when it could not
    /// be drawn. Drawn on the main thread, where AppKit's drawing belongs: the caller draws one
    /// icon at a time and lets other work run between two. UNVERIFIED on a real Mac.
    @MainActor
    static func iconPNG(forAppAt path: String) -> Data? {
        let side = AppIcon.longestSide
        let icon = NSWorkspace.shared.icon(forFile: path)
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
                                            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }
        // One point a pixel, whatever screen the Mac has.
        bitmap.size = NSSize(width: side, height: side)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        context.imageInterpolation = .high
        icon.draw(in: NSRect(x: 0, y: 0, width: side, height: side), from: .zero, operation: .copy, fraction: 1)
        context.flushGraphics()
        NSGraphicsContext.restoreGraphicsState()
        return bitmap.representation(using: .png, properties: [:])
    }

    // MARK: - Opening

    /// Asks macOS to open the app at `path`, or to bring it forward when it is open already.
    /// Returns the number macOS gives the running app (its process id), nil when macOS could
    /// not open it. UNVERIFIED on a real Mac.
    static func open(appAt path: String) async -> pid_t? {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        return await withCheckedContinuation { continuation in
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: path), configuration: configuration) { app, error in
                if let error {
                    log.notice("launcher: macOS could not open \(path, privacy: .public): \(error.localizedDescription, privacy: .public)")
                }
                continuation.resume(returning: app?.processIdentifier)
            }
        }
    }

    // MARK: - The front window

    /// How long a newly opened app is given to show a window, and how often it is asked.
    private static let windowWait: Duration = .seconds(3)
    private static let windowPoll: Duration = .milliseconds(100)
    /// How long one question to the other app may take before it counts as unanswered, in
    /// seconds, so an app that hangs holds nothing up for long.
    private static let answerWait: Float = 1

    /// Puts the front window of the app with process id `pid` in `area`, a part of a screen in
    /// points from the main screen's top-left corner, and raises it. Where it goes is
    /// `AppLauncherMacRules.placement`'s decision. Returns whether the window's middle is in the
    /// area afterwards; false also when the app showed no window in time or the Mac app may
    /// not move other apps' windows (the Accessibility permission). Runs off the main thread:
    /// the other app is asked and may be slow to answer. UNVERIFIED on a real Mac.
    static func bringFrontWindow(of pid: pid_t, onto area: CGRect) async -> Bool {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, answerWait)
        // A newly opened app has no window at once.
        let deadline = ContinuousClock.now + windowWait
        var window = frontWindow(of: app)
        while window == nil, ContinuousClock.now < deadline, !Task.isCancelled {
            try? await Task.sleep(for: windowPoll)
            window = frontWindow(of: app)
        }
        guard let window else { return false }
        // The limit set on the app does not hold for its window: each has its own.
        AXUIElementSetMessagingTimeout(window, answerWait)
        guard let frame = frame(of: window) else { return false }
        if case .moves(let corner) = AppLauncherMacRules.placement(of: frame, in: area) {
            var corner = corner
            if let value = AXValueCreate(.cgPoint, &corner) {
                AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, value)
            }
        }
        AXUIElementPerformAction(window, kAXRaiseAction as CFString)
        // What is so now, not what was asked for: some windows refuse to be moved.
        guard let now = self.frame(of: window) else { return false }
        return area.contains(CGPoint(x: now.midX, y: now.midY))
    }

    /// The app's front window: the one that has the keyboard, else its main one, else the
    /// first it lists. Nil when it has none or does not answer.
    private static func frontWindow(of app: AXUIElement) -> AXUIElement? {
        for attribute in [kAXFocusedWindowAttribute, kAXMainWindowAttribute] {
            if let value = value(of: attribute, in: app), CFGetTypeID(value) == AXUIElementGetTypeID() {
                return (value as! AXUIElement)
            }
        }
        return (value(of: kAXWindowsAttribute, in: app) as? [AXUIElement])?.first
    }

    /// Where a window is and how large, in points from the main screen's top-left corner.
    private static func frame(of window: AXUIElement) -> CGRect? {
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard let position = value(of: kAXPositionAttribute, in: window), CFGetTypeID(position) == AXValueGetTypeID(),
              AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              let extent = value(of: kAXSizeAttribute, in: window), CFGetTypeID(extent) == AXValueGetTypeID(),
              AXValueGetValue(extent as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    private static func value(of attribute: String, in element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value
    }
}

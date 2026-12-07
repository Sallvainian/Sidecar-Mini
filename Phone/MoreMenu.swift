import SidecarKit
import SwiftUI
import UIKit

/// The More menu's state: whether the panel and the Type box are open, the text being typed,
/// the status bubble, and the Copy that waits for the Mac's answer. `PhoneModel` owns one, as
/// it owns dictation, and it outlives the session: when the connection ends, the panel and the
/// Type box stay, with the text in the box.
///
/// It only carries out what `SidecarKit` decides: which tile is "off" (`MoreItem`), what a
/// Copy's answer means (`PhoneCopy`), whether Paste sends (`PasteRule`), when Done is on
/// (`TypeBoxRule`) and how long the bubble shows (`MoreStatusBubble`).
@MainActor
final class MoreMenuModel: ObservableObject {
    /// Whether the More panel is open: over the deck while the deck shows, floating over the
    /// picture otherwise.
    @Published var showsPanel = false
    /// Whether the Type box is open.
    @Published private(set) var showsTypeBox = false
    /// The text in the Type box. Kept when the box is cancelled and until the app quits;
    /// emptied when Done sends it.
    @Published var draft = ""
    /// The status bubble's message; nil while no bubble shows.
    @Published private(set) var status: MoreStatus?
    /// Whether the Mac's picture is showing, which is what "connected" means for the tiles and
    /// for the Type box's Done. Set by `PhoneModel` on every change.
    @Published private(set) var connected = false

    /// Sends a text to the Mac of the session on screen, which types it. Set by `PhoneModel`.
    var sendText: (DictatedText) -> Void = { _ in }
    /// Asks the Mac of the session on screen for its selected text. Set by `PhoneModel`.
    var sendCopyRequest: () -> Void = {}

    private var copy = PhoneCopy()
    private var bubble = MoreStatusBubble()
    /// Looks at the Copy's wait and the bubble's time ten times a second while either runs.
    private var timer: DispatchSourceTimer?

    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// The Mac's picture began or stopped showing. A Copy that waited when it stopped is over:
    /// the Mac didn't answer.
    func setConnected(_ connected: Bool) {
        guard connected != self.connected else { return }
        self.connected = connected
        if !connected { connectionEnded() }
    }

    /// The session on screen ended or another took its place: a Copy that waited for its Mac
    /// gets no answer.
    func connectionEnded() {
        if let outcome = copy.connectionEnded() { finish(outcome) }
    }

    /// A finger lifted on a tile. An "off" tile does nothing, and an item that is not built
    /// has nothing to do.
    func tap(_ item: MoreItem) {
        guard !item.isOff(connected: connected) else { return }
        switch item {
        case .type:
            showsPanel = false
            showsTypeBox = true
        case .copy:
            showsPanel = false
            copy.begin(at: now)
            show(.copying)
            sendCopyRequest()
        case .paste:
            showsPanel = false
            // After the panel's 0.25 s close is over: reading the clipboard can make iOS ask
            // "Allow Paste", and the app stands still until that is answered.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                MainActor.assumeIsolated { self?.paste() }
            }
        case .apps, .dictate, .history, .send, .display, .quality, .siri:
            break
        }
    }

    /// The Mac's answer to a Copy request arrived. With no Copy waiting it is not acted on:
    /// nothing reaches the phone's clipboard and no bubble shows.
    func clipboardText(_ reply: ClipboardText) {
        if let outcome = copy.answered(reply) { finish(outcome) }
    }

    /// Done in the Type box: the whole text goes to the Mac in one message, the box closes
    /// and the text is gone from it. While Done is "off" nothing happens.
    func typeDone() {
        guard TypeBoxRule.state(text: draft, connected: connected).doneIsOn else { return }
        sendText(DictatedText(text: draft))
        draft = ""
        showsTypeBox = false
    }

    /// Cancel, or a swipe down on the Type box: it closes, nothing is sent and the text is
    /// kept for the next time.
    func typeCancel() {
        showsTypeBox = false
    }

    /// The status bubble was tapped: it goes at once.
    func hideStatus() {
        bubble.hide()
        refresh()
    }

    /// Paste: the phone's clipboard text goes to the Mac in one message. Whether the clipboard
    /// holds text is asked first, which iOS answers without a question to the user, so an
    /// empty clipboard is never read.
    private func paste() {
        // The Mac's picture stopped while the panel closed: nothing can be pasted, so the
        // clipboard is not read and iOS asks nothing.
        guard connected else { return }
        let board = UIPasteboard.general
        let outcome = PasteRule.decide(hasText: board.hasStrings) { board.string }
        if let text = outcome.text {
            // The connection may have ended while iOS asked: then nothing was pasted, and
            // nothing is said.
            guard connected else { return }
            sendText(DictatedText(text: text))
        }
        show(outcome.message)
    }

    /// A Copy is over: the Mac's text goes on the phone's clipboard, when it sent some, and
    /// the bubble says what happened. With no text the clipboard is not touched.
    private func finish(_ outcome: PhoneCopy.Outcome) {
        if let text = outcome.clipboardText { UIPasteboard.general.string = text }
        show(outcome.message)
    }

    /// Shows `message` in the bubble, in place of the one before, and has VoiceOver read it.
    private func show(_ message: MoreStatus.Message) {
        bubble.show(message, at: now)
        UIAccessibility.post(notification: .announcement, argument: message.text)
        refresh()
    }

    /// Brings `status` in line with the time: a Copy that has waited 3 s is over, a message
    /// whose time is up goes, and the timer runs only while one of the two can change.
    private func refresh() {
        if let outcome = copy.tick(at: now) {
            finish(outcome)
            return
        }
        let shown = bubble.shown(at: now)
        if shown != status { status = shown }
        if shown != nil || copy.isWaiting {
            startTimer()
        } else {
            timer?.cancel()
            timer = nil
        }
    }

    private func startTimer() {
        guard timer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + 0.1, repeating: 0.1)
        timer.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.refresh() }
        }
        self.timer = timer
        timer.resume()
    }
}

/// What the More menu draws over whichever screen shows: the Type box, directly on top of the
/// iPhone keyboard, and, while no session's screen shows, the floating panel and the status
/// bubble over the list of Macs. With a session, its screen draws the panel and the bubble
/// itself, where the Mac's picture and the deck are.
///
/// Only the panel, the box and the bubble take touches: every other touch goes to the screen
/// under them, so the list of Macs can be used to connect again while the Type box is open.
struct MoreOverlay: View {
    @ObservedObject var more: MoreMenuModel
    /// Whether a session's screen shows.
    let hasSession: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if !hasSession {
                // 16 pt from the screen's sides and bottom, whatever the keyboard does.
                GeometryReader { geometry in
                    let width = MorePanelLayout.floatingWidth(screenWidth: geometry.size.width)
                    VStack(spacing: MoreStatusLayout.gapAboveOtherBubble) {
                        if let status = more.status {
                            StatusBubble(status: status, onTap: { more.hideStatus() })
                                .frame(maxWidth: MoreStatusLayout.maxWidth(pictureWidth: geometry.size.width))
                                .transition(.opacity)
                        }
                        if more.showsPanel {
                            // No session: "Connection and screen" has nothing to open but the
                            // list of Macs under the panel, so it only closes the panel.
                            MorePanel(form: .floating, connected: more.connected,
                                      onItem: { more.tap($0) },
                                      onClose: { more.showsPanel = false },
                                      onConnection: { more.showsPanel = false })
                                .frame(width: width, height: MorePanelLayout.floatingHeight(panelWidth: width))
                                .transition(slideUp)
                        }
                    }
                    .padding(.bottom, more.showsPanel ? MorePanelLayout.floatingMargin
                                                      : MoreStatusLayout.abovePictureEdge + MorePanelLayout.floatingMargin)
                    .frame(width: geometry.size.width, height: geometry.size.height, alignment: .bottom)
                }
                .ignoresSafeArea()
            }

            if more.showsTypeBox {
                // Inside the safe area, which ends where the iPhone keyboard begins: the box
                // sits on top of the keyboard wherever that is.
                TypeBox(text: $more.draft, connected: more.connected,
                        onDone: { more.typeDone() }, onCancel: { more.typeCancel() })
                    .padding(.horizontal, TypeBoxLayout.sideInset)
                    .padding(.bottom, 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .transition(slideUp)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: more.showsPanel)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: more.showsTypeBox)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: more.status)
    }

    private var slideUp: AnyTransition {
        reduceMotion ? .identity : .move(edge: .bottom).combined(with: .opacity)
    }
}

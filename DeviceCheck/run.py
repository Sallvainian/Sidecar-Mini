#!/usr/bin/env python3
"""Device check: runs the parts of the hands-on checklist that need no hands.

A test drives the phone app on a real iPhone (PhoneUITests/DeviceCheckUITests.swift) while this
script watches the Mac: it reads the Mac app's log and puts a recording window (probe.swift) on
the phone's display to see which clicks and keys arrive. Each numbered line of the result is one step of
_bmad-output/test-artifacts/test-design/device-checklist.md; lines A1 to A5 are the laptop deck's
steps, which that file names in its introduction.

Before running: the Mac app is open, the phone is unlocked, unfolded and upright with its cable
unplugged, and both are on the same Wi-Fi. The run takes about six minutes, installs the phone
app it has just built and restarts it. The Mac stays usable, but the phone moves the real cursor
during the touch and trackpad steps, and the Emoji step opens the Mac's emoji picker for a
moment and closes it with esc. The typing steps need the Accessibility permission for the
terminal this runs in; without it they cannot run, which counts as failed.

No test can bend the phone, so the laptop deck (layout A) is checked with Laptop layout set to
"On"; the run puts the old setting back. The deck steps are named A1 to A5.

    python3 DeviceCheck/run.py --device "My iPhone"

Still for a person, because no test can do them: plugging and unplugging the cable, turning,
folding and bending the phone, two-finger gestures, the Mac's own menu, and switching off a
permission.
"""
import argparse
import atexit
import datetime
import json
import os
import re
import subprocess
import sys
import tempfile
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT = os.path.join(ROOT, "SidecarMini.xcodeproj")
SUBSYSTEM = "com.frankcottone.sidecarmini"
TESTS = "SidecarPhoneUITests/DeviceCheckUITests"
PORT = 52020  # Wire.defaultPort
PHONE_APP = "com.frankcottone.sidecarmini.phone"

results = []  # (step, what, "PASS" | "FAIL" | "SKIP", detail)

# The owner of the Mac's emoji picker windows, as the window list names it. Learnt on macOS 27.3
# (2026-12-05) by pressing control-command-space from a script: two new windows appeared, both
# owned by "Emoji & Symbols".
EMOJI_PICKER_OWNERS = ("Emoji & Symbols",)
NEEDS_ACCESSIBILITY = ("could not run: the terminal running this needs the Accessibility permission "
                       "(System Settings > Privacy & Security > Accessibility) to catch the phone's keys "
                       "safely. A step that cannot run for a missing permission counts as failed.")


def run(cmd, timeout=None, env=None):
    done = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                          timeout=timeout, env=env)
    return done.returncode, done.stdout


def note(step, what, ok, detail):
    status = ok if isinstance(ok, str) else ("PASS" if ok else "FAIL")
    results.append((step, what, status, detail))
    print(f"  [{status}] step {step}: {what}\n         {detail}", flush=True)


def find_device(wanted):
    """The phone's hardware ID, which xcodebuild wants, from its name or ID."""
    with tempfile.NamedTemporaryFile(suffix=".json") as out:
        run(["xcrun", "devicectl", "list", "devices", "--json-output", out.name], timeout=60)
        devices = json.load(open(out.name)).get("result", {}).get("devices", [])
    phones = []
    for device in devices:
        hardware = device.get("hardwareProperties", {})
        if hardware.get("reality") != "physical" or hardware.get("deviceType") != "iPhone":
            continue
        if device.get("connectionProperties", {}).get("tunnelState") == "unavailable":
            continue
        phones.append((device.get("deviceProperties", {}).get("name", "?"), hardware.get("udid", "")))
    if wanted:
        phones = [p for p in phones if wanted in p]
    if len(phones) != 1:
        names = ", ".join(name for name, _ in phones) or "none"
        sys.exit(f"Need exactly one reachable iPhone; found: {names}. Pass --device with its name.")
    return phones[0]


def host_log(since):
    """Lines the Mac app has logged since a moment (seconds since 1970)."""
    start = datetime.datetime.fromtimestamp(since - 2).strftime("%Y-%m-%d %H:%M:%S")
    _, out = run(["/usr/bin/log", "show", "--start", start, "--info", "--style", "compact",
                  "--predicate", f'subsystem == "{SUBSYSTEM}"'], timeout=120)
    lines = []
    for line in out.splitlines():
        match = re.match(r"(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d\.\d+)", line)
        if not match:
            continue
        stamp = datetime.datetime.strptime(match.group(1), "%Y-%m-%d %H:%M:%S.%f").timestamp()
        if stamp >= since:
            lines.append(line)
    return lines


class Probe:
    """The recording window on the phone's display."""

    def __init__(self, work, host_pid):
        self.log = os.path.join(work, "probe.jsonl")
        binary = os.path.join(work, "probe")
        code, out = run(["swiftc", "-O", os.path.join(ROOT, "DeviceCheck", "probe.swift"), "-o", binary], timeout=300)
        if code != 0:
            sys.exit("Could not build the recording window:\n" + out)
        self.process = subprocess.Popen([binary, self.log, str(host_pid)])
        atexit.register(self.process.terminate)
        self.wait_for(lambda: self.last(("keyTap",)) is not None, 5)

    def events(self, since=0.0):
        found = []
        if os.path.exists(self.log):
            for line in open(self.log):
                try:
                    event = json.loads(line)
                except ValueError:
                    continue
                if event.get("t", 0) >= since:
                    found.append(event)
        return found

    def last(self, kinds):
        matching = [e for e in self.events() if e["type"] in kinds]
        return matching[-1] if matching else None

    def wait_for(self, condition, seconds):
        deadline = time.time() + seconds
        while time.time() < deadline:
            if condition():
                return True
            time.sleep(0.2)
        return condition()

    def on_phone_display(self):
        last = self.last(("screen", "noScreen"))
        return bool(last) and last["type"] == "screen"

    def catches_keys(self):
        """Whether the phone's key presses can be caught before any app sees them."""
        last = self.last(("keyTap",))
        return bool(last) and last["available"]


def near(event, x, y, tolerance):
    return abs(event["x"] - x) <= tolerance and abs(event["y"] - y) <= tolerance


class Phone:
    def __init__(self, udid, mac_name, work):
        self.udid, self.mac_name, self.work = udid, mac_name, work
        self.output = ""  # what the last phase printed

    def build(self):
        print("Building the phone app and its test...", flush=True)
        code, out = run(["xcodebuild", "-project", PROJECT, "-scheme", "SidecarPhone",
                         "-destination", f"id={self.udid}", "-allowProvisioningUpdates", "build-for-testing"],
                        timeout=1200)
        if code != 0:
            sys.exit("The build failed:\n" + "\n".join(l for l in out.splitlines() if "error" in l)[-3000:])

    def install_and_start(self):
        """Puts the freshly built app on the phone and opens it.

        The tests do neither reliably: they leave an app that is already installed alone, even an
        older build, and they close any app they had to launch themselves when a phase ends.
        """
        _, out = run(["xcodebuild", "-project", PROJECT, "-scheme", "SidecarPhone",
                      "-destination", f"id={self.udid}", "-showBuildSettings"], timeout=120)
        settings = dict(re.findall(r"^\s*(TARGET_BUILD_DIR|FULL_PRODUCT_NAME) = (.*)$", out, re.M))
        app = os.path.join(settings.get("TARGET_BUILD_DIR", ""), settings.get("FULL_PRODUCT_NAME", ""))
        if not os.path.isdir(app):
            sys.exit(f"Could not find the built phone app (looked for {app}). Run without --no-build.")
        code, out = run(["xcrun", "devicectl", "device", "install", "app", "--device", self.udid, app], timeout=300)
        if code != 0:
            sys.exit("Could not install the app on the phone (is it unlocked?):\n" + out[-800:])
        code, out = run(["xcrun", "devicectl", "device", "process", "launch", "--device", self.udid, PHONE_APP],
                        timeout=120)
        if code != 0:
            sys.exit("Could not open the app on the phone (is it unlocked?):\n" + out[-800:])
        time.sleep(3)

    def phase(self, name, seconds=240, extra=None):
        """Runs one phase on the phone. Returns (passed, why not)."""
        bundle = os.path.join(self.work, name + ".xcresult")
        env = dict(os.environ, TEST_RUNNER_MAC_NAME=self.mac_name)
        for key, value in (extra or {}).items():
            env["TEST_RUNNER_" + key] = value
        self.output = ""
        try:
            code, out = run(["xcodebuild", "-project", PROJECT, "-scheme", "SidecarPhone",
                             "-destination", f"id={self.udid}", "-allowProvisioningUpdates",
                             # Without this a failed phase spends minutes collecting diagnostics.
                             "-collect-test-diagnostics", "never",
                             f"-only-testing:{TESTS}/{name}", "-resultBundlePath", bundle,
                             "test-without-building"], timeout=seconds, env=env)
        except subprocess.TimeoutExpired:
            return False, f"the phone did not finish within {seconds} s"
        self.output = out
        if code == 0 and "TEST EXECUTE SUCCEEDED" in out:
            return True, ""
        reasons = [l.split(" : ", 1)[1].strip() for l in out.splitlines() if "error: -[" in l and " : " in l]
        if not reasons:
            reasons = [l.strip() for l in out.splitlines() if "error:" in l][-3:] or [out.strip()[-400:]]
        return False, "; ".join(reasons)[:600]

    def printed(self, prefix):
        """What the last phase printed after "DEVICECHECK <prefix>", one entry per line."""
        return re.findall(r"DEVICECHECK " + re.escape(prefix) + r"(.*)", self.output)

    def keep_screenshots(self, name, folder):
        """Copies a phase's screenshots out of its results file. Returns the files copied."""
        bundle = os.path.join(self.work, name + ".xcresult")
        target = os.path.join(folder, name)
        if not os.path.isdir(bundle):
            return []
        run(["xcrun", "xcresulttool", "export", "attachments", "--path", bundle, "--output-path", target], timeout=120)
        if not os.path.isdir(target):
            return []
        return sorted(os.path.join(target, f) for f in os.listdir(target) if f.lower().endswith((".png", ".jpg", ".jpeg", ".heic")))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--device", help="the iPhone's name or ID, when more than one is reachable")
    parser.add_argument("--mac-name", help="this Mac's name as the phone lists it (default: its computer name)")
    parser.add_argument("--no-build", action="store_true", help="reuse the last build of the phone app and test")
    parser.add_argument("--report", help="also write the results to this file, as JSON")
    parser.add_argument("--keep", action="store_true", help="keep the working folder (logs, screenshots)")
    parser.add_argument("--screenshots", help="folder to copy layout A's screenshot into (default: the working folder)")
    args = parser.parse_args()

    code, pids = run(["pgrep", "-f", "Sidecar Mini.app/Contents/MacOS/Sidecar Mini"])
    if code != 0:
        sys.exit("Open the Sidecar Mini app on this Mac first.")
    host_pid = int(pids.split()[0])
    mac_name = args.mac_name or run(["scutil", "--get", "ComputerName"])[1].strip()
    phone_name, udid = find_device(args.device)
    work = tempfile.mkdtemp(prefix="sidecar-device-check-")
    print(f"Phone: {phone_name}. Mac: {mac_name}. Working folder: {work}", flush=True)

    phone = Phone(udid, mac_name, work)
    if not args.no_build:
        phone.build()
    print("Installing and opening the phone app...", flush=True)
    phone.install_and_start()
    probe = Probe(work, host_pid)

    # Step 2: connect from the phone over Wi-Fi.
    print("Connecting over Wi-Fi...", flush=True)
    began = time.time()
    ok, why = phone.phase("test01_connectOverWiFi")
    log = host_log(began)
    arrived = any("Wi-Fi connection from" in l for l in log)
    display = any("virtual display" in l for l in log)
    note("2", "Tapping the Mac in the phone's list connects over Wi-Fi", ok and arrived and display,
         why or f"Mac log: connection arrived {arrived}, display created {display}")
    if not (ok and arrived and display):
        finish(args, work, "No session, so the remaining steps were not run.")
        return

    # Steps 7, 8: tap and drag.
    print("Tapping and dragging...", flush=True)
    if not probe.wait_for(probe.on_phone_display, 8):
        for step in ("7", "8"):
            note(step, "Touch input", "SKIP", "the recording window could not get onto the phone's display")
    else:
        time.sleep(1)
        began = time.time()
        ok, why = phone.phase("test03_touch")
        events = probe.events(began)
        downs = [e for e in events if e["type"] == "leftDown"]
        clicked = [e for e in downs if near(e, 0.25, 0.30, 0.04)]
        # Judged on what the Mac received: one gesture failing on the phone does not undo the others.
        note("7", "A tap clicks the Mac at the place touched", bool(clicked),
             (f"touched (0.25, 0.30) of the picture; the Mac clicked at ({clicked[0]['x']:.3f}, {clicked[0]['y']:.3f})"
                     if clicked else why or f"no click near (0.25, 0.30); clicks seen: {[(round(e['x'], 2), round(e['y'], 2)) for e in downs]}"))

        dragged, detail = False, why or "no press near the drag's start (0.30, 0.45)"
        for index, event in enumerate(events):
            if event["type"] == "leftDown" and near(event, 0.30, 0.45, 0.05):
                moves, end = 0, None
                for later in events[index + 1:]:
                    if later["type"] == "leftDragged":
                        moves += 1
                    elif later["type"] == "leftUp":
                        end = later
                        break
                if end is not None:
                    dragged = moves >= 3 and near(end, 0.60, 0.60, 0.05)
                    detail = (f"pressed at ({event['x']:.3f}, {event['y']:.3f}), {moves} drag moves, "
                              f"released at ({end['x']:.3f}, {end['y']:.3f}); expected (0.30, 0.45) to (0.60, 0.60)")
                else:
                    detail = "the button went down but never came up"
                break
        note("8", "A drag presses, moves and releases where the finger did", dragged, detail)


    # Steps 10, 11 and the laptop deck (A1 to A5), all on layout A with Laptop layout "On".
    # The steps that type or click run only when the phone's keys and clicks can be caught before
    # any app sees them; otherwise they would land in whatever window is in front. Without that
    # they are not run at all and count as failed.
    print("Showing layout A...", flush=True)
    can_type = probe.catches_keys()
    shown, why_not_shown = phone.phase("test04_showLayoutA")
    found = phone.printed("laptop-before=")
    # None: the phone never said what the choice was, so there is nothing safe to put back.
    laptop_before = found[0].strip() if found else None

    print("Typing on layout A...", flush=True)
    if not can_type:
        note("10", "Layout A's keys type, and command-C arrives as a shortcut", "FAIL", NEEDS_ACCESSIBILITY)
    else:
        began = time.time()
        ok, why = phone.phase("test04a_typeOnLayoutA")
        ok, why = ok and shown, why or why_not_shown
        events = probe.events(began)
        keys = [e for e in events if e["type"] == "keyDown" and not e.get("repeat")]
        typed = "".join(e["chars"] for e in keys if not e["command"])
        copied = any(e["command"] and e["chars"].lower() == "c" for e in keys)
        note("10", "Layout A's keys type \"the quick brown fox\", and command-C arrives as a shortcut",
             ok and typed == "the quick brown fox" and copied,
             why or f"the Mac received the letters \"{typed}\" and command-C: {copied}. Whether an app then copies is not checked.")

    print("Command, then tab; holding esc...", flush=True)
    if not can_type:
        note("A1", "tab uses a latched command, and esc repeats while held", "FAIL", NEEDS_ACCESSIBILITY)
    else:
        began = time.time()
        ok, why = phone.phase("test04b_commandTabAndHeldEsc")
        downs = [e for e in probe.events(began) if e["type"] == "keyDown"]
        plain = [e for e in downs if not e.get("repeat")]
        tabs = [i for i, e in enumerate(plain) if e["keyCode"] == 48]
        tab_ok = bool(tabs) and plain[tabs[0]]["command"] and not (
            plain[tabs[0]]["shift"] or plain[tabs[0]]["control"] or plain[tabs[0]]["option"])
        after = plain[tabs[0] + 1] if tabs and len(plain) > tabs[0] + 1 else None
        after_ok = bool(after) and not after["command"]
        escapes = [e for e in downs if e["keyCode"] == 53]
        gap = escapes[1]["t"] - escapes[0]["t"] if len(escapes) > 1 else 0
        # A second held: one press, then repeats from 0.45 s on at 25 a second, about 14 in all.
        esc_ok = 10 <= len(escapes) <= 18 and 0.4 <= gap <= 0.5 and all(e.get("repeat") for e in escapes[1:])
        note("A1", "tab arrives with a latched command alone, the next key without it, and esc repeats while held",
             ok and tab_ok and after_ok and esc_ok,
             why or (f"tab (key code 48) with command alone: {tab_ok}; the next key "
                     f"({after['chars'] if after else 'none'}) without command: {after_ok}; esc (key code 53) arrived "
                     f"{len(escapes)} times in a second held (about 14 expected), the second {gap:.2f} s after the first "
                     f"(0.40 to 0.50 expected)"))

    print("Using the big trackpad...", flush=True)
    if not can_type:
        # Not run: without the permission nothing stops the tap on Click reaching a real window.
        note("11", "The big trackpad moves the Mac's cursor", "FAIL", NEEDS_ACCESSIBILITY)
        note("A2", "The Keyboard button swaps the keys for the big trackpad and back, and Click sends one click",
             "FAIL", NEEDS_ACCESSIBILITY)
    else:
        began = time.time()
        ok, why = phone.phase("test04c_bigTrackpadAndClick")
        events = probe.events(began)
        moved = sum(e["dx"] for e in events if e["type"] == "hostMove")
        note("11", "The big trackpad moves the Mac's cursor (crossing onto another display is not checked)",
             ok and moved >= 40,
             why or f"a swipe to the right on the big trackpad moved the Mac's cursor {moved} points to the right")
        presses = [e for e in events if e["type"] == "hostClick" and e["button"] == "left" and e["down"]]
        note("A2", "The Keyboard button swaps the keys for the big trackpad and back, and Click sends one click",
             ok and len(presses) == 1,
             why or f"one tap on Click sent {len(presses)} left click(s) to the Mac"
             + ("" if not presses else ", on the phone's display" if presses[0]["onPhone"]
                else ", outside the phone's display, where it was recorded and stopped so no real window was clicked"))

    print("Opening More, then Connection and screen...", flush=True)
    ok, why = phone.phase("test04d_moreThenConnectionAndScreen")
    note("A3", "More, then \"Connection and screen\", opens the controls with Laptop layout and Disconnect", ok,
         why or "the More panel opened with layout A marked, and its last row opened the controls panel")

    print("Tapping Emoji...", flush=True)
    if not can_type:
        note("A4", "Emoji opens the Mac's emoji picker", "FAIL", NEEDS_ACCESSIBILITY)
    else:
        began = time.time()
        ok, why = phone.phase("test04e_emoji")
        events = probe.events(began)
        shortcut = [e for e in events if e["type"] == "keyDown" and e["keyCode"] == 49 and e["control"]
                    and e["command"] and not e["shift"] and not e["option"] and e.get("passed")]
        windows = [e for e in events if e["type"] == "window" and shortcut and e["t"] - shortcut[0]["t"] <= 2]
        picker = [e for e in windows if e["owner"] in EMOJI_PICKER_OWNERS]
        # Close the picker whenever it opened, even later than the 2 s that count, so it does not
        # stay in front of the user's work. Another app's new window gets no esc.
        if any(e["type"] == "window" and e["owner"] in EMOJI_PICKER_OWNERS for e in events):
            try:
                run(["osascript", "-e", 'tell application "System Events" to key code 53'], timeout=15)
            except subprocess.TimeoutExpired:
                pass
        owners = sorted({e["owner"] for e in windows})
        note("A4", "Emoji sends control-command-space and the Mac's emoji picker opens",
             ok and bool(shortcut) and bool(picker),
             why or (f"control-command-space arrived: {bool(shortcut)}; new windows within 2 s, by owner: "
                     f"{owners or 'none'}; counted as the picker: {sorted({e['owner'] for e in picker}) or 'none'}. "
                     "If the picker did not open, Emoji should ship \"off\" (DeckButton.emojiIsWired)."))

    print("Measuring layout A...", flush=True)
    ok, why = phone.phase("test04f_sizes")
    shots = phone.keep_screenshots("test04f_sizes", args.screenshots or work)
    sizes = phone.printed("size ")
    bottom = phone.printed("the phone keeps ")
    note("A5", "Each part of layout A has the size the design gives, within 1 pt", ok,
         (why or f"{len(sizes)} measurements matched"
          + (f"; the phone keeps {bottom[0].strip()}" if bottom else ""))
         + (f". Screenshot kept: {shots[0]}" if shots else ". No screenshot could be copied out of the results file."))

    if laptop_before is None:
        note("A6", "Laptop layout is put back to what it was", False,
             "the phone never reported the choice from before, so Laptop layout was left on \"On\"")
    else:
        ok, why = phone.phase("test04g_restoreLaptopLayout", extra={"LAPTOP_LAYOUT": laptop_before})
        if not ok:
            note("A6", f"Laptop layout is put back to {laptop_before}", False, why)

    # Step 16: a connection without the key must not end the session.
    print("Knocking on the Mac's port without the key...", flush=True)
    began = time.time()
    run(["nc", "-vz", "-G", "3", "127.0.0.1", str(PORT)], timeout=15)
    time.sleep(4)
    log = host_log(began)
    knocked = any("Wi-Fi connection from" in l for l in log)
    ended = any("client closed" in l for l in log)
    ok, why = phone.phase("test06_stillStreaming")
    note("16", "A connection that has no key does not end the session", ok and knocked and not ended,
         why or f"Mac log: the connection arrived {knocked}, the session ended {ended}; the phone still shows the picture {ok}")

    # Step 17: a minute in the background.
    print("Leaving the app off screen for a minute...", flush=True)
    began = time.time()
    ok, why = phone.phase("test05_background", seconds=300)
    ended = any("client closed" in l for l in host_log(began))
    note("17", "The session survives a minute with the app off screen", ok and not ended,
         why or f"Mac log: the session ended {ended}")

    # Step 13 (the part without a cable): Disconnect on the phone.
    print("Disconnecting...", flush=True)
    began = time.time()
    ok, why = phone.phase("test07_disconnect")
    time.sleep(2)
    closed = any("client closed" in l for l in host_log(began))
    gone = any(e["type"] == "noScreen" for e in probe.events(began))
    note("13a", "Disconnect on the phone removes the display from the Mac (cable part not covered)",
         ok and closed and gone, why or f"Mac log: session closed {closed}; the display disappeared {gone}")

    finish(args, work, "")


def finish(args, work, remark):
    failed = [r for r in results if r[2] == "FAIL"]
    skipped = [r for r in results if r[2] == "SKIP"]
    print(f"\n{len(results) - len(failed) - len(skipped)} passed, {len(failed)} failed, {len(skipped)} skipped. {remark}")
    print("Not covered, still for a person: steps 1, 3, 4, 5, 6, 9, 12, 13b, 14, 15, 18 and the cable half of 13a.")
    if args.report:
        with open(args.report, "w") as out:
            json.dump([dict(step=s, what=w, status=st, detail=d) for s, w, st, d in results], out, indent=2)
    if args.keep:
        print(f"Working folder kept: {work}")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()

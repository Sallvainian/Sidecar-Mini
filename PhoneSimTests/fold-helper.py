#!/usr/bin/env python3
"""Folds, turns, taps and swipes the iPhone Duo simulator for the simulator check, and reads and
sets its clipboard.

The check (PhoneSimTests/SimulatorCheckUITests.swift) runs inside the simulator and cannot run a
program on the Mac. AXe, the tool that moves the simulator's hinge and touches its screen at exact
points, runs on the Mac. This helper sits between them: it listens on the Mac's own loopback
address, which the simulator shares, and runs one AXe command for each line the test sends
(PhoneSimTests/FoldHelper.swift).

    python3 PhoneSimTests/fold-helper.py --udid <the simulator's UDID>

Lines it understands, and what it runs:

    ping                         nothing
    hinge <closed|open|0-180>    axe hinge set <angle> --timeout 15 --udid <UDID> --verbose
    rotate <left|right>          axe rotate <direction> --timeout 15 --udid <UDID> --verbose
    displays                     axe displays --udid <UDID> --verbose
    tap <x> <y>                  axe tap -x <x> -y <y> --udid <UDID> --verbose
    swipe <x1> <y1> <x2> <y2>    axe swipe --start-x <x1> --start-y <y1> --end-x <x2> --end-y <y2>
                                 --udid <UDID> --verbose
    two-finger-tap <x1> <y1> <x2> <y2>
                                 axe gesture two-finger-tap -x <x1> -y <y1> --x2 <x2> --y2 <y2>
                                 --udid <UDID> --verbose
    screenshot <name>            axe screenshot --udid <UDID> --output <folder>/<name>.png
    screens-back                 axe displays --udid <UDID> --verbose, once every two seconds until
                                 it works, for up to 150 s
    pbcopy <base64>              xcrun simctl pbcopy <UDID>, with the text the base64 stands for
                                 handed to it; "pbcopy" alone hands it an empty text
    pbpaste                      xcrun simctl pbpaste <UDID>

It answers each with one line: "ok", then what AXe printed (JSON, on one line), or "error" and
why. Install AXe with `brew install cameroncooke/axe/axe`.

The two clipboard lines are for the More menu's Copy and Paste tests and do not use AXe. They
read and set the clipboard of the simulator, never the Mac's own, through simctl, which iOS asks
no "Allow Paste" question for; a test that read the clipboard itself would raise that question
over the test. The text travels as base64 in both directions, so a line break or an emoji in it
cannot break the one-line exchange: "pbpaste" answers "ok" and the clipboard's text as base64
("ok" alone when it holds no text).

AXe does not always manage a move on GitHub's computers: it has given no answer in 30 s, run out
of time on a fold, and reported a turn as not finished (2026-12-06). After a move it could not
confirm, AXe also refuses every later one on that simulator until a file it names is deleted. So
when AXe fails, the helper deletes that file, and asks again, up to three times in all, where
asking twice cannot do harm: a fold to an angle and a read of the screens. A quarter turn is
asked again only when the simulator still reports the orientation it had before the turn. A tap,
a swipe or a picture is asked once. Each line of the helper's log starts with how long the
request took.

AXe has also moved the hinge and then failed on its own read of the screens ("The simulator
reported an inconsistent screen layout", every fold of GitHub run 47631138953), and asking for
the same angle again, which moves nothing, failed the same way each time. Why AXe finds the
layout inconsistent is not known: its message does not say what it read. So after a fold AXe
reports as failed, the helper looks before it asks again. When AXe reads the hinge at the angle
asked for and can read the screens, the fold is done. When the hinge is there and the screens
stay unreadable, the helper first moves the hinge away, to the other end, so that the next try is
a real move: AXe's own advice for a display report that stays wrong is to open and close the
hinge once. The log keeps what AXe printed before an error message, whatever was asked: for a
touch that is AXe's receipt, which says how much of the touch was sent and why it stopped, and
that reason goes back to the test with AXe's message. During a fold it also
keeps what the simulator itself reports about its screens (xcrun devicectl, and simctl io
enumerate), and it keeps anything AXe says beside a reply that worked: a picture still comes out when AXe could not
read the screens, with only a warning.

The screenshots are the record of how the laptop deck looked: a picture taken by the test itself
comes out black on the iPhone Duo simulator. They go to the folder given with --screenshots.
"""
import argparse
import base64
import binascii
import glob
import json
import os
import re
import socketserver
import subprocess
import sys
import tempfile
import time

DEFAULT_PORT = 52031  # FoldHelper.swift uses the same number.
# Seconds one AXe command may take before it is stopped. AXe 2.2.0 allows itself 30 s to start its
# background process and 30 s more for that process to reply (HIDBroker.swift), so a shorter wait
# here, as the 30 s until 2026-12-06, can stop an AXe that is still at work on a slow computer.
AXE_WAIT = 70
TRIES = 3  # How often a fold, a read of the screens or a picture is asked. FoldHelper.swift waits for all of them.
FOLD_WAIT = 300  # Seconds one fold may take with every look and second try. FoldHelper.swift waits longer.
SETTLE_WAIT = 15  # Seconds the screens get to become readable once the hinge is at its angle.
SCREENS_BACK_WAIT = 150  # Seconds "screens-back" waits for AXe to read the screens again. FoldHelper.swift waits longer.
REPORTS = 6  # How many times the simulator's own report of its screens goes in the log.
CLIPBOARD_WAIT = 30  # Seconds simctl may take to read or set the simulator's clipboard. FoldHelper.swift waits longer.


def one_line(text):
    """AXe's reply on one line; its JSON is made compact."""
    try:
        return json.dumps(json.loads(text), separators=(",", ":"))
    except ValueError:
        return " ".join(text.split())


def axe_arguments(words):
    """The AXe arguments for one request, or None when the request is not one we know."""
    if len(words) == 2 and words[0] == "hinge" and re.fullmatch(r"closed|open|\d{1,3}(\.\d+)?", words[1]):
        # AXe waits 8 s by default for the hinge to reach the angle; opening from closed on
        # GitHub's runner can take longer (2026-12-06), so wait its longest, 15 s.
        return ["hinge", "set", words[1], "--timeout", "15"]
    if len(words) == 2 and words[0] == "rotate" and words[1] in ("left", "right"):
        # The same default and the same longest wait as for the hinge.
        return ["rotate", words[1], "--timeout", "15"]
    if words == ["displays"]:
        return ["displays"]
    # A point on the screen, in points: digits with an optional decimal part, nothing else.
    numbers = all(re.fullmatch(r"\d{1,4}(\.\d{1,3})?", word) for word in words[1:])
    if len(words) == 3 and words[0] == "tap" and numbers:
        return ["tap", "-x", words[1], "-y", words[2]]
    # One finger from the first point to the second in a straight line, taking a second.
    if len(words) == 5 and words[0] == "swipe" and numbers:
        return ["swipe", "--start-x", words[1], "--start-y", words[2], "--end-x", words[3], "--end-y", words[4]]
    # Two fingers down and up together, one at each point.
    if len(words) == 5 and words[0] == "two-finger-tap" and numbers:
        return ["gesture", "two-finger-tap", "-x", words[1], "-y", words[2], "--x2", words[3], "--y2", words[4]]
    return None


def receipt_error(printed):
    """Why AXe's receipt says the request stopped, or None when what AXe printed is not a receipt
    with an error in it."""
    try:
        receipt = json.loads(printed)
    except ValueError:
        return None
    error = receipt.get("error") if isinstance(receipt, dict) else None
    return one_line(str(error))[:400] if error else None


def unblock(message, udid):
    """Deletes the file with which AXe blocks input to this simulator after a move it could not
    confirm. Returns what was deleted.

    AXe names the file in the error for that move ("... then delete <file> to allow input
    again"). An AXe that was stopped for not answering said nothing, so the folder AXe keeps those
    files in is searched too, for the one whose record names this simulator; another simulator's
    stays. AXe's background process looks for the deletion four times a second, hence the pause.
    """
    paths = set(re.findall(r"delete (/\S*/axe-hid-\d+/[^/\s]+\.quarantine\.json)", message or ""))
    for path in glob.glob(os.path.join(tempfile.gettempdir(), "axe-hid-*", "*.quarantine.json")):
        try:
            with open(path) as record:
                if str(json.load(record).get("simulatorUDID", "")).lower() == udid.lower():
                    paths.add(path)
        except (OSError, ValueError, AttributeError):
            pass
    deleted = []
    for path in sorted(paths):
        try:
            os.remove(path)
            deleted.append(path)
        except OSError:
            pass
    if deleted:
        time.sleep(1)
    return deleted


def simulator_report(udid, wait):
    """What the simulator itself reports about its screens, each answer on one line, for the log."""
    lines = []
    for command in (["xcrun", "devicectl", "device", "info", "displays", "--device", udid, "--timeout", "10",
                     "--json-output", "-"],
                    ["xcrun", "simctl", "io", udid, "enumerate"]):
        try:
            done = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=wait)
            lines.append(f"{command[1]}: {one_line(done.stdout or done.stderr)[:2500]}")
        except (OSError, subprocess.TimeoutExpired) as error:
            lines.append(f"{command[1]} gave nothing: {error}")
    return lines


class Axe:
    """Runs AXe on one simulator and answers the requests of the tests."""

    def __init__(self, program, udid, screenshots):
        self.program, self.udid, self.screenshots = program, udid, screenshots
        self.until = None  # During a fold: when it must be done.
        self.reports = 0

    def left(self):
        """Seconds the fold being answered still has."""
        return self.until - time.monotonic()

    def run(self, arguments, label, report=False):
        """One AXe command. Returns whether it worked and what AXe printed, or why it did not.

        After a failure AXe may be blocking input, so its block is removed before returning.
        With `report`, a failure during a fold also logs what the simulator reports of its screens.
        """
        started = time.monotonic()
        wait = AXE_WAIT if self.until is None else max(1, min(AXE_WAIT, self.left()))
        try:
            done = subprocess.run([self.program] + arguments, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                  text=True, timeout=wait)
        except subprocess.TimeoutExpired:
            done = None
        if done is not None and done.returncode == 0:
            if done.stderr.strip():
                print(f"    {label!r} worked, and AXe also said: {one_line(done.stderr)[:400]}", flush=True)
            return True, done.stdout
        said = (done.stderr or done.stdout or f"AXe exited with {done.returncode}") if done else None
        deleted = unblock(said, self.udid)
        print(f"[{time.monotonic() - started:.1f} s] {label!r}: AXe failed: {one_line(said or 'no answer')[:300]}"
              + (f"; deleted {', '.join(deleted)}" if deleted else ""), flush=True)
        # AXe's receipt says how much of a touch was sent before the failure and why it stopped;
        # its message does not. The reason goes back to the test with the message: the test may
        # run again after one of the reasons it knows (SimulatorCheckUITests.axeFailuresRunAgain).
        if done is not None and done.stderr and done.stdout.strip():
            print(f"    before that AXe printed: {one_line(done.stdout)[:1500]}", flush=True)
            reason = receipt_error(done.stdout)
            if reason:
                said = f"{said.strip()} [AXe's receipt: {reason}]"
        if self.until is not None and done is not None:
            if report and self.reports < REPORTS and self.left() > 40:
                self.reports += 1
                for line in simulator_report(self.udid, 10):
                    print(f"    the simulator reports, {line}", flush=True)
        return False, said or f"AXe did not answer within {wait:.0f} s"

    def hinge_degrees(self):
        """The angle AXe drives the hinge to, as the simulator has it now, or None when AXe cannot say."""
        worked, text = self.run(["hinge", "read", "--udid", self.udid, "--verbose"], "hinge read, after a fold")
        try:
            return float(json.loads(text)["hinge"]["readback"]["sample"]["mechanicalDegrees"]) if worked else None
        except (ValueError, KeyError, TypeError):
            return None

    def screens(self):
        """What AXe reads of the screens, asked once a second for up to SETTLE_WAIT seconds, or None."""
        deadline = min(time.monotonic() + SETTLE_WAIT, self.until)
        while True:
            worked, text = self.run(["displays", "--udid", self.udid, "--verbose"], "displays, after a fold")
            if worked:
                return text
            if time.monotonic() + 1 >= deadline:
                return None
            time.sleep(1)

    def fold(self, arguments, label, degrees):
        """A fold to an angle. Asking twice cannot do harm, so AXe is asked up to three times; but
        first the helper looks whether the fold AXe reported as failed did happen. AXe compares
        the angle within half a degree, so this does too."""
        self.until = time.monotonic() + FOLD_WAIT
        try:
            worked, text = False, "the fold ran out of time"
            for attempt in range(TRIES):
                if self.left() <= 0:
                    break
                # The simulator's own report is logged for these failures only, so that some of
                # the six are left for a try that follows a real move.
                worked, text = self.run(arguments, label, report=True)
                if worked:
                    break
                now = self.hinge_degrees()
                if now is None or abs(now - degrees) > 0.5:
                    continue  # The hinge is elsewhere, or AXe cannot say: ask for the move again.
                screens = self.screens()
                if screens is not None:
                    return True, json.dumps({"hingeAt": degrees, "afterAXeSaid": one_line(text)[:200],
                                             "screens": one_line(screens)[:600]})
                if attempt + 1 < TRIES and self.left() > 0:
                    # The hinge is there and the screens stay unreadable. The same angle again
                    # would move nothing, so go to the other end first, without AXe's read of the
                    # screens (--no-wait), and let the next try be a real move.
                    away = "closed" if degrees >= 90 else "open"
                    self.run(["hinge", "set", away, "--timeout", "15", "--no-wait", "--udid", self.udid, "--verbose"],
                             f"hinge {away}, away and back")
                    time.sleep(2)
            return worked, text
        finally:
            self.until = None

    def screens_back(self):
        """Waits until AXe can read the simulator's screens again, and says how long that took.

        For a test that could get no picture in three asks: on GitHub the simulator has stopped
        answering AXe for two minutes at a time (run 47706241523, 2026-12-06: a picture failed
        after 11 s, 74 s and 28 s), and the test's own reads of the screen then took up to 20 s
        each for a while. The test asks this before it gives up its go, so that its next go
        starts on a simulator that answers. It is an answer either way, never an error: the
        test's go is over in both cases."""
        started = time.monotonic()
        self.until = started + SCREENS_BACK_WAIT
        try:
            while True:
                worked, _ = self.run(["displays", "--udid", self.udid, "--verbose"], "displays, after no picture")
                waited = time.monotonic() - started
                if worked:
                    return f"AXe could read the simulator's screens again after {waited:.0f} s"
                if self.left() <= 2:
                    return f"AXe could still not read the simulator's screens after {waited:.0f} s"
                time.sleep(2)
        finally:
            self.until = None

    def orientation(self):
        """How the screen in use is turned ("rot0", "rot90", ...), or None when AXe cannot say."""
        worked, text = self.run(["displays", "--udid", self.udid, "--verbose"], "displays, for a turn")
        try:
            return json.loads(text)["activePanel"]["currentOrientation"] if worked else None
        except (ValueError, KeyError, TypeError):
            return None

    def rotate(self, arguments, label):
        """A quarter turn. A second turn after one that did happen would overshoot, so after a
        failure AXe is asked again only while the simulator reports the orientation it had before."""
        before = self.orientation()
        worked, text = False, "AXe could not say how the screen is turned"
        for _ in range(TRIES):
            worked, text = self.run(arguments, label)
            if worked or before is None:
                break
            now = self.orientation()
            if now is None:
                break
            if now != before:
                return True, json.dumps({"turnedTo": now, "afterAXeSaid": one_line(text)[:200]})
        return worked, text

    def clipboard(self, words):
        """Sets ("pbcopy", with the text as base64) or reads ("pbpaste") the simulator's clipboard
        through simctl. The text is UTF-8 both ways, whatever language this computer is set to."""
        environment = dict(os.environ, LANG="en_US.UTF-8", LC_ALL="en_US.UTF-8")
        try:
            if words[0] == "pbcopy":
                text = base64.b64decode(words[1], validate=True) if len(words) == 2 else b""
                done = subprocess.run(["xcrun", "simctl", "pbcopy", self.udid], input=text,
                                      capture_output=True, timeout=CLIPBOARD_WAIT, env=environment)
            else:
                done = subprocess.run(["xcrun", "simctl", "pbpaste", self.udid], stdin=subprocess.DEVNULL,
                                      capture_output=True, timeout=CLIPBOARD_WAIT, env=environment)
        except (binascii.Error, ValueError):
            return "error the text is not base64"
        except subprocess.TimeoutExpired:
            return f"error simctl {words[0]} gave no answer in {CLIPBOARD_WAIT} s"
        except FileNotFoundError:
            return "error xcrun is not installed"
        if done.returncode != 0:
            return f"error simctl {words[0]}: " + one_line(done.stderr.decode("utf-8", "replace"))[:300]
        if words[0] == "pbcopy":
            return "ok"
        return ("ok " + base64.b64encode(done.stdout).decode("ascii")).strip()

    def answer(self, line):
        words = line.split()
        if words == ["ping"]:
            return "ok"
        if words == ["pbpaste"] or (words[:1] == ["pbcopy"] and len(words) <= 2):
            return self.clipboard(words)
        if words == ["screens-back"]:
            try:
                return "ok " + self.screens_back()
            except FileNotFoundError:
                return f"error {self.program} is not installed (brew install cameroncooke/axe/axe)"
        picture = None
        if len(words) == 2 and words[0] == "screenshot" and re.fullmatch(r"[a-z0-9-]{1,60}", words[1]):
            picture = os.path.join(self.screenshots, words[1] + ".png")
            arguments = ["screenshot", "--udid", self.udid, "--output", picture]
        else:
            arguments = axe_arguments(words)
            if arguments is None:
                return "error unknown request"
            arguments += ["--udid", self.udid, "--verbose"]
        try:
            if words[0] == "rotate":
                worked, text = self.rotate(arguments, line)
            elif words[0] == "hinge":
                worked, text = self.fold(arguments, line, float({"closed": 0, "open": 180}.get(words[1], words[1])))
            else:
                # A read of the screens or a picture can be asked again without harm; a tap or a
                # swipe cannot, the first may have landed. AXe has failed a picture with the
                # message it gives for a stopped touch (run 47644867916, third attempt).
                tries = TRIES if words[0] in ("displays", "screenshot") else 1
                for _ in range(tries):
                    worked, text = self.run(arguments, line)
                    if worked:
                        break
        except FileNotFoundError:
            return f"error {self.program} is not installed (brew install cameroncooke/axe/axe)"
        if not worked:
            return "error " + one_line(text)
        if picture:
            return "ok " + picture if os.path.isfile(picture) else "error AXe wrote no picture: " + one_line(text)
        return "ok " + one_line(text)


class Handler(socketserver.StreamRequestHandler):
    def handle(self):
        line = self.rfile.readline(1000).decode("utf-8", "replace").strip()
        started = time.monotonic()
        reply = self.server.axe.answer(line)
        print(f"[{time.monotonic() - started:.1f} s] {line!r} -> {reply[:200]}", flush=True)
        self.wfile.write((reply + "\n").encode())


class Server(socketserver.TCPServer):
    allow_reuse_address = True


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--udid", required=True, help="the iPhone Duo simulator's UDID")
    parser.add_argument("--port", type=int, default=DEFAULT_PORT)
    parser.add_argument("--axe", default="axe", help="the AXe program to run")
    parser.add_argument("--screenshots", help="folder for the screenshots the tests ask for (default: a new temporary folder)")
    args = parser.parse_args()
    screenshots = os.path.abspath(args.screenshots) if args.screenshots else tempfile.mkdtemp(prefix="simulator-check-")
    os.makedirs(screenshots, exist_ok=True)
    try:
        server = Server(("127.0.0.1", args.port), Handler)
    except OSError as error:
        sys.exit(f"Could not listen on port {args.port}: {error}")
    server.axe = Axe(args.axe, args.udid, screenshots)
    print(f"Fold helper listening on 127.0.0.1:{args.port} for simulator {args.udid}; screenshots go to {screenshots}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()

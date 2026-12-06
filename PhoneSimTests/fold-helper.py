#!/usr/bin/env python3
"""Folds, turns, taps and swipes the iPhone Duo simulator for the simulator check.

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

It answers each with one line: "ok", then what AXe printed (JSON, on one line), or "error" and
why. Install AXe with `brew install cameroncooke/axe/axe`.

AXe does not always manage a move on GitHub's computers: it has given no answer in 30 s, run out
of time on a fold, and reported a turn as not finished (2026-12-06). After a move it could not
confirm, AXe also refuses every later one on that simulator until a file it names is deleted. So
when AXe fails, the helper deletes that file, and asks again, up to three times in all, where
asking twice cannot do harm: a fold to an angle and a read of the screens. A quarter turn is
asked again only when the simulator still reports the orientation it had before the turn. A tap,
a swipe or a picture is asked once. Each line of the helper's log starts with how long the
request took.

The screenshots are the record of how the laptop deck looked: a picture taken by the test itself
comes out black on the iPhone Duo simulator. They go to the folder given with --screenshots.
"""
import argparse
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
TRIES = 3  # How often a fold or a read of the screens is asked. FoldHelper.swift waits for all of them.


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


class Axe:
    """Runs AXe on one simulator and answers the requests of the tests."""

    def __init__(self, program, udid, screenshots):
        self.program, self.udid, self.screenshots = program, udid, screenshots

    def run(self, arguments, label):
        """One AXe command. Returns whether it worked and what AXe printed, or why it did not.

        After a failure AXe may be blocking input, so its block is removed before returning.
        """
        started = time.monotonic()
        try:
            done = subprocess.run([self.program] + arguments, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                  text=True, timeout=AXE_WAIT)
        except subprocess.TimeoutExpired:
            done = None
        if done is not None and done.returncode == 0:
            return True, done.stdout
        said = (done.stderr or done.stdout or f"AXe exited with {done.returncode}") if done else None
        deleted = unblock(said, self.udid)
        print(f"[{time.monotonic() - started:.1f} s] {label!r}: AXe failed: {one_line(said or 'no answer')[:300]}"
              + (f"; deleted {', '.join(deleted)}" if deleted else ""), flush=True)
        return False, said or f"AXe did not answer within {AXE_WAIT} s"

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

    def answer(self, line):
        words = line.split()
        if words == ["ping"]:
            return "ok"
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
            else:
                # A fold to an angle and a read of the screens can be asked again without harm;
                # a tap or a swipe cannot, the first may have landed.
                tries = TRIES if words[0] in ("hinge", "displays") else 1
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

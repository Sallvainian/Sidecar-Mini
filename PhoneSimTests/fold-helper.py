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
    rotate <left|right>          axe rotate <direction> --udid <UDID> --verbose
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

The screenshots are the record of how the laptop deck looked: a picture taken by the test itself
comes out black on the iPhone Duo simulator. They go to the folder given with --screenshots.
"""
import argparse
import json
import os
import re
import socketserver
import subprocess
import sys
import tempfile

DEFAULT_PORT = 52031  # FoldHelper.swift uses the same number.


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
        return ["rotate", words[1]]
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


def quarantine_file(message):
    """The file AXe names when it blocks input after a move it could not confirm, if it exists."""
    found = re.search(r"delete (/\S*/axe-hid-\d+/[^/\s]+\.quarantine\.json)", message)
    return found.group(1) if found and os.path.isfile(found.group(1)) else None


class Handler(socketserver.StreamRequestHandler):
    def handle(self):
        line = self.rfile.readline(1000).decode("utf-8", "replace").strip()
        reply = self.answer(line)
        print(f"{line!r} -> {reply[:200]}", flush=True)
        self.wfile.write((reply + "\n").encode())

    def answer(self, line):
        words = line.split()
        if words == ["ping"]:
            return "ok"
        picture = None
        if len(words) == 2 and words[0] == "screenshot" and re.fullmatch(r"[a-z0-9-]{1,60}", words[1]):
            picture = os.path.join(self.server.screenshots, words[1] + ".png")
            command = [self.server.axe, "screenshot", "--udid", self.server.udid, "--output", picture]
        else:
            arguments = axe_arguments(words)
            if arguments is None:
                return "error unknown request"
            command = [self.server.axe] + arguments + ["--udid", self.server.udid, "--verbose"]
        try:
            done = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=30)
            # A hinge move that runs out of time makes AXe refuse all later input until the file
            # it names is deleted, so one slow move would fail every later test that folds. Delete
            # it and ask once more; when the first move did arrive, the second returns at once.
            blocked = quarantine_file(done.stderr + done.stdout) if done.returncode != 0 and words[0] == "hinge" else None
            if blocked:
                print(f"{line!r} -> deleting {blocked} and asking once more: {one_line(done.stderr or done.stdout)[:200]}", flush=True)
                os.remove(blocked)
                done = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=30)
        except FileNotFoundError:
            return f"error {self.server.axe} is not installed (brew install cameroncooke/axe/axe)"
        except subprocess.TimeoutExpired:
            return "error AXe did not answer within 30 s"
        if done.returncode != 0:
            return "error " + one_line(done.stderr or done.stdout or f"AXe exited with {done.returncode}")
        if picture:
            return "ok " + picture if os.path.isfile(picture) else "error AXe wrote no picture: " + one_line(done.stdout)
        return "ok " + one_line(done.stdout)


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
    server.udid, server.axe, server.screenshots = args.udid, args.axe, screenshots
    print(f"Fold helper listening on 127.0.0.1:{args.port} for simulator {args.udid}; screenshots go to {screenshots}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Remove the settings files that one run of a test build leaves in this account's Preferences folder.

    python3 -B scripts/leftovers.py WIRE_FOLDER [LOG ...] [--expect NUMBER]

macOS keeps settings per account, so a private home does not move them. Run this after the app has quit.
Wire names its settings after its folder. Stream's preview takes a new name each time, and the probe writes
it to the log. Only those exact names are removed, never everything with the same beginning: another test
run may be using the others. --expect fails if fewer files turned up.
"""
import argparse
import os
from pathlib import Path
import pwd
import re
import time

WIRE, STREAM = "ai.shadowfetch.wireshadows.test.", "studio.preview."
# macOS writes settings up to ten seconds after the app's last change, and brings back a file removed before that.
ROUNDS, PAUSE = 60, 0.25


def wire_settings(folder):
    """The name that AppPaths.bundleId in Sources/WireShadows/Paths.swift makes from WIRESHADOWS_HOME."""
    code = 14695981039346656037
    for byte in os.fsencode(folder):
        code = (code ^ byte) * 1099511628211 % 2**64
    return f"{WIRE}{code:x}"


def stream_settings(logs):
    return {name for log in logs for name in re.findall(
        r"^PROBE settings (\S+)$", Path(log).read_text(encoding="utf-8", errors="replace"), re.M)}


def removable(name):
    """A second check on every name. The installed app's settings can never pass it."""
    return re.fullmatch(f"(?:{re.escape(WIRE)}|{re.escape(STREAM)})[0-9A-Za-z-]+", name) is not None


def remove(names):
    # HOME is private during a run. The password database has the account's own folder.
    folder = Path(pwd.getpwuid(os.getuid()).pw_dir) / "Library/Preferences"
    files = [folder / f"{name}.plist" for name in sorted(names) if removable(name)]
    found = set()
    for _ in range(ROUNDS):
        for file in files:
            try:
                file.unlink()
                found.add(file.stem)
            except FileNotFoundError:
                pass
        time.sleep(PAUSE)
    return sorted(found)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("wire", help="The WIRESHADOWS_HOME of the run")
    parser.add_argument("logs", nargs="*", type=Path)
    parser.add_argument("--expect", type=int, default=0)
    options = parser.parse_args()
    found = remove({wire_settings(options.wire), *stream_settings(log for log in options.logs if log.is_file())})
    print(f"Removed {len(found)} settings files of this run from the account's Preferences folder.")
    if len(found) < options.expect:
        raise SystemExit(f"Expected {options.expect}. Compare the names with Sources/WireShadows/Paths.swift "
                         "and StreamViewModel.isolatedPreview.")


if __name__ == "__main__":
    main()

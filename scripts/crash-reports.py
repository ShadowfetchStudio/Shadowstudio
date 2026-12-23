#!/usr/bin/env python3
"""Print why programs crashed, from macOS's own reports. For GitHub's checks, where nobody can open them.

usage: crash-reports.py [folder]
"""
import json
import pathlib
import sys
import time


def frames(report, items):
    images = report.get("usedImages", [])
    for item in items[:60]:
        index = item.get("imageIndex", -1)
        image = images[index].get("name", "?") if 0 <= index < len(images) else "?"
        yield f"    {image}  {item.get('symbol', hex(item.get('imageOffset', 0)))}"


def describe(text):
    """The first line of a report is a summary, the rest is the report. Both are JSON."""
    report = json.loads(text.partition("\n")[2])
    lines = [f"{report.get('procName')} on {report.get('osVersion', {}).get('train')}: "
             f"{json.dumps(report.get('exception', {}))} {json.dumps(report.get('termination', {}))}"]
    for image, notes in report.get("asi", {}).items():
        lines += [f"  {image}: {note}" for note in notes]
    if report.get("lastExceptionBacktrace"):
        lines += ["  Exception thrown at", *frames(report, report["lastExceptionBacktrace"])]
    for number, thread in enumerate(report.get("threads", [])):
        if thread.get("triggered"):
            lines += [f"  Crashed thread {number}", *frames(report, thread.get("frames", []))]
    return "\n".join(lines)


def main(folder):
    folder = pathlib.Path(folder)
    # macOS writes under a hidden name first.
    for _ in range(60):
        time.sleep(1)
        if not any(folder.glob(".*.ips")):
            break
    found = sorted(path for path in folder.glob("*.ips") if path.stat().st_mtime > time.time() - 7200)
    for path in found:
        try:
            print(f"--- {path.name}\n{describe(path.read_text(errors='replace'))}")
        except (ValueError, AttributeError, TypeError) as error:
            print(f"--- {path.name} can't be read: {error}")
    if not found:
        print("No crash reports from the last two hours.")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path.home() / "Library/Logs/DiagnosticReports")

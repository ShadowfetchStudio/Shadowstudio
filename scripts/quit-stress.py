#!/usr/bin/env python3
"""Request Quit immediately during room changes and transfers into Edit, many times.

Usage: scripts/quit-stress.py DEBUG_APP SCRATCH_DIR [--rounds N] [--source-dir DIR] [--bound SECONDS]

Only the separately identified debug bundle is accepted. Every launch uses an isolated HOME and
library under SCRATCH_DIR and synthetic media. After each Quit the harness times the exit, looks
for helpers left behind and relaunches to check the project, the transferred media and the edit.
Exit status is 0 only when every launch exited within the bound and every check passed.
"""
import argparse, atexit, hashlib, json, os, plistlib, re, signal, subprocess, sys, tempfile, time
from pathlib import Path

import leftovers

ROOMS = ["Capture", "Import", "Wire", "Voice", "Edit", "Stream"]


def helpers(app):
    out = subprocess.run(["ps", "-axo", "pid=,command="], capture_output=True, text=True).stdout
    # Only programs started from inside the bundle (the app and its import engine). A wrapper
    # such as this harness or a lock tool merely names the app path as an argument.
    rows = (line.strip().split(None, 1) for line in out.splitlines())
    return [" ".join(row) for row in rows if len(row) == 2 and row[1].startswith(str(app) + "/")]


def launch(app, env, scenario, log, bound):
    env = dict(env, STUDIO_QUIT_STRESS=scenario)
    with open(log, "w") as out:
        proc = subprocess.Popen([str(app / "Contents/MacOS/Shadowstudio"), "-didOfferEngineSetup", "YES",
                                 "-didShowWelcome", "YES"], env=env, stdout=out, stderr=subprocess.STDOUT)
        atexit.register(proc.kill)  # The app must not outlive this script. Does nothing once the app has ended.
        start = time.time()
        quit_at = None
        while proc.poll() is None:
            text = Path(log).read_text(errors="replace")
            m = re.search(r"PROBE (?:quit|kill) at ([0-9.]+)", text)
            if m and quit_at is None:
                quit_at = float(m.group(1))
            if quit_at is not None and time.time() - quit_at > bound:
                break
            if quit_at is None and time.time() - start > 40:
                break
            time.sleep(0.01)
        ended = time.time()
        stalled = proc.poll() is None
        if stalled:
            proc.send_signal(signal.SIGTERM)
            try:
                proc.wait(3)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()
    text = Path(log).read_text(errors="replace")
    if quit_at is None:
        marker = re.search(r"PROBE (?:quit|kill) at ([0-9.]+)", text)
        if marker:
            quit_at = float(marker.group(1))
    left_now = helpers(app)
    deadline = time.time() + 3
    while helpers(app) and time.time() < deadline:
        time.sleep(0.1)
    left = helpers(app)
    exit_ms = (ended - quit_at) * 1000 if quit_at else None
    return dict(scenario=scenario, stalled=stalled, exit_ms=exit_ms, code=proc.returncode,
                helpers_at_exit=len(left_now), helpers_after_3s=left, text=text)


def integrity(text):
    m = re.search(r"PROBE integrity (.*)", text)
    if not m:
        return None
    return dict(kv.split("=", 1) for kv in m.group(1).split())


def main():
    p = argparse.ArgumentParser()
    p.add_argument("app", type=Path)
    p.add_argument("scratch", type=Path)
    p.add_argument("--rounds", type=int, default=2)
    p.add_argument("--source-dir", type=Path, help="Put the large transfer source on another volume to force a real copy")
    p.add_argument("--source-seconds", type=int, default=20)
    p.add_argument("--bound", type=float, default=8.0, help="Seconds allowed from Quit to process exit")
    p.add_argument("--scenario", help="Instead of the stress plan, run this probe scenario (e.g. latency) --times times")
    p.add_argument("--times", type=int, default=1)
    p.add_argument("--only", choices=["room", "transfer", "kill", "complete", "repeat", "direct"], help="Run only one kind of scenario")
    a = p.parse_args()
    app = a.app.resolve()
    with open(app / "Contents/Info.plist", "rb") as f:
        info = plistlib.load(f)
        if info.get("StudioSyntheticPreview") is not True or info.get("StudioSyntheticVoice") is not True:
            sys.exit("Rebuild the debug app for synthetic Stream and Voice inputs.")
        if info["CFBundleIdentifier"] != "studio.shadowfetch.shadowstudio.test":
            sys.exit("Refusing: not the debug test bundle")
    a.scratch.mkdir(parents=True, exist_ok=True)
    root = Path(tempfile.mkdtemp(prefix="quit.", dir=a.scratch.resolve()))
    print("Evidence in", root, flush=True)
    home = root / "home"
    (root / "tmp").mkdir(parents=True)
    home.mkdir()
    env = dict(os.environ, STUDIO_PROBE=str(root), HOME=str(home), CFFIXED_USER_HOME=str(home),
               TMPDIR=str(root / "tmp") + "/", CLIPSHADOWS_ROOT=str(root / "edit"), WIRESHADOWS_HOME=str(root / "wire"),
               VIDEOSHADOWS_HOME=str(root / "imports"), VOICESHADOWS_SUPPORT=str(root / "voice"))
    env.pop("VOICESHADOWS_ROOT", None)
    env.pop("VOICESHADOWS_RUNTIME", None)
    env.pop("VIDEOSHADOWS_ENGINE", None)
    env.pop("VIDEOSHADOWS_ENGINE_PYTHON", None)
    ff = ["ffmpeg", "-v", "error", "-y", "-threads", "3"]
    subprocess.run(ff + ["-f", "lavfi", "-i", "testsrc2=size=1280x720:rate=24", "-t", "4", "-pix_fmt", "yuv420p",
                         str(root / "test.mp4")], check=True)
    src_dir = (a.source_dir or root).resolve()
    source = src_dir / f"transfer-{root.name}.mov"
    subprocess.run(ff + ["-f", "lavfi", "-i", f"testsrc2=size=1920x1080:rate=30", "-t", str(a.source_seconds),
                         "-c:v", "libx264", "-preset", "ultrafast", "-qp", "0", "-pix_fmt", "yuv420p",
                         str(source)], check=True)
    env["STUDIO_STRESS_SOURCE"] = str(source)
    size = source.stat().st_size
    print(f"transfer source {source} {size / 1048576:.0f} MiB", flush=True)
    logs = root / "logs"
    logs.mkdir()
    # Two rooms leave settings files in the account's own Preferences folder, outside the private home.
    # Remove them however this ends. Every launch has quit by then.
    if env.get("STUDIO_PREFERENCES_ROOT"):
        (root / "preferences").mkdir(mode=0o700)
        env["STUDIO_PREFERENCES_ROOT"] = str(root / "preferences")
    else:
        atexit.register(lambda: leftovers.remove({leftovers.wire_settings(env["WIRESHADOWS_HOME"]),
                                                  *leftovers.stream_settings(logs.glob("*.log"))}))
    for number in (signal.SIGHUP, signal.SIGTERM):
        signal.signal(number, lambda number, _: sys.exit(128 + number))
    n = 0
    failures = []
    rows = []

    def run(scenario):
        nonlocal n
        n += 1
        r = launch(app, env, scenario, logs / f"{n:03d}-{scenario.replace(':', '-')}.log", a.bound)
        r["n"] = n
        return r

    setup = run("setup")
    base = integrity(setup["text"])
    if not base or setup["stalled"] or setup["code"] or setup["helpers_after_3s"] or base["orphans"] != "0":
        sys.exit("setup failed: " + setup["text"][-2000:])
    project = base["project"]
    transfers = int(base["transfers"])
    print("setup", base, flush=True)
    if a.scenario:
        for _ in range(a.times):
            r = run(a.scenario)
            print("EXIT", n, r["exit_ms"], r["helpers_at_exit"], len(r["helpers_after_3s"]), r["code"], flush=True)
            for line in r["text"].splitlines():
                if line.startswith("PROBE") and "quit at" not in line:
                    print(f"{r['n']:03d} {line}", flush=True)
            if r["stalled"] or r["code"] or r["helpers_after_3s"] or "PROBE FAILED" in r["text"]:
                failures.append(r["n"])
        source.unlink(missing_ok=True)
        sys.exit(1 if failures else 0)
    plan = []
    for _ in range(a.rounds):
        if a.only in ("direct", "repeat"):
            plan += [f"{a.only}:{d}" for d in (5, 20, 120, 250, 500)]
        if a.only == "complete":
            plan.append("complete")
        if a.only in (None, "room"):
            plan += [f"room:{room}:{d}" for d in (0, 40, 150) for room in ROOMS]
        if a.only in (None, "transfer"):
            plan += [f"transfer:{d}" for d in (0, 5, 20, 60, 120, 250, 500)]
        if a.only in (None, "kill"):
            plan += [f"kill:{d}" for d in (0, 5, 10, 20, 40, 80, 160)]
    for scenario in plan:
        r = run(scenario)
        v = run("verify")
        state = integrity(v["text"])
        problems = []
        added = None
        killed = scenario.startswith("kill")
        expected = -signal.SIGKILL if killed else 0
        if r["code"] != expected or r["exit_ms"] is None:
            problems.append("unexpected exit or no termination marker")
        if r["stalled"] or (r["exit_ms"] or 0) > a.bound * 1000:
            problems.append(f"no exit within {a.bound}s of Quit")
        if r["helpers_after_3s"]:
            problems.append("helpers left: " + "; ".join(h[:160] for h in r["helpers_after_3s"]))
        if "PROBE FAILED" in r["text"]:
            problems.append("probe failed")
        if v["stalled"] or v["code"] or v["helpers_after_3s"] or not state:
            problems.append("verify launch failed")
        else:
            # A killed transfer may commit or disappear. Both outcomes must be clean.
            for key in ("missing", "wrongSize", "dangling", "partial", "orphans"):
                if state[key] != "0":
                    problems.append(f"{key}={state[key]}")
            if state["unsaved"] != "false":
                problems.append("unsaved changes on reopen")
            if state["project"] != project:
                problems.append("project changed")
            if state["captions"] != "1":
                problems.append("caption lost")
            now = int(state["transfers"])
            if now < transfers or now > transfers + (0 if scenario.startswith("room") else 1):
                problems.append(f"transfers {transfers}->{now}")
            added = now - transfers
            if scenario == "complete" and added != 1:
                problems.append("requested copy never completed")
            transfers = now
        row = (f"{r['n']:03d} {scenario:<22} exit_ms={r['exit_ms'] and round(r['exit_ms'])} code={r['code']} "
               f"helpers_at_exit={r['helpers_at_exit']} " +
               (f"added={added} media={state['media']} clips={state['clips']} swept={state['swept']} "
                f"orphans={state['orphans']}" if state else "") +
               (" FAIL " + ", ".join(problems) if problems else " ok"))
        print(row, flush=True)
        rows.append(r)
        if problems:
            failures.append(row)
    # Read both from disk after relaunch. The app's size check alone does not
    # establish that every byte reached the right file.
    def digest(file):
        h = hashlib.sha256()
        with open(file, "rb") as f:
            for block in iter(lambda: f.read(1 << 20), b""):
                h.update(block)
        return h.digest()

    library = root / "edit" / "ClipData"
    saved = json.loads((library / "Projects" / (project + ".json")).read_text())
    names = [item["relativePath"] for item in saved["mediaPool"] if item["name"] == source.stem]
    if names:
        expected = digest(source)
        for name in names:
            if Path(name).name != name or digest(library / "media" / name) != expected:
                failures.append("content mismatch for " + name)
        print(f"SHA-256 checked {len(names)} transfers")
    if len(names) != transfers:
        failures.append("saved transfer count disagrees with relaunch")
    times = sorted(r["exit_ms"] for r in rows if r["exit_ms"] is not None and not r["stalled"]
                   and not r["scenario"].startswith("kill"))
    if times:
        print(f"exit ms median={times[len(times) // 2]:.0f} max={times[-1]:.0f} over {len(times)} exits", flush=True)
    print(f"{len(rows)} quits, {len(failures)} failures", flush=True)
    source.unlink(missing_ok=True)
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()

"""Interrupt only the synthetic Edit writer, then check recovery in a fresh worker.

Build the release tests first. Pass a disposable parent directory. On Xcode 27
the SwiftPM testing helper loads the test bundle in its own process. Killing
the outer swift-test command can leave the actual writer alive.
"""
import argparse
import os
from pathlib import Path
import pty
import select
import signal
import subprocess
import tempfile
import time


def xcrun(*args):
    return Path(subprocess.check_output(["xcrun", *args], text=True).strip())


def interrupt(command, env, log):
    master, slave = pty.openpty()
    try:
        with subprocess.Popen(command, env=env, stdout=slave, stderr=slave, start_new_session=True) as worker:
            deadline = time.monotonic() + 120
            output = bytearray()
            # Match the writer itself. Never signal a PID obtained from text.
            ready = f"CRASH READY pid={worker.pid} ".encode()
            try:
                while ready not in output:
                    if time.monotonic() > deadline or len(output) > 8 * 1024 * 1024:
                        raise RuntimeError(f"Writer missed the interruption point. See {log}")
                    if worker.poll() is not None:
                        raise RuntimeError(f"Writer exited early. See {log}")
                    if select.select([master], [], [], 0.2)[0]:
                        output.extend(os.read(master, 16384))
                if b"CRASH MISSED" in output:
                    raise RuntimeError(f"Operation already finished. See {log}")
            finally:
                if worker.poll() is None:
                    worker.kill()
                worker.wait(timeout=20)
                log.write_bytes(output)
            if worker.returncode != -signal.SIGKILL:
                raise RuntimeError(f"Expected SIGKILL. See {log}")
    finally:
        os.close(master)
        os.close(slave)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scratch", type=Path)
    parser.add_argument("--bin-dir", type=Path, default=Path(".build/release"))
    args = parser.parse_args()
    binary = args.bin_dir.resolve() / "ClipShadowsTests.xctest/Contents/MacOS/ClipShadowsTests"
    helper = xcrun("--find", "swift").parents[1] / "libexec/swift/pm/swiftpm-testing-helper"
    platform = xcrun("--sdk", "macosx", "--show-sdk-platform-path") / "Developer"
    if not helper.is_file() or not binary.is_file():
        parser.error("Build the release tests with Xcode 27 and check --bin-dir.")
    command = [helper, "--test-bundle-path", binary, "--no-parallel", "--filter"]
    tail = [binary, "--testing-library", "swift-testing"]
    args.scratch.mkdir(parents=True, exist_ok=True)
    run = Path(tempfile.mkdtemp(dir=args.scratch.resolve(), prefix="studio-interruptions-"))
    print(f"Evidence in {run}", flush=True)
    for mode in ("save", "copy", "export"):
        folder = run / mode
        for part in ("home", "tmp", "library"):
            (folder / part).mkdir(parents=True)
        home, tmp, library = map(str, (folder / "home", folder / "tmp", folder / "library"))
        env = dict(os.environ, HOME=home, CFFIXED_USER_HOME=home, TMPDIR=tmp + "/",
                   CS_TEST_ROOT=tmp, STUDIO_TEST_ROOT=tmp, CLIPSHADOWS_ROOT=library,
                   CS_CRASH_ROOT=library, CS_CRASH_MODE=mode, NSUnbufferedIO="YES",
                   DYLD_FRAMEWORK_PATH=str(platform / "Library/Frameworks"),
                   DYLD_LIBRARY_PATH=str(platform / "usr/lib"))
        env.pop("CS_CRASH_CHILD", None)
        interrupt(command + ["crashChild"] + tail, dict(env, CS_CRASH_CHILD="1"), folder / "writer.log")
        check = subprocess.run(command + ["crashRecovery"] + tail, env=env, stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, timeout=150)
        log = folder / "reopen.log"
        log.write_bytes(check.stdout)
        if check.returncode != 0 or b"Test crashRecovery() passed" not in check.stdout:
            raise RuntimeError(f"Recovery failed for {mode}. See {log}")
        print(f"Verified {mode} after SIGKILL", flush=True)


if __name__ == "__main__":
    main()

"""Opt-in macOS launch agent. Runs due jobs without storing authentication cookies."""

import contextlib
import os
import plistlib
import subprocess
import sys
import threading
from pathlib import Path

LABEL = "com.shadowfetchstudio.videoshadows.queue"
# VideoShadows was previously called VideoBot. Its opt-in agent ran the old VideoBot library; running both
# would process two copies of the same queue, so VideoShadows refuses to enable its own agent while the
# old one is loaded and offers to disable it. The old plist file is never edited or deleted.
LEGACY_LABEL = "com.shadowfetchstudio.videobot.queue"
# Only the shipped app sets this. Launch jobs belong to the person's account, not to the copy of the app
# that asks, so any other copy could stop or replace the ones the shipped app depends on.
MANAGE_ENV = "VIDEOSHADOWS_LAUNCH_JOBS"


def manages_jobs():
    return os.environ.get(MANAGE_ENV) == "1"


def _require_shipped_app():
    if not manages_jobs():
        raise ValueError("This is a test copy of Shadow Studio. It can’t turn background queues on or off.")


def _launchctl(*args, runner=subprocess.run):
    return runner(["launchctl", *args], capture_output=True, text=True)


def legacy_agent_path(home=None):
    return Path(home or Path.home()) / "Library/LaunchAgents" / (LEGACY_LABEL + ".plist")


def legacy_agent_loaded(runner=subprocess.run):
    return _launchctl("print", f"gui/{os.getuid()}/{LEGACY_LABEL}", runner=runner).returncode == 0


def legacy_agent_active(home=None, runner=subprocess.run):
    """True when VideoBot's background queue is installed and currently loaded by launchd."""
    if sys.platform != "darwin" or not legacy_agent_path(home).exists():
        return False
    return legacy_agent_loaded(runner)


def disable_legacy_agent(runner=subprocess.run):
    """Stop VideoBot's agent now and keep launchd from loading it at the next login.

    Uses ``launchctl bootout`` and ``launchctl disable``; the plist stays in ~/Library/LaunchAgents.
    Undo with ``launchctl enable gui/$(id -u)/com.shadowfetchstudio.videobot.queue``.
    """
    _require_shipped_app()
    domain = f"gui/{os.getuid()}"
    _launchctl("bootout", f"{domain}/{LEGACY_LABEL}", runner=runner)
    _launchctl("disable", f"{domain}/{LEGACY_LABEL}", runner=runner)
    if legacy_agent_loaded(runner):
        raise RuntimeError("VideoBot's background queue could not be stopped. Quit VideoBot and try again.")


def agent_config(executable, database, log_folder):
    return {
        "Label": LABEL,
        "ProgramArguments": [str(executable), "--background-queue", str(database)],
        "StartInterval": 60,
        "RunAtLoad": True,
        "ProcessType": "Background",
        "StandardOutPath": str(Path(log_folder) / "background.log"),
        "StandardErrorPath": str(Path(log_folder) / "background-error.log"),
    }


def install(database):
    _require_shipped_app()
    if sys.platform != "darwin" or not getattr(sys, "frozen", False):
        raise ValueError("Install the Apple silicon application in Applications before enabling background runs.")
    exe = Path(sys.executable).resolve()
    if "/Applications/" not in str(exe):
        raise ValueError("Move Shadow Studio to Applications first; the launch agent needs a stable application path.")
    if legacy_agent_active():
        raise ValueError(
            "VideoBot's background queue is still enabled. Turn it off first in Settings › Background Queue "
            "so the same downloads are not run twice."
        )
    folder = Path(database).parent
    agent = Path.home() / "Library/LaunchAgents" / (LABEL + ".plist")
    agent.parent.mkdir(parents=True, exist_ok=True)
    if agent.exists():
        raise ValueError("Background queue already configured. Disable it before reconfiguring.")
    with agent.open("xb") as stream:
        plistlib.dump(agent_config(exe, Path(database).resolve(), folder), stream)
    agent.chmod(0o600)
    try:
        subprocess.run(["launchctl", "bootstrap", f"gui/{os.getuid()}", str(agent)], check=True)
    except subprocess.CalledProcessError:
        agent.unlink()
        raise


def disable():
    _require_shipped_app()
    agent = Path.home() / "Library/LaunchAgents" / (LABEL + ".plist")
    if agent.exists():
        result = subprocess.run(["launchctl", "bootout", f"gui/{os.getuid()}", str(agent)], capture_output=True)
        if result.returncode:
            loaded = subprocess.run(["launchctl", "print", f"gui/{os.getuid()}/{LABEL}"], capture_output=True)
            if loaded.returncode == 0:
                raise RuntimeError("Background service could not be stopped; its configuration was retained.")
        agent.unlink()


def run(database):
    from .maintenance import open_library

    lease = open_library(database)
    try:
        return _run(database)
    finally:
        lease.close()


def _run(database):
    from .storage import Store
    from .runtime import Cancellation, configure_tool_path
    from .engine import run_queue

    store = Store(database)
    try:
        configure_tool_path()
        folder = store.setting("tool_path", "")
        if folder and Path(folder).is_dir():
            os.environ["PATH"] = folder + os.pathsep + os.environ.get("PATH", "")
        store.recover()
        poll_watches(store, Cancellation())
    finally:
        store.close()
    cancel, done = Cancellation(), threading.Event()

    def stop_when_paused():
        with contextlib.closing(Store(database)) as store:
            while not done.wait(1):
                if store.paused():
                    cancel.paused = True
                    return cancel.event.set()

    watcher = threading.Thread(target=stop_when_paused, daemon=True)
    watcher.start()
    try:
        # No auth persisted or inferred. Authenticated jobs must be run interactively.
        return run_queue(database, cancel, lambda *a, **k: None)
    finally:
        done.set()
        watcher.join()


def poll_watches(store, cancel):
    import time
    from .discovery import Discovery
    from .models import Options

    for watch in store.setting("watched_sources", []):
        cancel.check()
        key = "watch_last:" + watch["url"]
        if time.time() - store.setting(key, 0) < watch["minutes"] * 60:
            continue
        options = Options(**watch["options"])
        options.max_items = min(options.max_items, 100)
        discovery = Discovery(options, cancel, lambda *a, **k: None)
        items = discovery.inspect([watch["url"]])
        for item in items:
            store.add(item, options)
        store.set_setting(key, time.time())
        store.set_setting("watch_result:" + watch["url"], {"added_or_existing": len(items), "errors": discovery.errors})

"""Cancellation, diagnostics and safe event reporting."""

import importlib.metadata
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
from pathlib import Path
from urllib.parse import urlsplit, urlunsplit

# Library folder names. VideoShadows was previously called VideoBot; bundles and partial downloads
# written under the old names are still recognised so existing libraries keep resuming and recovering.
BUNDLE_PREFIX, LEGACY_BUNDLE_PREFIX = "VideoShadows-", "VideoBot-"
STAGING_DIR, LEGACY_STAGING_DIR = ".videoshadows-staging", ".videobot-staging"


def job_staging(root: Path, job_id: str) -> Path:
    """Job-owned partial-download folder; reuses a VideoBot-era folder so interrupted jobs can resume."""
    current = Path(root) / STAGING_DIR / job_id
    legacy = Path(root) / LEGACY_STAGING_DIR / job_id
    if not current.exists() and legacy.is_dir() and not legacy.is_symlink() and not legacy.parent.is_symlink():
        return legacy
    return current


def staging_folders(root: Path, job_id: str):
    """Every staging folder a job may own (current name first, then the VideoBot-era name)."""
    return [Path(root) / name / job_id for name in (STAGING_DIR, LEGACY_STAGING_DIR)]


def discard_staging(root: Path, job_id: str):
    """Remove a job's own partial folders after its verified bundle has been published."""
    for folder in staging_folders(root, job_id):
        if folder.is_dir() and not folder.is_symlink() and not folder.parent.is_symlink():
            shutil.rmtree(folder, ignore_errors=True)


def configure_tool_path():
    """Finder does not inherit shell profiles; find standard user-installed tools."""
    if sys.platform != "darwin":
        return
    entries = [entry for entry in os.environ.get("PATH", "").split(os.pathsep) if entry]
    for directory in (
        Path("/opt/homebrew/bin"),
        Path("/usr/local/bin"),
        Path.home() / ".local/bin",
        Path.home() / ".deno/bin",
    ):
        value = str(directory)
        if directory.is_dir() and value not in entries:
            entries.append(value)
    os.environ["PATH"] = os.pathsep.join(entries)


class Cancelled(Exception):
    pass


PARENT_ENV = "VIDEOSHADOWS_PARENT_PID"
_watched_parent = None


def watch_parent():
    """Worker processes started by the bridge stop when the bridge disappears (no orphaned downloads).

    The bridge sets VIDEOSHADOWS_PARENT_PID to its own pid. A worker remembers it, then hands its own pid
    to any nested worker it starts, so every level watches its direct parent.
    """
    global _watched_parent
    value = os.environ.get(PARENT_ENV, "")
    if value.isdigit():
        _watched_parent = int(value)
        os.environ[PARENT_ENV] = str(os.getpid())


def parent_gone():
    return _watched_parent is not None and os.getppid() != _watched_parent


class Cancellation:
    def __init__(self, path=None):
        self.path = Path(path) if path else None
        self.event = threading.Event()

    def cancelled(self):
        return self.event.is_set() or bool(self.path and self.path.exists()) or parent_gone()

    def check(self):
        if self.cancelled():
            raise Cancelled("Stopped; unfinished jobs can be retried.")

    def wait(self, seconds):
        end = time.monotonic() + seconds
        while time.monotonic() < end:
            self.check()
            self.event.wait(min(0.1, max(0, end - time.monotonic())))
        self.check()


def redact(text):
    def clean(match):
        try:
            p = urlsplit(match.group(0))
            host = p.hostname or ""
            if ":" in host:
                host = "[" + host + "]"
            if p.port:
                host += ":" + str(p.port)
            return urlunsplit((p.scheme, host, p.path, "[redacted]" if p.query else "", ""))
        except ValueError:
            return "[redacted URL]"

    text = re.sub(r'https?://[^\s<>"\']+', clean, str(text))
    # Header values can contain spaces (Bearer credentials) and multiple cookies.
    # Redact the whole remainder of that line, not merely its first token.
    text = re.sub(
        r"(?im)\b(proxy-authorization|authorization|set-cookie|cookie|token|password)[ \t]*[:=][^\r\n]*",
        r"\1=[redacted]",
        text,
    )
    return text[:4000]


def public_data(value):
    """Recursively sanitize strings at public log/export boundaries."""
    if isinstance(value, dict):
        return {
            key: public_data(item)
            for key, item in value.items()
            if key.lower() not in {"cookie_file", "cookie_browser", "password", "authorization", "cookies"}
        }
    if isinstance(value, list):
        return [public_data(item) for item in value]
    if isinstance(value, str):
        return redact(value)
    return value


# A support report leaves this Mac, so it is stricter than redact(), which keeps the path of an address for
# the library list. Matching is deliberately broad: losing a harmless line is better than keeping a secret.
_ADDRESS = re.compile(r"""(?i)\b(?:[a-z][a-z0-9+.-]{0,20}:(?:\\?/){2}|https?%3a%2f%2f|www\.)[^\s<>"']+""")
_CREDENTIAL_NAME = (
    r"(?:authorization|cookie|token|passw(?:or)?d|passphrase|secret|api[_-]?key|access[_-]?key|session|signature"
    r"|credential|csrf)[\w-]{0,40}"
)
_CREDENTIAL = re.compile(rf"""(?i)({_CREDENTIAL_NAME})(?:\\*["'])?[ \t]*[:=][^\r\n]*""")
_CREDENTIAL_FLAG = re.compile(rf"(?i)(--[\w-]{{0,40}}?{_CREDENTIAL_NAME})[ \t]+[^\r\n]+")
_BEARER = re.compile(r"(?i)\b(bearer)[ \t]+[^\r\n]+")


def _host_only(match):
    try:
        address = urlsplit(match.group(0).replace("\\/", "/"))
        host, port = address.hostname, address.port
    except ValueError:
        host = None
    if not host:
        return "[redacted address]"
    host = "[" + host + "]" if ":" in host else host
    return f"{address.scheme}://{host}" + (f":{port}" if port else "")


def report_data(value):
    """Reduce addresses to their host and remove credentials from everything in a support report."""
    if isinstance(value, dict):
        return {key: report_data(item) for key, item in value.items() if not re.search("(?i)" + _CREDENTIAL_NAME, key)}
    if isinstance(value, list):
        return [report_data(item) for item in value]
    if isinstance(value, str):
        value = _ADDRESS.sub(_host_only, value)
        for pattern in (_CREDENTIAL, _CREDENTIAL_FLAG, _BEARER):
            value = pattern.sub(r"\1=[redacted]", value)
    return value


def write_private(path, text):
    """Replace a file in one step with a copy only this user can read."""
    import tempfile

    path = Path(path)
    fd, temporary = tempfile.mkstemp(prefix="." + path.name[:40] + ".", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            stream.write(text)
        os.replace(temporary, path)
    except BaseException:
        Path(temporary).unlink(missing_ok=True)
        raise


def emit_stdout(kind, **data):
    print(json.dumps({"type": kind, **data}, ensure_ascii=True), flush=True)


class Logger:
    def __init__(self, emit):
        self.emit = emit

    def debug(self, msg):
        if not msg.startswith("[debug] "):
            self.emit("log", message=redact(msg))

    def warning(self, msg):
        self.emit("log", message=redact(msg), level="warning")

    def error(self, msg):
        self.emit("log", message=redact(msg), level="error")


def diagnostics():
    from . import __version__

    result = {
        "version": __version__,
        "python": sys.version.split()[0],
        "tools": {n: shutil.which(n) for n in ("ffmpeg", "ffprobe", "deno", "node")},
        "packages": {},
    }
    for name in ("yt-dlp", "yt-dlp-ejs", "playwright", "PySide6-Essentials"):
        try:
            result["packages"][name] = importlib.metadata.version(name)
        except importlib.metadata.PackageNotFoundError:
            result["packages"][name] = None
    try:
        from playwright.sync_api import sync_playwright

        with sync_playwright() as pw:
            browser = pw.chromium.launch(headless=True, timeout=15000)
            browser.close()
            result["chromium"] = True
    except Exception:
        result["chromium"] = False
    return result


def run_checked(command, cancel, timeout=120, guard=None):
    """Poll child operations so cancellation does not wait for ffprobe/ffmpeg."""
    process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    started = time.monotonic()
    try:
        while True:
            cancel.check()
            if guard:
                guard()
            if time.monotonic() - started > timeout:
                raise TimeoutError(f"{Path(command[0]).name} exceeded its time budget")
            try:
                out, err = process.communicate(timeout=0.2)
                if process.returncode:
                    raise RuntimeError(redact(err[-2000:]) or "Media operation failed")
                return out
            except subprocess.TimeoutExpired:
                pass
    finally:
        if process.poll() is None:
            process.terminate()
            try:
                process.communicate(timeout=2)
            except subprocess.TimeoutExpired:
                process.kill()
                process.communicate()


def media_probe(path, cancel, audio_only=False):
    if not shutil.which("ffprobe"):
        raise RuntimeError("ffprobe is missing. Install FFmpeg and run Diagnostics.")
    # Probe formats/streams only, not untrusted embedded URLs or playlists.
    cmd = [
        "ffprobe",
        "-v",
        "error",
        "-protocol_whitelist",
        "file,pipe,crypto",
        "-show_format",
        "-show_streams",
        "-of",
        "json",
        str(path),
    ]
    data = json.loads(run_checked(cmd, cancel))
    types = {s.get("codec_type") for s in data.get("streams", [])}
    if "audio" not in types if audio_only else "video" not in types:
        raise ValueError("The downloaded file does not contain the requested media stream.")
    if not audio_only:
        video = [
            s
            for s in data.get("streams", [])
            if s.get("codec_type") == "video" and not s.get("disposition", {}).get("attached_pic")
        ]
        format_name = data.get("format", {}).get("format_name", "")
        if not video or format_name.endswith("_pipe") or format_name in ("image2", "image2pipe"):
            raise ValueError("The input is a still image or cover art, not a video.")
    if Path(path).stat().st_size == 0:
        raise ValueError("The downloaded file is empty.")
    return data


def terminate_process_tree(process):
    """Terminate a managed process and descendants, including detached children."""
    import signal
    import psutil

    try:
        children = psutil.Process(process.pid).children(recursive=True)
    except psutil.NoSuchProcess:
        children = []
    if os.name == "nt":
        subprocess.run(["taskkill", "/PID", str(process.pid), "/T", "/F"], capture_output=True, timeout=10)
    else:
        try:
            os.killpg(process.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
    try:
        process.wait(timeout=1)
    except subprocess.TimeoutExpired:
        process.kill()
    for child in children:
        try:
            if child.is_running():
                child.kill()
        except psutil.NoSuchProcess:
            pass
    psutil.wait_procs(children, timeout=2)
    process.wait(timeout=5)


def configure_audio_backend():
    """Avoid Qt's PipeWire probe on minimal Linux hosts without a running service."""
    if sys.platform != "linux" or os.environ.get("QT_AUDIO_BACKEND"):
        return
    runtime = os.environ.get("PIPEWIRE_RUNTIME_DIR") or os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"
    if not (Path(runtime) / os.environ.get("PIPEWIRE_REMOTE", "pipewire-0")).exists():
        os.environ["QT_AUDIO_BACKEND"] = "pulseaudio"


def sha256_file(path: Path, cancel=None) -> str:
    import hashlib

    digest = hashlib.sha256()
    with Path(path).open("rb") as handle:
        while chunk := handle.read(1024 * 1024):
            if cancel is not None:
                cancel.check()
            digest.update(chunk)
    return digest.hexdigest()


def dir_bytes(root: Path) -> int:
    total = 0
    stack = [str(root)]
    while stack:
        current = stack.pop()
        try:
            with os.scandir(current) as it:
                for entry in it:
                    try:
                        if entry.is_dir(follow_symlinks=False):
                            stack.append(entry.path)
                        elif entry.is_file(follow_symlinks=False):
                            total += entry.stat(follow_symlinks=False).st_size
                    except OSError:
                        continue
        except OSError:
            continue
    return total


H264_ARGS = ["-map", "0:v:0", "-map", "0:a?", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", "-c:a", "aac"]


def ffmpeg_base(overwrite=True) -> list[str]:
    return [
        "ffmpeg",
        "-v",
        "error",
        "-nostdin",
        "-y" if overwrite else "-n",
        "-protocol_whitelist",
        "file,pipe,crypto",
    ]


def read_safe_json(path: Path, max_bytes: int, error: str = "Unsafe or oversized JSON file"):
    path = Path(path)
    if path.is_symlink() or not path.is_file() or path.stat().st_size > max_bytes:
        raise ValueError(error)
    return json.loads(path.read_text(encoding="utf-8"))


def walk_manifests(root: Path, cancel, *, strict_depth=False):
    for count, (directory, dirs, files) in enumerate(os.walk(root, followlinks=False), 1):
        cancel.check()
        if count > 20000:
            raise ValueError("Search exceeded 20,000 folders. Choose a narrower parent folder.")
        dirs[:] = [d for d in dirs if not d.startswith(".") and not (Path(directory) / d).is_symlink()]
        if len(Path(directory).relative_to(root).parts) >= 8:
            if strict_depth and dirs:
                raise ValueError("Search exceeded eight folder levels. Choose a narrower parent folder.")
            dirs[:] = []
        if "manifest.json" in files:
            yield Path(directory)


def load_cookie_jar(options):
    if not (options.cookie_file or options.cookie_browser):
        return None
    from yt_dlp.cookies import load_cookies

    browser = (options.cookie_browser,) if options.cookie_browser else None
    jar = load_cookies(options.cookie_file or None, browser, None)
    if options.cookie_file:
        _mark_http_only(jar, options.cookie_file)
    return jar


def _mark_http_only(jar, path):
    """yt-dlp reads ``#HttpOnly_`` lines of a cookie file but drops the flag, so put it back."""
    prefix = "#HttpOnly_"
    with Path(path).expanduser().open(encoding="utf-8") as stream:
        fields = [line[len(prefix) :].rstrip("\r\n").split("\t") for line in stream if line.startswith(prefix)]
    marked = {(f[0], f[2], f[5]) for f in fields if len(f) == 7}
    for cookie in jar:
        if (cookie.domain, cookie.path, cookie.name) in marked:
            cookie.set_nonstandard_attr("HttpOnly", None)


def playwright_cookies(source):
    jar = load_cookie_jar(source) if hasattr(source, "cookie_file") else source
    if not jar:
        return []
    return [
        {
            "name": c.name,
            "value": c.value,
            "domain": c.domain,
            "path": c.path or "/",
            "secure": c.secure,
            "httpOnly": c.has_nonstandard_attr("HttpOnly"),
            **({"expires": c.expires} if getattr(c, "expires", None) and c.expires > 0 else {}),
        }
        for c in jar
    ]


def run_task_subprocess(request, on_event, on_tick=None, *, prefix="videoshadows-", env=None, before_spawn=None):
    import tempfile

    with tempfile.TemporaryDirectory(prefix=prefix) as temporary:
        root = Path(temporary)
        req_path, log = root / "request.json", root / "events.jsonl"
        payload = {**request, "event_path": str(log)}
        payload.setdefault("cancel_path", str(root / "cancel"))
        req_path.write_text(json.dumps(payload), encoding="utf-8")
        req_path.chmod(0o600)
        command = (
            [sys.executable, "--worker-task", str(req_path)]
            if getattr(sys, "frozen", False)
            else [sys.executable, "-m", "videoshadows.cli", "_task", str(req_path)]
        )
        kwargs = (
            {"creationflags": subprocess.CREATE_NEW_PROCESS_GROUP} if os.name == "nt" else {"start_new_session": True}
        )
        process = None
        try:
            with (
                log.open("w", encoding="utf-8") as output,
                log.open("r", encoding="utf-8", errors="replace") as incoming,
            ):
                if before_spawn and before_spawn():
                    return None
                process = subprocess.Popen(command, stdout=output, stderr=output, env=env, **kwargs)
                buffer = ""
                idle_polls = 0
                while True:
                    if on_tick:
                        on_tick(process, Path(payload["cancel_path"]))
                    chunk = incoming.read()
                    if chunk:
                        idle_polls = 0
                        buffer += chunk
                        lines = buffer.split("\n")
                        buffer = lines.pop()
                        for line in lines:
                            try:
                                event = json.loads(line)
                            except json.JSONDecodeError:
                                if line.strip():
                                    on_event({"type": "log", "message": redact(line)})
                                continue
                            if isinstance(event, dict) and "type" in event:
                                on_event(event)
                    if process.poll() is not None and not chunk:
                        break
                    idle_polls = min(idle_polls + 1, 5)
                    time.sleep(0.01 * idle_polls)
                return process.returncode
        finally:
            if process and process.poll() is None:
                terminate_process_tree(process)

"""Cancellation, diagnostics and safe event reporting."""

import importlib.metadata
import json
import os
import re
import shutil
import stat
import subprocess
import sys
import threading
import time
from contextlib import suppress
from functools import partial
from pathlib import Path
from urllib.parse import unquote, urlsplit, urlunsplit

# Library folder names. Import was VideoBot, then VideoShadows; bundles and partial downloads written
# under the old names are still recognised so existing libraries keep resuming and recovering.
BUNDLE_PREFIX, LEGACY_BUNDLE_PREFIXES = "Shadow Studio ", ("VideoShadows-", "VideoBot-")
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
    """Recovery has no proof of file ownership. Only prune an empty job directory."""
    if not re.fullmatch(r"[a-zA-Z0-9_-]{1,64}", job_id):
        return
    for folder in staging_folders(root, job_id):
        with suppress(OSError):
            parent = os.open(folder.parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
            try:
                os.rmdir(job_id, dir_fd=parent)
            finally:
                os.close(parent)


def configure_tool_path():
    """Finder does not inherit shell profiles; find app-managed and standard user-installed tools."""
    if sys.platform != "darwin":
        return
    entries = [entry for entry in os.environ.get("PATH", "").split(os.pathsep) if entry]
    test_root = os.environ.get("STUDIO_TEST_ROOT")
    managed = (
        Path(test_root) / "tools"
        if test_root
        else Path.home() / "Library/Application Support/Shadow Studio/tools"
    )
    if managed.is_dir():
        value = str(managed)
        if value not in entries:
            entries.insert(0, value)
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
        self.paused = False  # Set before the event when a pause of the queue is the reason to stop.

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


# Where an address starts: any scheme, plain or escaped as in JSON, scripts and queries, or a bare "www.".
_START = re.compile(
    r"(?i)(?:(?<![a-z0-9+.-])[a-z][a-z0-9+.-]{0,20}|https?)"
    r"(?::(?:\\*/|\\+u002f){2}|%(?:25)*3a(?:%(?:25)*2f){2})|(?<![a-z0-9])www\.(?=\w)"
)
_SPACE = re.compile(r"\s")
_TRAILING = ":,.;!)}>'\""


# An address without its scheme, as people type it. It needs a name and password, or a host and then a path or query. A
# host has a real ending or a port, so that words such as "and/or", "H.264/AAC" and "50/100", file paths and version
# numbers are left alone.
#
# These patterns read text that a page chose, so their time must grow with its length and not with its square. Where a
# search could begin again inside a part that has already failed, that part is an alternative of its own and is passed
# over in one step. Group 1 is set only for a real find. No length is limited: a limit would show what lies beyond it.
_HOST_LABELS = r"(?:(?:[\w-]+[.\u3002])+(?!js\b)(?:xn--[a-z0-9-]+|[^\W\d_]{2,})\.?)"
_HOST_NUMBERS = r"(?:[\w-]*\d{1,3}(?:\.\d{1,3}){3}|localhost)"
_IPV6 = r"\[[0-9a-f.]*:[\w:.%]*\]"
_NAME_START, _NAME = r"(?<![^\s\"'(<\[{=,;|@])", r"[^\s:/\"'(<\[{=,;|]+"
_HOST_START = r"(?<![\w-])(?<![^/:]/)(?<!\A/)(?<!\w\.)"
_PORT, _MORE = r"(?::\d{1,5})?", r"(?=[/?#][^\s\w]*\w)"
_BARE = (
    re.compile(rf"(?i){_NAME_START}(?:(?!\d+:){_NAME}:(?!/)(?:(\S*@(?=[\w\[]))|\S*)|{_NAME})"),
    re.compile(
        rf"(?i){_HOST_START}(?:({_HOST_LABELS}{_PORT}(?!/Contents\b){_MORE})|[\w-]+(?:[.\u3002][\w-]+)*)"
    ),
    re.compile(
        rf"(?i)((?:{_HOST_START}(?:{_HOST_NUMBERS}{_PORT}(?!/Contents\b)"
        rf"|[^\W\d][\w-]*:\d{{2,5}}(?!/\d+(?:[^\w/?#]|\Z)))|{_IPV6}{_PORT}){_MORE})"
        rf"|{_IPV6}{_PORT}(?=[/?#])[^\s\w]*"
    ),
)
# Only the name and password, for messages in the app. File paths pass through the same function.
_REST = r"(?:(?!\\{0,3}\"\s*[:,])\S)*"
_SHOWN_NAME = re.compile(
    rf"(?i){_NAME_START}(?:{_NAME}:(?!/)"
    rf"(?:({_REST}@(?={_HOST_LABELS}|{_HOST_NUMBERS}|{_IPV6}|[\w-]+[:/?#]))|{_REST})|{_NAME})"
)
_ESCAPED = re.compile(
    r"(?i)((?:%(?:25)*[89a-f][0-9a-f])+)|%(?:25)*(2f|3a|3f|23|40|5b|5d)"
    r"|(?<!\\)\\+(?:u(00(?:2f|3a|3f|23|40)|(?!00[0-7])[0-9a-f]{4})|/)"
)


def _unescape(match):
    """The letter or the mark that divides an address, written plainly. Spaces stay escaped: they end an address."""
    encoded, mark, code = match.groups()
    if encoded:
        plain = unquote(re.sub("(?i)%(?:25)+", "%", encoded))
    else:
        plain = chr(int(mark or code, 16)) if mark or code else "/"
    return match[0] if re.search(r"\s", plain) else plain


def _bare_addresses(text):
    """A search for the next place, from a position on, where an address without a scheme starts. One with a name comes
    before its host. A find that began before the position is searched for again, because it can hide a later one."""
    found = [None] * len(_BARE)

    def search(at):
        for index, pattern in enumerate(_BARE):
            if found[index] is None or found[index] and found[index].start() < at:
                found[index] = next((match for match in pattern.finditer(text, at) if match[1] is not None), False)
        return min((match for match in found if match), key=lambda match: match.start(), default=None)

    return search


def _clean_addresses(text, clean, search=None):
    """Replace every address in a message with ``clean(address)``.

    Almost any character is legal in an address, or appears in one anyway, so none of them ends it. It runs to
    the next space. Only when it opened with a quotation mark can it end sooner, or later: at that same mark,
    where nothing that could belong to the address follows. When in doubt too much is removed, never too little.
    """
    parts, at, space = [], 0, -1
    search = search or partial(_START.search, text)
    while found := search(at):
        start = found.start()
        if space < found.end():  # Otherwise it is still the next one.
            after = _SPACE.search(text, found.end())
            space = after.start() if after else len(text)
        end = space
        quoted = False
        if start and text[start - 1] in "'\"":
            mark = start - 1
            while mark and text[mark - 1] == "\\":
                mark -= 1
            follows = r"[\])}]*[,:;.]?(?=\s|\Z)"
            if text[start - 1] == '"':
                follows = rf"(?:{follows}|[\])}}]*,\\*\"[\w-]+\\*\":)"
            line = text.find("\n", start, start + 8192)
            line = line if line >= 0 else min(len(text), start + 8192)
            closing = re.compile(r"(?<!\\)" + re.escape(text[mark:start]) + follows)
            if close := closing.search(text, found.end(), line):
                quoted, end = True, close.start()
        address = text[start:end]
        if not quoted and (start or end < len(text)):
            address = address.rstrip(_TRAILING)
        parts += [text[at:start], clean(address)]
        at = start + len(address)
    return "".join(parts) + text[at:]


def _parse_address(address):
    """Split an address, however it was escaped. Returns (parts, host with port, whether the host was plain)."""
    text, escaped, layers = address, False, 0
    while "%" in text and re.match(r"(?i)[a-z0-9+.-]+%(?:25)*3a", text):
        layers += 1
        if layers > 8:  # Nobody escapes an address this often, and each layer reads all of it again.
            raise ValueError("not a plain address")
        text, escaped = unquote(text), True
    text = re.sub(r"(?<!\\)\\+u00([0-9a-fA-F]{2})", lambda m: chr(int(m[1], 16)), text)
    text = re.sub(r"(?<!\\)\\+/", "/", text)
    parts = urlsplit(text if "://" in text[:30] else "https://" + text)
    netloc = parts.netloc.rpartition("@")[2]
    host = re.match(r"(?:\[[\w:.%]+\]|[\w.-]+)(?::\d+(?!\w))?", netloc)
    rest = netloc[host.end() :] if host else ""
    if not host or re.match(r":\w", rest):  # A name and password without their "@" look like a host and port.
        raise ValueError("not a plain address")
    return parts, host[0].lower(), not escaped and rest in ("", ":")


# What follows a double slash in a path, up to the next slash, and the end of a name and password in it.
_INNER = re.compile(r"(?i)(//(?!/)|(?:%(?:25)*2f){2})([^/\s]*)")
_SIGN = re.compile(r"(?i)@|%(?:25)*40")


def _without_name(match):
    signs = [sign.end() for sign in _SIGN.finditer(match[2])]
    return match[1] + match[2][signs[-1] if signs else 0 :]


def _without_query(address):
    try:
        if address[:8].lower() == "file:///":
            return address
        parts, host, plain = _parse_address(address)
    except ValueError:
        return "[redacted URL]"
    if plain:
        # Another address, with its own name and password, can follow in the same word.
        path = _INNER.sub(_without_name, parts.path)
        path, query, _ = re.sub(r"(?i)%(?:25)*3f", "?", path).partition("?")
        text = urlunsplit((parts.scheme, host, path, "[redacted]" if query or parts.query else "", ""))
    else:
        text = f"{parts.scheme}://{host}/[redacted]"
    return text if "://" in text and not address[:4].lower() == "www." else text.partition("://")[2]


# A query without its address: libraries report "with url: /path?key=value", and people leave out the "https://".
_QUERY = re.compile(
    r"(?i)(\b(?:url|path): ?/[^\s?]*)\?\S+|(\?)(?=[^\s=]{1,400}=)\S+"
    r"|\b(?:url|path): ?/(?:(?!(?:url|path): )[^\s?])*"  # No query follows. Passed over, as in the patterns above.
)


def _without_queries(text):
    return _QUERY.sub(lambda m: (m[1] or "") + "?[redacted]" if m[1] or m[2] else m[0], text)


def redact(text):
    text = _clean_addresses(str(text), _without_query)
    text = _SHOWN_NAME.sub(lambda m: m[0] if m[1] is None else "", text)
    text = _without_queries(text)
    # Header values can contain spaces (Bearer credentials) and multiple cookies.
    # Redact the whole remainder of that line, not merely its first token.
    text = re.sub(
        r"(?im)\b(proxy-authorization|authorization|set-cookie|cookie|token|password)[ \t]*[:=][^\r\n]*",
        r"\1=[redacted]",
        text,
    )
    return text[:4000]


def _last_part(text, size=2000):
    """The end of a long message, cut at a space so that it cannot begin inside an address."""
    return text if len(text) <= size else (re.split(r"\s", text[-size:], maxsplit=1) + [""])[1]


def redact_address(address):
    """redact() for one whole address as it was typed: possibly with spaces, or without the "https://" it gets here."""
    address = str(address).strip()
    if not re.search(r"[/?#@:]", address):
        return redact(address)
    typed = re.sub(r"\s", "%20", address)
    return redact(typed if "://" in typed else "https://" + typed)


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
_PATH = re.compile(r"(?i)\b(url|path): ?/[^\r\n]*?(?= \(|[\r\n]|$)")
_CREDENTIAL_NAME = (
    r"(?:authorization|cookie|token|passw(?:or)?d|passphrase|secret|api[_-]?key|access[_-]?key|session|signature"
    r"|credential|csrf)[\w-]{0,40}"
)
_CREDENTIAL = re.compile(rf"""(?i)({_CREDENTIAL_NAME})(?:\\*["'])?[ \t]*[:=][^\r\n]*""")
_CREDENTIAL_FLAG = re.compile(rf"(?i)(--[\w-]{{0,40}}?{_CREDENTIAL_NAME})[ \t]+[^\r\n]+")
_BEARER = re.compile(r"(?i)\b(bearer)[ \t]+[^\r\n]+")


def _host_only(address):
    try:
        parts, host, _ = _parse_address(address)
    except ValueError:
        return "[redacted address]"
    return f"{parts.scheme}://{host}"


def _bare_host_only(address):
    try:
        return _parse_address(address)[1] + "/[redacted]"
    except ValueError:
        return "[redacted address]"


def report_data(value):
    """Reduce addresses to their host and remove credentials from everything in a support report."""
    if isinstance(value, dict):
        return {key: report_data(item) for key, item in value.items() if not re.search("(?i)" + _CREDENTIAL_NAME, key)}
    if isinstance(value, list):
        return [report_data(item) for item in value]
    if isinstance(value, str):
        value = _clean_addresses(value, _host_only)
        plain = _ESCAPED.sub(_unescape, value)
        cleaned = _clean_addresses(plain, _bare_host_only, _bare_addresses(plain))
        value = _without_queries(value if cleaned == plain else cleaned)
        value = _PATH.sub(r"\1: [redacted]", value)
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
    for name in ("yt-dlp", "yt-dlp-ejs", "playwright"):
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


def run_checked(command, cancel, timeout=120, guard=None, *, cwd=None):
    """Poll child operations so cancellation does not wait for ffprobe/ffmpeg."""
    process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, cwd=cwd)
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
                    raise RuntimeError(redact(_last_part(err)) or "Media operation failed")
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


def sha256_file(path: Path, cancel=None) -> str:
    import hashlib

    digest = hashlib.sha256()

    def open_regular(name, flags):
        fd = os.open(name, flags | os.O_NOFOLLOW | os.O_NONBLOCK)
        try:
            if not stat.S_ISREG(os.fstat(fd).st_mode):
                raise OSError("The file changed type.")
            return fd
        except BaseException:
            os.close(fd)
            raise

    with open(path, "rb", opener=open_regular) as handle:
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


def run_task_subprocess(
    request, on_event, on_tick=None, *, prefix="videoshadows-", env=None, before_spawn=None, download_fd=None
):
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
        if download_fd is not None:
            # A dedicated child can safely work relative to the pinned directory, even after it moves.
            kwargs["pass_fds"] = (download_fd,)
            env = {**(os.environ if env is None else env), "STUDIO_DOWNLOAD_FD": str(download_fd)}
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

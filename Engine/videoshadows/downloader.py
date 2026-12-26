"""Download into job-owned staging; validate before publishing a complete bundle."""

import hashlib
import json
import os
import re
import shutil
import stat
import time
import uuid
from contextlib import ExitStack, suppress
from dataclasses import asdict
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from pathlib import Path
from urllib.parse import urlsplit

import requests
import yt_dlp
from yt_dlp.utils import download_range_func

from . import publication
from .library import published_bundle
from .models import Candidate, Options, request_identity
from .runtime import (
    BUNDLE_PREFIX,
    H264_ARGS,
    Logger,
    dir_bytes,
    discard_staging,
    ffmpeg_base,
    job_staging,
    load_cookie_jar,
    media_probe,
    playwright_cookies,
    redact,
    redact_address,
    run_checked,
    run_task_subprocess,
)

_RESERVED_NAMES = set("CON PRN AUX NUL".split()) | {f"{p}{i}" for p in ("COM", "LPT") for i in range(10)}


def format_selector(options):
    if options.audio_only:
        return "bestaudio/best"
    direction = "worst" if options.quality == "worst" else "best"
    ceiling = f"[height<={options.quality}]" if options.quality.isdigit() else ""
    if options.container == "webm":
        return f"{direction}video{ceiling}[ext=webm]+{direction}audio[ext=webm]/{direction}{ceiling}[ext=webm]"
    if options.container == "mp4" or options.editing_compatible:
        # Preference within a hard height limit; ffmpeg handles compatible remux.
        return f"{direction}video{ceiling}[ext=mp4]+{direction}audio[ext=m4a]/{direction}{ceiling}[ext=mp4]/{direction}video{ceiling}+{direction}audio/{direction}{ceiling}"
    return f"{direction}video{ceiling}+{direction}audio/{direction}{ceiling}"


def origin_referrer(page, media):
    """The page's origin for the media host, or nothing when a secure page links to insecure media."""
    source = urlsplit(page)
    if not source.netloc or (source.scheme == "https" and urlsplit(media).scheme != "https"):
        return ""
    return f"{source.scheme}://{source.netloc}/"


class MediaSession(requests.Session):
    """Applies the same rule when a transfer is redirected."""

    def rebuild_auth(self, prepared_request, response):
        super().rebuild_auth(prepared_request, response)
        referrer = prepared_request.headers.get("Referer")
        if referrer and not origin_referrer(referrer, prepared_request.url):
            del prepared_request.headers["Referer"]


def common_options(options, emit, cancel):
    def hook(_):
        cancel.check()

    result = {
        "quiet": True,
        "no_warnings": False,
        "logger": Logger(emit),
        "socket_timeout": 15,
        "retries": options.retries,
        "fragment_retries": options.retries,
        "extractor_retries": options.retries,
        "progress_hooks": [hook],
        "noplaylist": True,
        "ratelimit": options.rate_limit or None,
        "ignoreerrors": False,
        "js_runtimes": {},
    }
    for runtime in ("deno", "node"):
        if shutil.which(runtime):
            result["js_runtimes"][runtime] = {"path": shutil.which(runtime)}
            break
    if options.cookie_file:
        result["cookiefile"] = str(Path(options.cookie_file).expanduser())
    elif options.cookie_browser:
        result["cookiesfrombrowser"] = (options.cookie_browser,)
    return result


_CHANGED = "The download folder or its contents changed. Check the destination and retry."
_SUBTITLES = {".vtt", ".srt", ".ass", ".lrc"}
_IMAGES = {".jpg", ".jpeg", ".png", ".webp"}
_FRAGMENT = re.compile(r"media(?:\.[\w-]+)+\.(?:part(?:-Frag\d+(?:\.part)?)?|ytdl)")
_DIRECT = re.compile(r"direct(?:-[0-9a-f]{32})?\.part")


def _identity(status):
    if not stat.S_ISREG(status.st_mode) or status.st_nlink != 1:
        raise ValueError("The download contains a link or a non-regular file.")
    return status.st_dev, status.st_ino, status.st_size, status.st_mtime_ns, status.st_ctime_ns


class _Folder:
    """Keep every directory open. Mutate only direct children and check the visible chain at boundaries."""

    def __init__(self, stack, path, parent=None, *, fresh=False):
        self.path, self.parent = path, parent
        self.owned = {}
        flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
        if parent is None:
            self.fd = os.open(path, flags)
        else:
            parent.check()
            if path.parent != parent.path or path.name in ("", ".", ".."):
                raise ValueError(_CHANGED)
            try:
                os.mkdir(path.name, 0o700, dir_fd=parent.fd)
            except FileExistsError:
                if fresh:
                    raise
            self.fd = os.open(path.name, flags, dir_fd=parent.fd)
        stack.callback(os.close, self.fd)
        self.check()

    def check(self):
        if self.parent:
            self.parent.check()
        if not os.path.samestat(self.path.lstat(), os.fstat(self.fd)):
            raise ValueError(_CHANGED)

    def identity(self, name):
        if Path(name).name != name or name in ("", ".", ".."):
            raise ValueError("Invalid transfer file name.")
        return _identity(os.stat(name, dir_fd=self.fd, follow_symlinks=False))

    def create(self, name):
        fd = os.open(name, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600, dir_fd=self.fd)
        return os.fdopen(fd, "wb")

    def record(self, path, expected=None):
        self.check()
        if path.parent != self.path:
            raise ValueError("Invalid transfer output path.")
        current = self.identity(path.name)
        if expected is not None and current != expected:
            raise ValueError(_CHANGED)
        self.owned[path.name] = current

    def verify(self):
        self.check()
        if any(self.identity(name) != expected for name, expected in self.owned.items()):
            raise ValueError(_CHANGED)

    def transfer_bytes(self):
        # Restarted direct transfers retain earlier partials for safe recovery.
        # Exclude only files whose ownership and full identity we can still prove.
        self.verify()
        retained = sum(identity[2] for name, identity in self.owned.items() if _DIRECT.fullmatch(name))
        current = sum(identity[2] for identity in self.owned.values()) - retained
        total = dir_bytes(self.path)
        self.verify()
        return max(current, total - retained)

    def retire(self):
        # Never walk a reused job folder. An unrecognised or changed file is left for explicit maintenance.
        with suppress(OSError, ValueError):
            self.verify()
            for name, expected in self.owned.items():
                if self.identity(name) == expected:
                    os.unlink(name, dir_fd=self.fd)
            self.check()
            os.rmdir(self.path.name, dir_fd=self.parent.fd)

    def receipt(self, partial):
        # Direct transfers restart. Distinguish an interrupted write from a file with the same name.
        value = os.fstat(self.fd).st_ino, partial
        return ".restart-" + hashlib.sha256(repr(value).encode()).hexdigest()

    def reusable(self, direct):
        names = set(os.listdir(self.fd))
        if not names:
            return True
        try:
            if direct:
                prior = {}
                for name in names:
                    if _DIRECT.fullmatch(name):
                        prior[name] = self.identity(name)
                        receipt = self.receipt(prior[name])
                        prior[receipt] = self.identity(receipt)
                        if prior[receipt][2]:
                            return False
                if names != prior.keys():
                    return False
                self.owned.update(prior)
                return True
            # Only ordinary, unshared fragment state may be passed back to the extractor.
            return all(_FRAGMENT.fullmatch(name) and self.identity(name) for name in names)
        except (OSError, ValueError):
            return False

    def resume_fragments(self, previous, budget):
        """An interrupted extractor can leave captions beside resumable fragments. Isolate the fragments."""
        copied = 0
        for name in os.listdir(previous.fd):
            if not _FRAGMENT.fullmatch(name):
                continue
            try:
                expected = previous.identity(name)
            except ValueError:
                continue  # No links or special files. Leave the original directory intact.
            previous.check()
            fd = os.open(name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=previous.fd)
            with os.fdopen(fd, "rb") as source, self.create(name) as target:
                if _identity(os.fstat(fd)) != expected:
                    raise ValueError(_CHANGED)
                while block := source.read(1024 * 1024):
                    copied += len(block)
                    budget(self.path, copied)
                    target.write(block)
                if previous.identity(name) != expected:
                    raise ValueError(_CHANGED)

    def package(self, source, ready, name, cancel):
        """Hash the pinned file and move that single output to a private bundle on the same disk."""
        self.verify()
        expected = self.owned[source.name]
        digest = hashlib.sha256()
        fd = os.open(source.name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=self.fd)
        with os.fdopen(fd, "rb") as stream:
            if _identity(os.fstat(fd)) != expected:
                raise ValueError(_CHANGED)
            while block := stream.read(1024 * 1024):
                cancel.check()
                digest.update(block)
            self.verify()
            ready.check()
            publication._rename_new(source.name, name, src_dir_fd=self.fd, dst_dir_fd=ready.fd)
            ready.record(ready.path / name, _identity(os.fstat(fd)))
            if ready.owned[name][:-1] != expected[:-1]:  # Rename can change ctime.
                raise ValueError(_CHANGED)
            del self.owned[source.name]
        return {"name": name, "bytes": expected[2], "sha256": digest.hexdigest()}


class Downloader:
    def __init__(self, options: Options, cancel, emit):
        self.options = options.validate()
        self.cancel = cancel
        self.emit = emit

    def budget(self, path, bytes_used=0):
        self.cancel.check()
        if bytes_used > self.options.max_bytes:
            raise ValueError("Download exceeded the configured size budget.")
        if shutil.disk_usage(path).free < self.options.min_free_bytes:
            raise OSError("Free space reached the configured reserve. Free space or change the destination.")

    def download(self, job_id, candidate: Candidate, revision=0):
        if not re.fullmatch(r"[a-zA-Z0-9_-]{1,64}", job_id):
            raise ValueError("Invalid job identifier.")
        if type(revision) is not int or revision < 0:
            raise ValueError("Invalid job revision.")
        for tool in ("ffmpeg", "ffprobe"):
            if not shutil.which(tool):
                raise RuntimeError(f"{tool} is missing. Install FFmpeg and run Diagnostics.")
        root = Path(self.options.destination)
        root.mkdir(parents=True, exist_ok=True)
        suffix = job_id + (f"-r{revision}" if revision else "")
        final = root / (BUNDLE_PREFIX + suffix)
        # A previous process may have finalized before its queue commit. Recover only our exact,
        # verified bundle. Recovery cannot vouch for any remaining partial files.
        recovered = published_bundle(
            root, job_id, revision, self.cancel, candidate=candidate, options=self.options
        )
        if recovered:
            discard_staging(root, job_id)
            return str(recovered)
        if final.exists() or final.is_symlink():
            raise FileExistsError("Output folder already exists and was not verified. Existing files were preserved.")
        stage = job_staging(root, job_id)
        with ExitStack() as stack:
            destination = _Folder(stack, root)
            parent = _Folder(stack, stage.parent, destination)
            job = _Folder(stack, stage, parent)
            work = stage / (f"work-{revision}" if revision else "work")
            folder = _Folder(stack, work, job)
            if not folder.reusable(candidate.direct):
                previous = folder
                folder = _Folder(stack, stage / (work.name + "-" + uuid.uuid4().hex), job, fresh=True)
                if not candidate.direct:
                    folder.resume_fragments(previous, self.budget)
            return self._transfer(stack, destination, job, folder, candidate, job_id, revision, final)

    def _transfer(self, stack, destination, job, folder, candidate, job_id, revision, final):
        root, work = destination.path, folder.path
        self.budget(root)
        self.emit("phase", phase="downloading", job_id=job_id)
        folder.verify()
        info, sidecars = {}, []
        self._direct_source = candidate.direct
        if candidate.direct:
            media = self._direct(candidate, work, folder)
        else:
            media, info, sidecars = self._ytdlp(candidate, folder)
        self.cancel.check()
        self.emit("phase", phase="validating", job_id=job_id)
        folder.verify()
        probe = media_probe(media, self.cancel, audio_only=self.options.audio_only)
        # Direct inputs also obey hard ceilings; never silently exceed selected height.
        height = max((s.get("height", 0) for s in probe["streams"]), default=0)
        if not self.options.audio_only and self.options.quality.isdigit() and height > int(self.options.quality):
            raise ValueError(f"Video is {height}p, above the {self.options.quality}p ceiling. Choose another quality.")
        transformed = self._transform(media, folder)
        media_changed = transformed != media
        media = transformed
        if candidate.direct and self.options.embed_metadata and candidate.title:
            tagged = work / ("tagged" + media.suffix)
            cmd = [
                *ffmpeg_base(overwrite=False),
                "-i",
                media.name,
                "-map",
                "0",
                "-c",
                "copy",
                "-metadata",
                "title=" + candidate.title.replace("\x00", ""),
                tagged.name,
            ]
            self._convert(cmd, folder, tagged)
            media, media_changed = tagged, True
        if candidate.direct and (self.options.subtitles or self.options.thumbnail):
            self.emit(
                "log",
                level="warning",
                message="Direct media has no subtitle/thumbnail catalog; those sidecars are unavailable.",
            )
        folder.verify()
        if media_changed:
            probe = media_probe(media, self.cancel, audio_only=self.options.audio_only)
        self.budget(root, folder.transfer_bytes())
        ready = _Folder(stack, job.path / (".ready-" + uuid.uuid4().hex), job, fresh=True)
        title = info.get("title") or candidate.title or "media"
        safe_title = re.sub(r'[<>:"/\\|?*\x00-\x1f]', "_", title).strip(" .")[:100] or "media"
        if safe_title.split(".")[0].upper() in _RESERVED_NAMES:
            safe_title = "media-" + safe_title
        published_name = safe_title + media.suffix
        files = [folder.package(media, ready, published_name, self.cancel)]
        files.extend(folder.package(path, ready, path.name, self.cancel) for path in sidecars)
        source_url = redact_address(candidate.url)
        extractor = info.get("extractor_key") or candidate.extractor
        media_id = info.get("id") or candidate.media_id
        if str(extractor).lower() == "youtube" and re.fullmatch(r"[A-Za-z0-9_-]{11}", str(media_id)):
            source_url = "https://www.youtube.com/watch?v=" + str(media_id)
        manifest = {
            "schema": 2,
            "job_id": job_id,
            "revision": revision,
            "request_sha256": request_identity(job_id, revision, candidate, self.options),
            "title": info.get("title") or candidate.title,
            "creator": info.get("uploader") or candidate.creator,
            "source_url": source_url,
            "source_query_redacted": bool(urlsplit(candidate.url).query) and source_url != candidate.url,
            "extractor": info.get("extractor_key") or candidate.extractor,
            "media_id": info.get("id") or candidate.media_id,
            "retrieved_at": datetime.now(timezone.utc).isoformat(),
            "rights_notes": self.options.rights_notes,
            "options": self.options.public_dict(),
            "files": files,
            "duration": probe.get("format", {}).get("duration"),
            "chapters": info.get("chapters") or [],
        }
        with ready.create("manifest.json") as output:
            output.write((json.dumps(manifest, indent=2, ensure_ascii=False) + "\n").encode())
            output.flush()
            ready.record(ready.path / "manifest.json", _identity(os.fstat(output.fileno())))
        self.cancel.check()
        folder.verify()
        if not folder.owned:
            folder.retire()
        ready.verify()
        if set(os.listdir(ready.fd)) != set(ready.owned):
            raise ValueError(_CHANGED)
        # Moving the private directory is the commit point. Even an empty competing folder wins.
        publication._rename_new(ready.path.name, final.name, src_dir_fd=job.fd, dst_dir_fd=destination.fd)
        if not os.path.samestat(final.lstat(), os.fstat(ready.fd)):
            raise ValueError(_CHANGED)
        if folder.owned:
            folder.retire()
        job.retire()
        self.emit("progress", job_id=job_id, percent=100, phase="completed")
        return str(final)

    def _ytdlp(self, candidate, folder):
        # Supervise extraction, fragment downloads and FFmpeg postprocessing alike.
        work = folder.path
        if not folder.reusable(False):
            raise ValueError(_CHANGED)
        data = {
            "action": "download",
            "candidate": candidate.to_dict(),
            "options": asdict(self.options),
            "work": str(work),
        }
        if self.cancel.path:
            data["cancel_path"] = str(self.cancel.path)
        result, error, last_budget = None, None, 0.0
        sidecars = []

        def on_event(event):
            nonlocal result, error
            kind = event.pop("type", "log")
            if kind == "transfer_outputs":
                if folder.owned:
                    raise ValueError(_CHANGED)
                for output in event["files"]:
                    name = output["name"]
                    if not name.startswith("media.") or name in folder.owned:
                        raise ValueError(_CHANGED)
                    path = work / name
                    folder.record(path, tuple(output["identity"]))
                    if output["sidecar"]:
                        extension = path.suffix.lower()
                        if not (
                            (extension in _IMAGES and self.options.thumbnail)
                            or (extension in _SUBTITLES and (self.options.subtitles or self.options.automatic_subtitles))
                        ):
                            raise ValueError(_CHANGED)
                        sidecars.append(path)
            elif kind == "transfer_complete":
                result = event
            elif kind == "error":
                error = event.get("message", "Transfer failed")
            else:
                self.emit(kind, **event)
                folder.check()

        def on_tick(_proc, _cancel):
            nonlocal last_budget
            self.cancel.check()
            now = time.monotonic()
            if now - last_budget >= 0.5:
                folder.check()
                self.budget(work, dir_bytes(work))
                last_budget = now

        returncode = run_task_subprocess(
            data, on_event, on_tick=on_tick, prefix="videoshadows-transfer-", download_fd=folder.fd
        )
        if returncode or not result:
            raise RuntimeError(error or f"Transfer process exited without an output (status {returncode}).")
        media = Path(result["path"])
        folder.verify()
        if media.parent != work or set(folder.owned) - {p.name for p in sidecars} != {media.name}:
            raise ValueError("Transfer returned an invalid output path.")
        return media, result["info"], sidecars

    def _ytdlp_inline(self, candidate, work):
        paths = []
        original = work
        referrer = origin_referrer(candidate.referer, candidate.url)
        opts = common_options(self.options, self.emit, self.cancel)
        # Only a dedicated transfer child receives the open work folder. Relative paths stay there if it moves.
        inherited = os.environ.pop("STUDIO_DOWNLOAD_FD", None)
        if inherited is not None:
            fd = int(inherited)
            if not os.path.samestat(os.fstat(fd), work.lstat()):
                raise ValueError(_CHANGED)
            if "cookiefile" in opts:
                opts["cookiefile"] = os.path.abspath(opts["cookiefile"])
            os.fchdir(fd)
            os.close(fd)
            work = Path(".")
        for path in work.iterdir():
            if not _FRAGMENT.fullmatch(path.name):
                raise ValueError(_CHANGED)
            _identity(path.lstat())
        last = [0.0]

        def progress(data):
            self.cancel.check()
            now = time.monotonic()
            if now - last[0] < 0.15 and data.get("status") != "finished":
                return
            last[0] = now
            self.budget(work, dir_bytes(work))
            total = data.get("total_bytes") or data.get("total_bytes_estimate")
            done = data.get("downloaded_bytes", 0)
            self.emit(
                "progress",
                percent=min(99, round(done * 100 / total, 1)) if total else None,
                downloaded_bytes=done,
                total_bytes=total,
                speed=data.get("speed"),
                eta=data.get("eta"),
                phase="downloading",
            )

        opts.update(
            {
                "format": format_selector(self.options),
                "outtmpl": str(work / "media.%(ext)s"),
                "overwrites": False,
                "continuedl": True,
                "max_filesize": self.options.max_bytes,
                "progress_hooks": [progress],
                "post_hooks": [paths.append],
                "postprocessor_hooks": [lambda _: self.cancel.check()],
                "writethumbnail": self.options.thumbnail,
                "writesubtitles": bool(self.options.subtitles),
                "writeautomaticsub": self.options.automatic_subtitles,
                "subtitleslangs": [x.strip() for x in self.options.subtitles.split(",") if x.strip()],
                "postprocessors": [],
                "http_headers": {"Referer": referrer} if referrer else {},
            }
        )
        if self.options.container != "native":
            opts["merge_output_format"] = self.options.container
        if self.options.embed_metadata:
            opts["postprocessors"].append({"key": "FFmpegMetadata"})
        if self.options.audio_only and not (self.options.accurate_range and self.options.segment_start is not None):
            opts["postprocessors"].append(
                {
                    "key": "FFmpegExtractAudio",
                    "preferredcodec": self.options.audio_format,
                    "preferredquality": str(self.options.audio_bitrate),
                }
            )
        if self.options.segment_start is not None and not self.options.accurate_range:
            opts["download_ranges"] = download_range_func(
                None, [(self.options.segment_start, self.options.segment_end)]
            )
        ffmpeg_path = shutil.which("ffmpeg")
        if ffmpeg_path:
            opts["ffmpeg_location"] = str(Path(ffmpeg_path).parent)
        with yt_dlp.YoutubeDL(opts) as ydl:
            info = ydl.extract_info(candidate.url, download=True)
        self.cancel.check()
        if not info or info.get("_type") in ("playlist", "multi_video"):
            raise ValueError("This item is a collection. Inspect it and queue individual videos first.")
        # The worker reports the exact requested outputs, not every file with a familiar suffix.
        if len(paths) != 1:
            raise ValueError("Downloader did not report one verified output path.")
        outputs = {}

        def report(value, *, sidecar=False):
            path = Path(value)
            if path.absolute().parent != work.absolute():
                raise ValueError("Transfer returned an invalid output path.")
            outputs[path.name] = {"name": path.name, "identity": _identity(path.lstat()), "sidecar": sidecar}

        report(paths[0])
        for record in (info, *(info.get("requested_downloads") or [])):
            if self.options.subtitles or self.options.automatic_subtitles:
                for caption in (record.get("requested_subtitles") or {}).values():
                    path = caption.get("filepath")
                    if path and Path(path).suffix.lower() in _SUBTITLES:
                        report(path, sidecar=True)
            if self.options.thumbnail:
                for image in record.get("thumbnails") or []:
                    path = image.get("filepath")
                    if path and Path(path).suffix.lower() in _IMAGES:
                        report(path, sidecar=True)
        self.emit("transfer_outputs", files=list(outputs.values()))
        return original / Path(paths[0]).name, info

    def _direct(self, candidate, work, folder=None):
        if folder is None:
            with ExitStack() as stack:
                return self._direct(candidate, work, _Folder(stack, work))
        # Direct requests share only explicitly chosen credentials, scoped by the cookie jar.
        session = MediaSession()
        jar = load_cookie_jar(self.options)
        if jar is not None:
            session.cookies.update(jar)
        headers = {"User-Agent": "VideoShadows/2.0", "Accept-Encoding": "identity"}
        if candidate.referer:
            # Reopen the containing page in this job to obtain fresh scoped session cookies.
            from playwright.sync_api import sync_playwright

            with sync_playwright() as pw:
                browser = pw.chromium.launch(headless=True)
                try:
                    context = browser.new_context()
                    if session.cookies:
                        context.add_cookies(playwright_cookies(session.cookies))
                    page = context.new_page()
                    page.goto(candidate.referer, wait_until="domcontentloaded", timeout=15000)
                    self.cancel.check()
                    headers["User-Agent"] = page.evaluate("navigator.userAgent")
                    for c in context.cookies():
                        session.cookies.set(
                            c["name"],
                            c["value"],
                            domain=c["domain"],
                            path=c["path"],
                            secure=c["secure"],
                            rest={"HttpOnly": None} if c.get("httpOnly") else {},
                        )
                finally:
                    browser.close()
            # The page address can hold a private query. candidate.referer stays whole for the visit above only.
            if referrer := origin_referrer(candidate.referer, candidate.url):
                headers["Referer"] = referrer
        try:
            for attempt in range(self.options.retries + 1):
                self.cancel.check()
                try:
                    # Restart raw transfers: appending without a strong validator can corrupt a changed resource.
                    with session.get(candidate.url, headers=headers, stream=True, timeout=(10, 15)) as response:
                        if response.status_code in (429, 500, 502, 503, 504) and attempt < self.options.retries:
                            delay = response.headers.get("Retry-After", "")
                            seconds = min(30, 2**attempt)
                            if delay:
                                try:
                                    seconds = (
                                        max(1, float(delay))
                                        if delay.isdigit()
                                        else max(1, parsedate_to_datetime(delay).timestamp() - time.time())
                                    )
                                except (ValueError, TypeError):
                                    pass
                            if seconds > 60:
                                raise ValueError(f"Server requests a {seconds:.0f}s retry delay; retry this job later.")
                            self.cancel.wait(seconds)
                            continue
                        response.raise_for_status()
                        length = int(response.headers.get("Content-Length") or 0)
                        if response.status_code == 206 or "Content-Range" in response.headers:
                            # Direct requests ask for the whole file. A playable fragment is still incomplete.
                            extent = re.fullmatch(r"bytes 0-([0-9]+)/([0-9]+)", response.headers.get("Content-Range", ""))
                            if not extent or int(extent[1]) + 1 != int(extent[2]) or length not in (0, int(extent[2])):
                                raise requests.ConnectionError("The server sent only part of the file. Try again.")
                            length = int(extent[2])
                        if length > self.options.max_bytes:
                            raise ValueError("The source exceeds the configured size budget.")
                        received = 0
                        started = time.monotonic()
                        last = 0
                        # Retain the last interrupted response until a replacement is actually published.
                        folder.verify()
                        partial = work / ("direct-" + uuid.uuid4().hex + ".part" if folder.owned else "direct.part")
                        with folder.create(partial.name) as out:
                            try:
                                for block in response.iter_content(128 * 1024):
                                    self.budget(work, received + len(block))
                                    out.write(block)
                                    received += len(block)
                                    if self.options.rate_limit:
                                        pause = received / self.options.rate_limit - (time.monotonic() - started)
                                        if pause > 0:
                                            self.cancel.wait(pause)
                                    now = time.monotonic()
                                    if now - last > 0.15:
                                        speed = received / max(0.01, now - started)
                                        last = now
                                        self.emit(
                                            "progress",
                                            percent=min(99, received * 100 / length) if length else None,
                                            downloaded_bytes=received,
                                            total_bytes=length or None,
                                            speed=speed,
                                            eta=(length - received) / speed if length and speed else None,
                                            phase="downloading",
                                        )
                                        folder.check()
                                if length and received != length:
                                    raise requests.ConnectionError("Incomplete response body.")
                            finally:
                                out.flush()
                                folder.record(partial, _identity(os.fstat(out.fileno())))
                    folder.verify()
                    probe = media_probe(partial, self.cancel, audio_only=self.options.audio_only)
                    fmt = probe.get("format", {})
                    formats = fmt.get("format_name", "")
                    has_video = any(s.get("codec_type") == "video" for s in probe["streams"])
                    if fmt.get("tags", {}).get("major_brand", "").strip() == "qt":
                        ext = "mov"
                    elif "mp4" in formats:
                        ext = "mp4" if has_video else "m4a"
                    elif "webm" in formats and urlsplit(candidate.url).path.lower().endswith(".webm"):
                        ext = "webm"
                    elif "matroska" in formats:
                        ext = "mkv"
                    elif "mov" in formats:
                        ext = "mov"
                    else:
                        aliases = dict(
                            zip(
                                "wav mp3 flac ogg avi mpeg mpegts flv asf aac".split(),
                                "wav mp3 flac ogg avi mpeg ts flv wmv aac".split(),
                            )
                        )
                        ext = next((aliases[n] for n in formats.split(",") if n in aliases), "mkv")
                    final = work / ("media." + ext)
                    folder.verify()
                    publication._rename_new(partial.name, final.name, src_dir_fd=folder.fd, dst_dir_fd=folder.fd)
                    if folder.identity(final.name)[:-1] != folder.owned.pop(partial.name)[:-1]:
                        raise ValueError(_CHANGED)
                    folder.record(final)
                    return final
                except (requests.RequestException, OSError) as exc:
                    if attempt >= self.options.retries:
                        raise
                    self.emit("log", message=f"Retrying direct transfer: {redact(exc)}")
                    self.cancel.wait(min(30, 2**attempt))
            raise RuntimeError("Direct download exhausted its retry budget.")
        finally:
            session.close()
            for name, identity in folder.owned.items():
                if _DIRECT.fullmatch(name):
                    with suppress(OSError, ValueError):
                        folder.verify()
                        with folder.create(folder.receipt(identity)):
                            pass

    def _convert(self, command, folder, target, timeout=3600):
        def guard():
            self.budget(folder.path, folder.transfer_bytes())

        folder.verify()
        if os.path.lexists(target):
            raise FileExistsError("A transfer output already exists. It was preserved.")
        run_checked(command, self.cancel, timeout=timeout, guard=guard, cwd=folder.path)
        folder.verify()
        folder.record(target)

    def _transform(self, media, folder):
        work = folder.path
        # yt-dlp already applies ranges; direct transfers need the same contract.
        if (self._direct_source or self.options.accurate_range) and self.options.segment_start is not None:
            precise = self.options.accurate_range
            target = work / (
                "segment.wav"
                if precise and self.options.audio_only
                else "segment.mp4"
                if precise
                else "segment" + media.suffix
            )
            codec = ["-vn", "-c:a", "pcm_s16le"] if self.options.audio_only else H264_ARGS
            command = [
                *ffmpeg_base(overwrite=False),
                "-ss",
                str(self.options.segment_start),
                "-i",
                media.name,
                "-t",
                str(self.options.segment_end - self.options.segment_start),
                *(codec if precise else ["-map", "0", "-c", "copy"]),
                target.name,
            ]
            self._convert(command, folder, target, timeout=7200)
            media = target
        if self.options.audio_only and (media.suffix != "." + self.options.audio_format or self._direct_source):
            target = work / ("audio." + self.options.audio_format)
            codecs = {"mp3": "libmp3lame", "m4a": "aac", "flac": "flac", "wav": "pcm_s16le", "opus": "libopus"}
            command = [*ffmpeg_base(overwrite=False), "-i", media.name, "-vn", "-c:a", codecs[self.options.audio_format]]
            if self.options.audio_format in ("mp3", "m4a", "opus"):
                command += ["-b:a", f"{self.options.audio_bitrate}k"]
            self._convert(command + [target.name], folder, target)
            return target
        if self.options.editing_compatible:
            target = work / "editing.mp4"
            command = [*ffmpeg_base(overwrite=False), "-i", media.name, *H264_ARGS, "-movflags", "+faststart", target.name]
            self.emit("phase", phase="transcoding")
            self._convert(command, folder, target, timeout=7200)
            return target
        if (
            self.options.container != "native"
            and not self.options.audio_only
            and media.suffix != "." + self.options.container
        ):
            target = work / ("output." + self.options.container)
            self._convert(
                [*ffmpeg_base(overwrite=False), "-i", media.name, "-map", "0", "-c", "copy", target.name],
                folder,
                target,
            )
            return target
        return media

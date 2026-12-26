"""Sign an app bundle, or check a finished one. Works for local (ad hoc) and release builds.

    python3 -B scripts/bundle.py sign APP [IDENTITY]
    python3 -B scripts/bundle.py check APP [--release]
    python3 -B scripts/bundle.py engine FOLDER

Without an identity the app is signed ad hoc for this Mac. The check changes nothing. It reads the
signature to tell which rules apply. Add --release to refuse anything but a Developer ID build.
The last command fails when a built Import engine does not match this repository's source.
"""
from fnmatch import fnmatch
import hashlib
import json
import os
from pathlib import Path
import plistlib
import pwd
import re
import subprocess
import sys
import zipfile
import zlib

ROOT = Path(__file__).resolve().parents[1]
PRODUCT = "studio.shadowfetch.shadowstudio"
TEST_KEYS = {"StudioSyntheticPreview", "StudioSyntheticVoice"}
# The default build system stamps the deployment target here, and macOS picks control sizes from it.
# This is a recorded choice. Raising it changes the interface and needs its own design review.
# Raise it only after ImportLayoutTests pass at the new design on macOS 27.0.1 (SS-114).
STAMP = {"minos": "15.0", "sdk": "15.0"}
# Only programs that generate code while running. Everything else in the engine gets no entitlements.
ENGINE = "Contents/Resources/engine"
JIT = {"videoshadows-engine", "node", "chrome-headless-shell"}
PROGRAMS = JIT
# GPL FFmpeg / x264 / x265 binaries and dylibs must never be bundled in Shadow Studio.app.
FORBIDDEN_GPL_PATTERNS = (
    "ffmpeg*", "ffprobe*", "libx264*", "libx265*",
    "libavcodec*", "libavdevice*", "libavfilter*", "libavformat*",
    "libavutil*", "libswresample*", "libswscale*",
)
# These would undo the hardened runtime or let another process attach.
FORBIDDEN = {"com.apple.security.cs.disable-library-validation", "com.apple.security.get-task-allow",
             "com.apple.security.cs.allow-dyld-environment-variables",
             "com.apple.security.cs.disable-executable-page-protection"}
REQUIRED = [
    "Shadowstudio.icns", "TitleBackground.mov", "LICENSE.txt", "PRIVACY.md", "SKILL.md", "twitter-text.js",
    "runtime/setup.sh", "Licenses/Native/index.json", "engine/videoshadows-engine", "engine/_internal/build-info.json",
    "engine/_internal/THIRD-PARTY-NOTICES/INDEX.json", "engine/_internal/faster_whisper/assets/silero_vad_v6.onnx",
]
MACH_O = {b"\xcf\xfa\xed\xfe", b"\xca\xfe\xba\xbe", b"\xce\xfa\xed\xfe", b"\xca\xfe\xba\xbf"}


def engine_source(root=ROOT):
    """A digest of what the Import engine is built from: its source, locks, packaging and notices."""
    digest = hashlib.sha256()
    files = [root / "scripts/build-engine.sh"]
    for folder in ("Engine", "Licenses"):
        files += [path for path in (root / folder).rglob("*") if path.is_file()]
    for path in sorted(files):
        name = path.relative_to(root)
        if name.parts[:2] in (("Engine", "tests"), ("Engine", "build")) or any(
                part.startswith(".") or part == "__pycache__" or part.endswith(".egg-info") for part in name.parts):
            continue
        content = path.read_bytes()
        digest.update(f"{name.as_posix()}\0{len(content)}\0".encode() + content)
    return digest.hexdigest()


def unique_object(pairs):
    fields = {}
    for key, value in pairs:
        if key in fields:
            raise ValueError("duplicate field")
        fields[key] = value
    return fields


def read_record(path, root):
    if path.is_symlink() or root.resolve() not in path.resolve().parents:
        raise ValueError("metadata outside the component")
    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_object)


def package_versions(packages):
    if not isinstance(packages, dict):
        raise ValueError("invalid package list")
    result = {}
    for name, version in packages.items():
        if (not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]*", name) or not isinstance(version, str)
                or not version.strip() or package_name(name) in result):
            raise ValueError("invalid or duplicate package")
        result[package_name(name)] = version
    return result


def engine_record(engine):
    data = read_record(engine / "_internal/build-info.json", engine)
    if not isinstance(data, dict):
        raise ValueError("invalid engine record")
    packages = package_versions(data.get("packages"))
    if "tools" in data and "included_packages" not in data:
        raise ValueError("missing analysis of the included packages")
    if "included_packages" in data:
        included = package_versions(data["included_packages"])
        if not included or any(packages.get(name) != version for name, version in included.items()):
            raise ValueError("included packages do not match the recorded environment")
    return {**data, "packages": packages}


def pinned_packages():
    lock = (ROOT / "Engine/requirements-lock.txt").read_text(encoding="utf-8")
    return {package_name(name): version
            for name, version in re.findall(r"^([A-Za-z0-9][\w.-]*)(?:\[[^]]*\])?==([^\s;\\]+)", lock, re.M)}


def cache_digest(engine, info):
    """Detect changed build outputs before re-signing. A cache receipt is not an origin signature."""
    root = engine.resolve(strict=True)
    record = {key: value for key, value in info.items() if key != "collected_cache_sha256"}
    digest = hashlib.sha256(json.dumps(record, sort_keys=True, separators=(",", ":")).encode() + b"\0")
    for path in sorted(engine.rglob("*")):
        name = path.relative_to(engine).as_posix()
        if name == "_internal/build-info.json":
            continue
        if path.is_symlink():
            target = os.readlink(path)
            if os.path.isabs(target) or root not in path.resolve(strict=True).parents:
                raise ValueError("outside or broken engine link")
            digest.update(b"link\0" + os.fsencode(name) + b"\0" + os.fsencode(target) + b"\0")
        elif path.is_file():
            details = path.stat()
            digest.update(f"file\0{name}\0{details.st_mode & 0o111}\0{details.st_size}\0".encode())
            with path.open("rb") as fp:
                for block in iter(lambda: fp.read(1024 * 1024), b""):
                    digest.update(block)
        elif not path.is_dir():
            raise ValueError("unsupported engine entry")
    return digest.hexdigest()


def record_cache(engine):
    """Called once by build-engine.sh after collecting the complete cache."""
    path = engine / "_internal/build-info.json"
    info = engine_record(engine)
    info["collected_cache_sha256"] = cache_digest(engine, info)
    path.write_text(json.dumps(info, indent=2) + "\n", encoding="utf-8")


def engine_issues(engine, *, collected=True):
    """Validate cached inputs before copying, signing or launching the helper."""
    program = engine / "videoshadows-engine"
    try:
        info = engine_record(engine)
        if not info["packages"]:
            return ["the engine does not record the packages it was built from"]
        locked = pinned_packages()
        found = [f"engine package {name} is {version}, but the lock has {locked.get(name)}"
                 for name, version in sorted(info["packages"].items()) if locked.get(name) != version]
        if collected and info.get("collected_cache_sha256") != cache_digest(engine, info):
            found.append("the Import engine contents have changed since collection. Rebuild the engine.")
        if info.get("source") != engine_source():
            found.append("the Import engine was built from different source, locks or notices")
        if program.is_symlink() or not program.is_file() or not os.access(program, os.X_OK):
            found.append("missing or non-executable Import helper videoshadows-engine")
        else:
            code, header, _ = output("otool", "-arch", "arm64", "-hv", program)
            if code or not re.search(rb"^MH_MAGIC_64\s+ARM64\s+\S+\s+\S+\s+EXECUTE\s", header, re.M):
                found.append("the Import helper videoshadows-engine is not a valid Apple silicon program")
        return found
    except (OSError, ValueError, RuntimeError):
        return ["the Import engine's build information is unreadable or has an invalid package list"]


def engine_is_current(engine):
    return not engine_issues(engine)


def output(*command):
    result = subprocess.run([str(part) for part in command], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return result.returncode, result.stdout, result.stderr.decode("utf-8", "replace")


def binaries(app):
    """Every compiled file in the app, deepest first. The app's own program comes last."""
    found = []
    for folder, _, names in os.walk(app):
        for name in names:
            path = Path(folder) / name
            if path.is_symlink():
                continue
            with path.open("rb") as handle:
                if handle.read(4) in MACH_O:
                    found.append(path)
    main = app / "Contents/MacOS"
    return sorted(found, key=lambda path: (main in path.parents, -len(path.parts), str(path)))


def rules(app, path):
    """The entitlements file a compiled file must carry, or None."""
    if path.parent == app / "Contents/MacOS":
        return ROOT / "Resources/Shadowstudio.entitlements"
    if app / ENGINE in path.parents and path.name in JIT:
        return ROOT / "Resources/Engine.entitlements"
    return None


def sign(app, identity="-"):
    """Sign inside out, so each signature covers finished contents."""
    options = ["--force", "--sign", identity]
    if identity != "-":
        if plistlib.loads((app / "Contents/Info.plist").read_bytes())["CFBundleIdentifier"] != PRODUCT:
            raise SystemExit("A test build must not carry a release identity.")
        # An ad hoc program with the hardened runtime cannot load its own libraries, so only a release has it.
        options += ["--options", "runtime", "--timestamp"]
    for path in binaries(app):
        if path.parent == app / "Contents/MacOS":
            continue
        granted = rules(app, path)
        extra = ["--entitlements", granted] if granted else []
        code, _, error = output("codesign", *options, *extra, path)
        if code:
            raise SystemExit(f"Could not sign {path.relative_to(app)}: {error.strip()}")
    code, _, error = output("codesign", *options, "--entitlements", ROOT / "Resources/Shadowstudio.entitlements", app)
    if code:
        raise SystemExit(f"Could not sign the app: {error.strip()}")


def signature(path):
    code, _, text = output("codesign", "-dvv", path)
    if code:
        return None
    flags = re.search(r"flags=0x[0-9a-f]+\(([^)]*)\)", text)
    team = re.search(r"^TeamIdentifier=(.+)$", text, re.M)
    return {
        "identifier": re.search(r"^Identifier=(.+)$", text, re.M).group(1),
        "flags": set(flags.group(1).split(",")) if flags else set(),
        "adhoc": "Signature=adhoc" in text,
        "developer": "Authority=Developer ID Application:" in text,
        "timestamp": bool(re.search(r"^Timestamp=", text, re.M)),
        "team": team.group(1) if team and team.group(1) != "not set" else None,
    }


def entitlements(path):
    code, data, _ = output("codesign", "-d", "--entitlements", "-", "--xml", path)
    return plistlib.loads(data.rstrip(b"\0")) if code == 0 and data.strip(b"\0 \n") else {}


def stamp(path):
    _, data, _ = output("vtool", "-show-build", path)
    return dict(re.findall(r"^\s+(minos|sdk) (\S+)$", data.decode("utf-8", "replace"), re.M))


def identity_problems(app):
    actual = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    expected = plistlib.loads((ROOT / "Info.plist").read_bytes())
    test = actual.get("CFBundleIdentifier") == PRODUCT + ".test"
    if test:
        expected.update({"CFBundleIdentifier": PRODUCT + ".test"}, **{key: True for key in TEST_KEYS})
        for kind in expected["CFBundleDocumentTypes"]:
            kind["LSHandlerRank"] = "None"  # A test copy never opens someone's project from Finder.
    return test, [f"Info.plist: {key} is {actual.get(key)!r}, but the source has {expected.get(key)!r}"
                  for key in sorted(actual.keys() | expected.keys()) if actual.get(key) != expected.get(key)]


def file_problems(app):
    resources = app / "Contents/Resources"
    guides = [path.name for kind in ("*.md", "*.py") for path in (ROOT / "Resources").glob(kind)]
    found = [f"missing file: {name}" for name in sorted({*REQUIRED, *guides}) if not (resources / name).is_file()]
    inside = app.resolve()
    for folder, folders, names in os.walk(app):
        for name in folders + names:
            path = Path(folder) / name
            if path.is_symlink() and (not path.exists() or inside not in path.resolve().parents):
                found.append(f"broken or outside link: {path.relative_to(app)}")
    found += [f"unused library: {path.name}"
              for path in (resources / "engine/_internal").glob("onnxruntime/capi/libonnxruntime.*")]
    return found


def package_name(name):
    return re.sub(r"[-_.]+", "-", name).lower()


def package_problems(app):
    """file_problems names missing files. Check the record independently of signing."""
    engine = app / ENGINE
    if not (engine / "_internal/build-info.json").exists():
        return []
    # Signing changes the collected bytes. The app signature covers the final inventory.
    return engine_issues(engine, collected=False)


def notice_entries(index, root, native, found):
    try:
        values = read_record(index, root)
        if native:
            values = values.get("libraries") if isinstance(values, dict) else None
        if not isinstance(values, list) or not values:
            raise ValueError("expected a nonempty list")
    except (OSError, ValueError, RuntimeError):
        found.append(f"invalid license notice index {index.name}")
        return []
    entries, seen = [], set()
    for number, entry in enumerate(values, 1):
        name = entry.get("name") if isinstance(entry, dict) else None
        fields = ["texts", "files"] if native else ["texts"]
        if (not isinstance(name, str) or not name.strip() or
                (not native and not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]*", name)) or
                any(not isinstance(entry.get(key), list) or
                    not all(isinstance(item, str) and item.strip() and "\0" not in item for item in entry[key])
                    for key in fields)):
            found.append(f"invalid license entry {number} in {index.name}")
            continue
        identity = name.casefold() if native else package_name(name)
        if identity in seen:
            found.append(f"duplicate license notice for {name} in {index.name}")
            continue
        seen.add(identity)
        entries.append(entry)
    return entries


def notice_problems(app):
    """Validate both indexes and require actual text from within each declared component."""
    resources = app / "Contents/Resources"
    index, notices = resources / "Licenses/Native/index.json", app / ENGINE / "_internal/THIRD-PARTY-NOTICES"
    found = []
    libraries = notice_entries(index, resources, True, found) if index.exists() else []
    packages = notice_entries(notices / "INDEX.json", resources, False, found) if (notices / "INDEX.json").exists() else []
    for path in binaries(app):
        if path.suffix == ".so" or path.parent == app / "Contents/MacOS":
            continue
        if not any(fnmatch(path.name, pattern) for entry in libraries for pattern in entry["files"]):
            found.append(f"no license notice for {path.relative_to(resources) if resources in path.parents else path.relative_to(app)}")

    def has_text(folder, item, *, patterns=False):
        relative = Path(item)
        if relative.is_absolute() or ".." in relative.parts or (not patterns and len(relative.parts) != 1):
            return False
        try:
            scope = folder.resolve()
            if folder.is_symlink() or resources.resolve() not in (scope, *scope.parents):
                return False
            candidates = folder.glob(item) if patterns else (folder / item,)
            for path in candidates:
                if (not path.is_symlink() and scope in path.resolve().parents and path.is_file()
                        and path.stat().st_size > 0):
                    with path.open("rb") as fp:
                        if any(chunk.strip() for chunk in iter(lambda: fp.read(65536), b"")):
                            return True
        except (OSError, RuntimeError, ValueError):
            return False
        return False

    for entry in libraries:
        if not entry["texts"]:
            found.append(f"no license text for {entry['name']}")
        found += [f"notice text for {entry['name']} is missing: {text}"
                  for text in entry["texts"] if not has_text(resources, text, patterns=True)]
    try:
        recorded = engine_record(app / ENGINE)["packages"]
    except (OSError, ValueError, RuntimeError):
        recorded = {}  # Still diagnose independent notice failures.
    for entry in packages:
        name = package_name(entry["name"])
        if name in recorded and entry.get("version") != recorded[name]:
            found.append(f"license notice version for {name} differs from engine version {recorded[name]}")
        if not entry["texts"]:
            found.append(f"no license text for {entry['name']}")
        found += [f"notice text for {entry['name']} is missing: {text}"
                  for text in entry["texts"] if not has_text(notices / name, text)]
    listed = {package_name(entry["name"]) for entry in packages}
    return found + [f"no license notice for {name}" for name in sorted(recorded) if name not in listed]


def builder_paths(app):
    """Folders that would name this Mac's user or build area, found now rather than written here."""
    folders = [ROOT]
    if os.environ.get("GITHUB_ACTIONS") != "true":
        # A hosted runner's home is a shared name that other projects' published libraries also hold.
        folders += [Path(pwd.getpwuid(os.getuid()).pw_dir), Path.home()]
    folders += [Path(os.environ[key]) for key in ("STUDIO_BUILD", "STUDIO_SWIFT_BUILD", "ENGINE_DIST") if os.environ.get(key)]
    if os.environ.get("STUDIO_PYTHON"):
        folders.append(Path(os.environ["STUDIO_PYTHON"]).parent.parent)
    if app.parent.name.startswith("Bundle."):
        folders.append(app.parent.parent)
    names = set()
    for folder in folders:
        for path in (Path(os.path.abspath(folder)), folder.resolve()):
            if len(path.parts) > 2:  # A single top folder names nobody.
                names.add(str(path))
                if path.parts[1] == "private":
                    names.add(str(Path("/", *path.parts[2:])))
    return sorted(name for name in names if name.count("/") > 1)


def contents(path):
    """The bytes of a file, then whatever is compressed inside it if it holds packed Python code."""
    data = path.read_bytes()
    yield data
    if path.suffix == ".zip":
        with zipfile.ZipFile(path) as archive:
            for name in archive.namelist():
                yield archive.read(name)
    elif path.name == "videoshadows-engine":
        # Each module is a separate zlib stream. Try every place where one could start.
        for match in re.finditer(rb"(?=x[\x01\x5e\x9c\xda])", data):
            try:
                yield zlib.decompressobj().decompress(memoryview(data)[match.start():])
            except zlib.error:
                pass


def path_problems(app, test):
    """Nothing shipped may hold the home folder or build folders of the Mac that built it."""
    names = b"|".join(re.escape(name.encode()) for name in builder_paths(app))
    pattern = re.compile(rb"(?:" + names + rb")(?![A-Za-z0-9._-])")
    found, notes = [], []
    if os.environ.get("GITHUB_ACTIONS") == "true":
        notes.append("the shared home folder of this hosted runner was not searched for")
    for folder, _, files in os.walk(app):
        for name in sorted(files):
            path = Path(folder) / name
            if path.is_symlink():
                text = os.readlink(path).encode()
                held = bool(pattern.search(text))
            else:
                held = any(pattern.search(data) for data in contents(path))
            if not held:
                continue
            if test and path == app / "Contents/MacOS/Shadowstudio":
                # A debug program names its source files. It cannot carry a release identity.
                notes.append("the test program holds paths from this Mac. Do not share it")
            else:
                found.append(f"holds a path from the Mac that built it: {path.relative_to(app)}")
    return found, notes


def signing_problems(app, test, release):
    found = []
    code, _, error = output("codesign", "--verify", "--strict", "--deep", app)
    if code:
        found.append(f"signature does not verify: {error.strip()}")
    whole = signature(app)
    if whole is None:
        return found, False
    hardened = not whole["adhoc"]
    if whole["identifier"] != plistlib.loads((app / "Contents/Info.plist").read_bytes()).get("CFBundleIdentifier"):
        found.append(f"the app is signed as {whole['identifier']}")
    if hardened and test:
        found.append("a test build carries a release identity")
    if release and not hardened:
        found.append("not signed with a Developer ID")
    names = set()
    for path in binaries(app):
        name = path.relative_to(app)
        details = signature(path)
        if details is None:
            found.append(f"not signed: {name}")
            continue
        program = path.suffix not in {".so", ".dylib"}
        if hardened:
            if not details["developer"] or details["team"] != whole["team"]:
                found.append(f"not signed by the app's team: {name}")
            if not details["timestamp"]:
                found.append(f"no secure timestamp: {name}")
            if program and "runtime" not in details["flags"]:
                found.append(f"no hardened runtime: {name}")
        elif not details["adhoc"]:
            found.append(f"signed separately from the app: {name}")
        elif program and "runtime" in details["flags"]:
            found.append(f"ad hoc with the hardened runtime, so it cannot load its libraries: {name}")
        granted, wanted = entitlements(path), rules(app, path)
        for key in sorted(FORBIDDEN & granted.keys()):
            found.append(f"{name} has a forbidden entitlement: {key}")
        if granted != (plistlib.loads(wanted.read_bytes()) if wanted else {}):
            found.append(f"{name} has the wrong entitlements: {', '.join(sorted(granted)) or 'none'}")
        if program and app / ENGINE in path.parents:
            names.add(path.name)
    found += [f"missing engine program: {name}" for name in sorted(PROGRAMS - names)]
    found += [f"unexpected engine program: {name}" for name in sorted(names - PROGRAMS)]
    return found, hardened


def gpl_problems(app):
    """Refuse any bundled FFmpeg, ffprobe, x264, or x265 binary/dylib inside the app bundle."""
    found = []
    for path in binaries(app):
        lower = path.name.lower()
        if any(fnmatch(lower, pattern) for pattern in FORBIDDEN_GPL_PATTERNS):
            found.append(f"forbidden bundled GPL media binary: {path.relative_to(app)}")
    return found


def check(app, release=False):
    test, found = identity_problems(app)
    main = app / "Contents/MacOS/Shadowstudio"
    if not main.is_file():
        return found + ["missing file: Contents/MacOS/Shadowstudio"], False, []
    if stamp(main) != STAMP:
        found.append(f"the app is stamped {stamp(main)}, not {STAMP}")
    if __package__:
        from . import runtime_paths
    else:
        import runtime_paths
    try:
        runtime_paths.check(main)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        found.append(f"cannot verify executable search paths: {error}")
    signing, hardened = signing_problems(app, test, release)
    paths, notes = path_problems(app, test)
    found += file_problems(app) + gpl_problems(app) + package_problems(app) + notice_problems(app) + paths + signing
    return found, hardened, notes


def main():
    arguments = sys.argv[1:]
    release = "--release" in arguments
    arguments = [value for value in arguments if value != "--release"]
    if len(arguments) not in (2, 3) or arguments[0] not in ("sign", "check", "engine") or (
            arguments[0] != "sign" and len(arguments) == 3):
        raise SystemExit(__doc__)
    if arguments[0] == "engine":
        issues = engine_issues(Path(arguments[1]))
        if issues:
            raise SystemExit(f"Cannot reuse the Import engine in {arguments[1]}:\n  " + "\n  ".join(issues))
        return
    app = Path(arguments[1])
    if not (app / "Contents/Info.plist").is_file():
        raise SystemExit(f"Not an app bundle: {app}")
    app = app.resolve()
    if arguments[0] == "sign":
        return sign(app, *arguments[2:])
    found, hardened, notes = check(app, release)
    if found:
        raise SystemExit("The bundle check failed:\n  " + "\n  ".join(found))
    print(f"The bundle check passed for {'a release' if hardened else 'an ad hoc'} signature.")
    for note in notes:
        print(f"Note: {note}.")
    print("The filename scan found no bundled FFmpeg, ffprobe, x264 or x265 binaries. License review remains separate.")


if __name__ == "__main__":
    main()

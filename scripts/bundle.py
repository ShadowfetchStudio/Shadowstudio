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


def engine_is_current(engine):
    try:
        info = json.loads((engine / "_internal/build-info.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return False
    program = engine / "videoshadows-engine"
    try:
        return (isinstance(info, dict) and program.is_file() and not program.is_symlink()
                and program.stat().st_size > 0 and os.access(program, os.X_OK)
                and info.get("source") == engine_source())
    except OSError:
        return False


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
    """The engine records the source and packages it was built from. They must be this repository's."""
    info = app / ENGINE / "_internal/build-info.json"
    if not info.is_file():
        return []
    try:
        data = json.loads(info.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return ["the Import engine's build information could not be read"]
    recorded = data.get("packages", {}) if isinstance(data, dict) else None
    if not isinstance(recorded, dict) or not all(isinstance(v, str) and v for v in recorded.values()):
        return ["the Import engine's package list is invalid"]
    lock = (ROOT / "Engine/requirements-lock.txt").read_text(encoding="utf-8")
    locked = {package_name(name): version
              for name, version in re.findall(r"^([A-Za-z0-9][\w.-]*)(?:\[[^]]*\])?==([^\s;\\]+)", lock, re.M)}
    if not recorded:
        return ["the engine does not record the packages it was built from"]
    found = [] if engine_is_current(app / ENGINE) else ["the Import engine was built from different source, locks or notices"]
    return found + [f"engine package {name} is {version}, but the lock has {locked.get(name)}"
            for name, version in sorted(recorded.items()) if locked.get(name) != version]


def notice_problems(app):
    """Every shipped component needs a license text. A Python extension module is covered by its package."""
    resources = app / "Contents/Resources"
    index, notices = resources / "Licenses/Native/index.json", app / ENGINE / "_internal/THIRD-PARTY-NOTICES"
    if not index.is_file() or not (notices / "INDEX.json").is_file():
        return []  # Reported as missing files.
    libraries = json.loads(index.read_text(encoding="utf-8"))["libraries"]
    found = []
    for path in binaries(app):
        if path.suffix == ".so" or path.parent == app / "Contents/MacOS":
            continue
        if not any(fnmatch(path.name, pattern) for entry in libraries for pattern in entry["files"]):
            found.append(f"no license notice for {path.relative_to(resources)}")

    def has_text(path):
        return path.is_file() and path.stat().st_size > 0

    for entry in libraries:
        if not entry["texts"]:
            found.append(f"no license text for {entry['name']}")
        found += [f"notice text for {entry['name']} is missing: {text}"
                  for text in entry["texts"] if not any(has_text(path) for path in resources.glob(text))]
    packages = json.loads((notices / "INDEX.json").read_text(encoding="utf-8"))
    for entry in packages:
        name = package_name(entry["name"])
        if not entry["texts"]:
            found.append(f"no license text for {entry['name']}")
        found += [f"notice text for {entry['name']} is missing: {text}"
                  for text in entry["texts"] if not has_text(notices / name / text)]
    info = app / ENGINE / "_internal/build-info.json"
    try:
        data = json.loads(info.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return ["the Import engine's build information could not be read"]
    recorded = data.get("packages", {}) if isinstance(data, dict) else None
    if not isinstance(recorded, dict) or not all(isinstance(v, str) and v for v in recorded.values()):
        return ["the Import engine's package list is invalid"] if info.is_file() else {}
    listed = {package_name(entry["name"]) for entry in packages}
    return found + [f"no license notice for {name}" for name in sorted(recorded) if package_name(name) not in listed]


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
        if not engine_is_current(Path(arguments[1])):
            raise SystemExit(f"The Import engine in {arguments[1]} was built from different source, locks or notices.")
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
    print("GPL-free bundle check passed: no bundled FFmpeg, ffprobe, x264, or x265 binaries found.")


if __name__ == "__main__":
    main()

"""Check the Python environment that builds the engine against this repository's locks.

The engine ships whatever is installed, so a changed version must stop the build
instead of reaching the app unnoticed. This reads installed metadata only. It
installs nothing and uses no network.
"""
import importlib.metadata as metadata
import importlib.util
from pathlib import Path
import platform
import re
import sys
import sysconfig

from packaging.requirements import Requirement
from packaging.utils import canonicalize_name

HERE = Path(__file__).resolve().parent
PYTHON = "3.12"
RUNTIME = HERE / "requirements-lock.txt"
TOOLS = HERE / "build-tools-lock.txt"


def locked(path):
    """Exact versions a lock asks for on this Mac."""
    result = {}
    for line in Path(path).read_text(encoding="utf-8").splitlines():
        if not re.match(r"[A-Za-z0-9]", line):
            continue
        requirement = Requirement(line.rstrip("\\").strip())
        pins = list(requirement.specifier)
        if len(pins) != 1 or pins[0].operator != "==":
            raise ValueError(f"{Path(path).name} has an entry without an exact version: {line}")
        if requirement.marker is None or requirement.marker.evaluate():
            result[canonicalize_name(requirement.name)] = pins[0].version
    return result


def installed(name):
    try:
        return metadata.version(name)
    except metadata.PackageNotFoundError:
        return None


def problems(find=installed):
    found = []
    if platform.python_version_tuple()[:2] != tuple(PYTHON.split(".")):
        found.append(f"Python {PYTHON} is required, but this is {platform.python_version()}")
    if platform.machine() != "arm64":
        found.append(f"An Apple silicon Python is required, but this one is {platform.machine()}")
    for lock in (RUNTIME, TOOLS):
        for name, version in sorted(locked(lock).items()):
            actual = find(name)
            if actual != version:
                found.append(f"{name}: {lock.name} has {version}, "
                             + (f"this environment has {actual}" if actual else "this environment does not have it"))
    return found


def unlocked_modules():
    """Modules to leave out: optional imports would otherwise pull in whatever else is installed."""
    allowed = locked(RUNTIME)
    return sorted(module for module, names in metadata.packages_distributions().items()
                  if module.isidentifier() and module != "videoshadows"
                  and not any(canonicalize_name(name) in allowed for name in names))


def shipped(paths):
    """The locked packages that own these files. Refuse a file from any other package."""
    packages = Path(sysconfig.get_path("purelib")).resolve(), Path(sysconfig.get_path("platlib")).resolve()
    owners = {}
    for dist in metadata.distributions():
        for item in dist.files or []:
            owners[Path(dist.locate_file(item)).resolve()] = dist
    allowed, used, strangers = locked(RUNTIME), {}, set()
    for path in {Path(p).resolve() for p in paths}:
        if not any(folder in path.parents for folder in packages):
            continue
        dist = owners.get(path)
        name = canonicalize_name(dist.metadata["Name"]) if dist else None
        if name in allowed:
            used[name] = dist.version
        elif name and name.startswith("pyinstaller"):
            continue  # Its start-up scripts and loader.
        elif not dist and any(part == ".local-browsers" for part in path.parts):
            continue  # Fetched by the pinned Playwright, which chooses the exact revision.
        else:
            strangers.add(f"{name or 'no package'}: {path.name}")
    if strangers:
        raise SystemExit("These files are not from a locked package and must not ship:\n  "
                         + "\n  ".join(sorted(strangers)[:40]))
    return dict(sorted(used.items()))


def neutral_sysconfig(folder):
    """Python's build settings name the folder this Mac installed it in. Write a copy without that, to ship instead."""
    name = sysconfig._get_sysconfigdata_name()
    text = Path(importlib.util.find_spec(name).origin).read_text(encoding="utf-8")
    for prefix in {sys.base_prefix, str(Path(sys.base_prefix).resolve())}:
        text = text.replace(prefix, "/install")
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{name}.py").write_text(text, encoding="utf-8")
    return folder


def record():
    """What the build used, for build-info.json in the app."""
    return dict(packages=locked(RUNTIME), tools=locked(TOOLS))


if __name__ == "__main__":
    try:
        wrong = problems()
    except ValueError as error:
        wrong = [str(error)]
    if wrong:
        print("The engine environment does not match this repository:\n  " + "\n  ".join(wrong), file=sys.stderr)
        print("Make a clean one with the steps under Build and verify in README.md.", file=sys.stderr)
        raise SystemExit(1)
    print("The engine environment matches the locks.")

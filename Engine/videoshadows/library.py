"""Read-only library integrity/export helpers. Never infer a user file is disposable."""

import csv
import json
import re
import stat
from pathlib import Path

from .models import Options, output_policy, request_identity
from .runtime import BUNDLE_PREFIX, LEGACY_BUNDLE_PREFIXES, public_data, read_safe_json, sha256_file

MEDIA = set(".mp4 .mov .mkv .webm .avi .wmv .flv .ts .mpeg .mp3 .m4a .flac .wav .opus .ogg .aac .aiff .aif".split())


def bundle_files(job):
    root = Path(job["output"])
    manifest = read_safe_json(root / "manifest.json", 10 * 1024**2, "Unsafe or oversized manifest.")
    if manifest.get("job_id") != job["id"]:
        raise ValueError("Manifest does not belong to this job.")
    files = manifest.get("files", [])
    if not files:
        raise ValueError("Manifest has no files.")
    for item in files:
        name = item["name"]
        if Path(name).name != name or not name or (root / name).is_symlink():
            raise ValueError("Unsafe manifest file path.")
    return root, manifest


def playable(job):
    root, manifest = bundle_files(job)
    return next(
        (
            root / f["name"]
            for f in manifest["files"]
            if Path(f["name"]).suffix.lower() in MEDIA and (root / f["name"]).is_file()
        ),
        None,
    )


def verify(job, cancel):
    return _verify_files(job["id"], *bundle_files(job), cancel)


def _version(path, *, directory=False):
    info = path.lstat()
    if not (stat.S_ISDIR if directory else stat.S_ISREG)(info.st_mode):
        raise OSError("The bundle item changed type.")
    return info.st_dev, info.st_ino, info.st_size, info.st_mtime_ns, info.st_ctime_ns


def _verify_files(job_id, root, manifest, cancel, *, versions=None):
    errors = []
    verified = {}
    for item in manifest["files"]:
        path = root / item["name"]
        try:
            version = _version(path)
            if sha256_file(path, cancel) != item["sha256"] or version[2] != item["bytes"]:
                errors.append(item["name"] + ": changed")
            else:
                verified[path] = version
        except OSError:
            errors.append(item["name"] + ": missing or unreadable")
    # A later file can take minutes to hash. Recheck earlier entries too.
    for path, version in verified.items():
        try:
            if _version(path) != version:
                errors.append(path.name + ": changed")
        except OSError:
            errors.append(path.name + ": missing or unreadable")
    if not errors and versions is not None:
        versions.update(verified)
    return {"job_id": job_id, "ok": not errors, "errors": errors}


def bundle_folders(destination, job_id, revision=0):
    """Folders that may hold this job revision's published bundle. Cheap: nothing is read or hashed."""
    if not re.fullmatch(r"[a-zA-Z0-9_-]{1,64}", job_id):
        return []
    suffix = job_id + (f"-r{revision}" if revision else "")
    # Earlier versions published under the old prefixes.
    folders = (Path(destination) / (prefix + suffix) for prefix in (BUNDLE_PREFIX, *LEGACY_BUNDLE_PREFIXES))
    return [folder for folder in folders if not folder.is_symlink() and folder.is_dir()]


def _matches_request(manifest, job_id, revision, candidate, options):
    # Early versions had no receipt. Only an unedited job has a unique revision
    # across restores. Reject incomplete modern receipts rather than downgrading.
    if "schema" not in manifest and "options" not in manifest:
        return revision == 0 and "revision" not in manifest and "request_sha256" not in manifest
    if output_policy(Options(**manifest["options"])) != output_policy(options):
        return False
    schema = manifest.get("schema")
    if type(schema) is not int:
        return False
    if schema == 1:
        return revision == 0 and "revision" not in manifest and "request_sha256" not in manifest
    return (
        schema == 2
        and type(manifest.get("revision")) is int
        and manifest["revision"] == revision
        and manifest.get("request_sha256") == request_identity(job_id, revision, candidate, options)
    )


def bundle_unchanged(folder, versions):
    """Recheck the same files after a database writer wait, without hashing under the lock."""
    try:
        return folder in versions and all(
            _version(path, directory=path == folder) == expected for path, expected in versions.items()
        )
    except OSError:
        return False


def published_bundle(destination, job_id, revision=0, cancel=None, *, candidate, options, versions=None):
    """The folder a runner already published for this job revision, if every file still verifies.

    Publication renames the bundle before the queue records completion, so a process can die in
    between. Recover only this job's exact, fully verified bundle; anything else stays untouched.
    """
    for folder in bundle_folders(destination, job_id, revision):
        try:
            directory = _version(folder, directory=True)
            receipt = folder / "manifest.json"
            original = _version(receipt)
            root, manifest = bundle_files({"id": job_id, "output": str(folder)})
            if _matches_request(manifest, job_id, revision, candidate, options):
                snapshot = {}
                if (
                    _verify_files(job_id, root, manifest, cancel, versions=snapshot)["ok"]
                    and _version(receipt) == original
                    and _version(folder, directory=True) == directory
                ):
                    if versions is not None:
                        versions.update(snapshot)
                        versions[receipt] = original
                        versions[folder] = directory
                    return folder
        except (OSError, ValueError, KeyError, TypeError, AttributeError, RecursionError):
            continue
    return None


def export_library(rows, path):
    entries = []
    for job in rows:
        if job["status"] == "completed" and job["output"]:
            try:
                _, manifest = bundle_files(job)
                entries.append(public_data(manifest))
            except (OSError, ValueError, KeyError):
                entries.append(
                    {"job_id": job["id"], "title": job["candidate"]["title"], "error": "Manifest missing or invalid"}
                )
    path = Path(path)
    if path.suffix.lower() == ".csv":
        keys = ["job_id", "title", "creator", "source_url", "retrieved_at", "rights_notes", "duration", "error"]

        # Spreadsheet programs interpret leading operators as formulas, even quoted CSV.
        def cell(value):
            text = str(value or "")
            return (
                "'" + text if text.lstrip().startswith(("=", "+", "-", "@")) or text.startswith(("\t", "\r")) else text
            )

        with path.open("w", encoding="utf-8-sig", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=keys)
            writer.writeheader()
            writer.writerows({k: cell(row.get(k)) for k in keys} for row in entries)
    else:
        path.write_text(
            json.dumps({"schema": 1, "items": entries}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )
    return len(entries)

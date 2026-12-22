"""Collect installed production-dependency notices for distributable bundles."""

import importlib.metadata as metadata
import json
from pathlib import Path
import shutil
import sysconfig

from packaging.requirements import Requirement


NATIVE = Path(__file__).resolve().parents[1] / "Licenses/Native"


def collect(output):
    output = Path(output)
    output.mkdir(parents=True, exist_ok=True)
    pending = [("videoshadows", set())]
    seen = set()
    entries = []
    fallback = json.loads((NATIVE / "index.json").read_text(encoding="utf-8"))["packages"]
    while pending:
        name, extras = pending.pop()
        dist = metadata.distribution(name)
        canonical = dist.metadata["Name"].lower().replace("_", "-")
        if canonical in seen:
            continue
        seen.add(canonical)
        target = output / canonical
        target.mkdir(exist_ok=True)
        texts = []
        for item in dist.files or []:
            if any(word in item.name.lower() for word in ("license", "licence", "copying", "notice")):
                source = Path(dist.locate_file(item))
                if source.is_file() and source.stat().st_size < 10 * 1024 * 1024:
                    safe = str(item).replace("/", "_").replace("\\", "_")
                    shutil.copyfile(source, target / safe)
                    texts.append(safe)
        known = fallback.get(canonical)
        if not texts:
            if known is None:
                raise SystemExit(f"{canonical} ships no license text. Review it and add it to Licenses/Native/index.json.")
            if not known["texts"]:
                raise SystemExit(f"{canonical} has no license text in Licenses/Native/index.json.")
            for text in known["texts"]:
                shutil.copyfile(NATIVE.parents[1] / text, target / Path(text).name)
                texts.append(Path(text).name)
        entries.append(
            {
                "name": dist.metadata["Name"],
                "version": dist.version,
                "license": dist.metadata.get("License-Expression") or dist.metadata.get("License")
                or (known or {}).get("license"),
                "texts": sorted(texts),
                "project_urls": dist.metadata.get_all("Project-URL", []),
            }
        )
        for text in dist.requires or []:
            requirement = Requirement(text)
            if requirement.marker and not any(requirement.marker.evaluate({"extra": extra}) for extra in {""} | extras):
                continue
            pending.append((requirement.name, requirement.extras))
    python = output / "python"
    python.mkdir(exist_ok=True)
    shutil.copyfile(Path(sysconfig.get_path("stdlib")) / "LICENSE.txt", python / "LICENSE.txt")
    (output / "INDEX.json").write_text(json.dumps(entries, indent=2) + "\n", encoding="utf-8")
    return entries


if __name__ == "__main__":
    import sys

    collect(sys.argv[1])

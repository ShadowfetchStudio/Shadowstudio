"""Entry point of the engine executable embedded in the native VideoShadows.app.

videoshadows-engine --bridge [--db PATH]      JSON-lines bridge for the SwiftUI app
videoshadows-engine --worker-task REQUEST     supervised worker (spawned by the bridge itself)
videoshadows-engine --background-queue DB     LaunchAgent entry point
videoshadows-engine --wire-recovery ARGS      Wire's backup and import helper, migrate.py
videoshadows-engine <cli arguments>           the regular ``videoshadows`` CLI
"""

import sys


def wire_recovery(argv):
    """Run the app's migrate.py in this interpreter, so Wire needs no separate Python.

    Only the copy shipped beside the engine can run. The imports below are the standard
    modules those files use: naming them here makes the packager include them.
    """
    import argparse, contextlib, datetime, hashlib, itertools, json, os, pathlib, plistlib  # noqa: E401, F401
    import re, runpy, shutil, sqlite3, stat, time  # noqa: E401, F401

    if getattr(sys, "frozen", False):
        folder = pathlib.Path(sys.executable).resolve().parent.parent
    else:
        folder = pathlib.Path(__file__).resolve().parents[2] / "Resources"
    script = folder / "migrate.py"
    # A cache file inside the app would break its signature.
    sys.dont_write_bytecode = True
    sys.argv = [str(script), *argv]
    runpy.run_path(str(script), run_name="__main__")
    return 0


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    if argv[:1] == ["--bridge"]:
        from .bridge import main as bridge_main

        return bridge_main(argv[1:])
    if argv[:1] == ["--worker-task"] and len(argv) == 2:
        from .cli import main as cli_main
        from .runtime import configure_tool_path

        configure_tool_path()

        return cli_main(["_task", argv[1]])
    if argv[:1] == ["--wire-recovery"]:
        return wire_recovery(argv[1:])
    if argv[:1] == ["--background-queue"] and len(argv) == 2:
        from .background import run
        from .runtime import configure_tool_path

        configure_tool_path()
        run(argv[1])
        return 0
    from .cli import main as cli_main

    return cli_main(argv)


if __name__ == "__main__":
    sys.exit(main())

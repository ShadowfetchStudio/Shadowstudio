"""Import engine tests. Run from the Engine folder:

    python -B -m unittest discover -s tests -t .

Every run gets a throwaway home, loopback servers and generated media. Tests that need FFmpeg or the
Playwright browser are skipped when it is missing.
"""

import atexit
import os
import shutil
import tempfile
from pathlib import Path

_browsers = Path.home() / "Library/Caches/ms-playwright"
if "PLAYWRIGHT_BROWSERS_PATH" not in os.environ:
    import playwright

    if (Path(playwright.__file__).parent / "driver/package/.local-browsers").is_dir():
        os.environ["PLAYWRIGHT_BROWSERS_PATH"] = "0"
    elif _browsers.is_dir():
        os.environ["PLAYWRIGHT_BROWSERS_PATH"] = str(_browsers)

HOME = tempfile.mkdtemp(prefix="import-engine-tests-")
atexit.register(shutil.rmtree, HOME, ignore_errors=True)
os.environ["HOME"] = HOME
for _key in ("VIDEOSHADOWS_HOME", "VIDEOBOT_HOME", "VIDEOSHADOWS_SKIP_MIGRATION"):
    os.environ.pop(_key, None)
# defaults(1) ignores HOME, so no test or child process may reach the real preferences.
os.environ["VIDEOSHADOWS_SKIP_PREFERENCES_MIGRATION"] = "1"
for _key in ("NO_PROXY", "no_proxy"):
    os.environ[_key] = "127.0.0.1,localhost"

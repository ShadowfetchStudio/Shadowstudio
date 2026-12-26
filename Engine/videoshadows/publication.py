"""Build a database privately and publish it once at an unused name."""

from contextlib import contextmanager
import errno
import os
from pathlib import Path
import sys
import tempfile


def _rename_new(source, target):
    """A disk without hard links still needs an atomic, no-replacement operation."""
    if os.name == "nt":  # os.rename on Windows already fails if target exists.
        return os.rename(source, target)

    import ctypes

    libc = ctypes.CDLL(None, use_errno=True)
    if sys.platform == "darwin" and hasattr(libc, "renamex_np"):
        result = libc.renamex_np(os.fsencode(source), os.fsencode(target), 4)  # RENAME_EXCL
    elif sys.platform.startswith("linux") and hasattr(libc, "renameat2"):
        result = libc.renameat2(-100, os.fsencode(source), -100, os.fsencode(target), 1)  # AT_FDCWD, RENAME_NOREPLACE
    else:
        raise OSError(errno.ENOTSUP, "This disk does not support exclusive publication.")
    if result != 0:
        code = ctypes.get_errno()
        raise OSError(code, os.strerror(code))


def _require_free(target):
    # A missing main file does not make an existing journal disposable.
    if any(os.path.lexists(str(target) + suffix) for suffix in ("", "-wal", "-shm", "-journal")):
        raise FileExistsError(target)


@contextmanager
def new_database(target):
    """Keep SQLite's partial database and sidecars in a fresh sibling directory."""
    target = Path(target)
    _require_free(target)
    with tempfile.TemporaryDirectory(prefix=".studio-", suffix=".partial", dir=target.parent) as folder:
        partial = Path(folder) / "library.sqlite3"
        os.close(os.open(partial, os.O_CREAT | os.O_EXCL | os.O_RDWR, 0o600))
        yield partial
        _require_free(target)
        try:
            os.link(partial, target)
        except FileExistsError:
            raise
        except OSError as exc:
            if exc.errno not in (errno.EOPNOTSUPP, errno.ENOTSUP, errno.EPERM, errno.ENOSYS, errno.EXDEV):
                raise
            _rename_new(partial, target)

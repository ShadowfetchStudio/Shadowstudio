"""Build a database privately and publish it once at an unused name."""

from contextlib import contextmanager
import errno
import os
from pathlib import Path
import sys
import tempfile


def _rename_new(source, target, *, src_dir_fd=None, dst_dir_fd=None):
    """A disk without hard links still needs an atomic, no-replacement operation."""
    relative = src_dir_fd is not None or dst_dir_fd is not None
    if relative and (
        src_dir_fd is None or dst_dir_fd is None
        or any(Path(p).name != str(p) or str(p) in ("", ".", "..") for p in (source, target))
    ):
        raise ValueError("Expected two file names and their open folders.")
    if os.name == "nt":  # os.rename on Windows already fails if target exists.
        return os.rename(source, target, src_dir_fd=src_dir_fd, dst_dir_fd=dst_dir_fd)

    import ctypes

    libc = ctypes.CDLL(None, use_errno=True)
    if relative and sys.platform == "darwin" and hasattr(libc, "renameatx_np"):
        result = libc.renameatx_np(src_dir_fd, os.fsencode(source), dst_dir_fd, os.fsencode(target), 4)  # RENAME_EXCL
    elif not relative and sys.platform == "darwin" and hasattr(libc, "renamex_np"):
        result = libc.renamex_np(os.fsencode(source), os.fsencode(target), 4)  # RENAME_EXCL
    elif sys.platform.startswith("linux") and hasattr(libc, "renameat2"):
        if not relative:
            src_dir_fd = dst_dir_fd = -100  # AT_FDCWD
        result = libc.renameat2(src_dir_fd, os.fsencode(source), dst_dir_fd, os.fsencode(target), 1)  # RENAME_NOREPLACE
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

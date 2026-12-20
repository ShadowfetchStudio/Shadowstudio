"""Minimal stand-in for the engine bridge, used by the Swift client tests.

Methods: hello, ping, echo, slow (never answers), crash (exits 3), garbage (writes junk then answers),
spawn_child (starts a sleeping child that watches stdin of nothing; reports its pid), error.
"""

import json
import os
import subprocess
import sys

out = sys.stdout


def send(obj):
    out.write(json.dumps({"v": 1, **obj}) + "\n")
    out.flush()


if os.environ.get("FAKE_SLOW_STARTUP"):
    import time
    time.sleep(10)

send({"event": "engine.started", "data": {"version": "test", "protocol": 1}})
for line in sys.stdin:
    req = json.loads(line)
    rid, method, params = req["id"], req["method"], req.get("params", {})
    if method == "burst":
        detail = "x" * params["size"]
        for number in range(params["count"]):
            send({"event": "task.finished", "task": str(number), "data": {"status": "done", "detail": detail}})
        send({"id": rid, "ok": True, "result": params["count"]})
        continue
    if method in ("pause_input", "brief_pause"):
        import time
        send({"id": rid, "ok": True, "result": True})
        time.sleep(0.8 if method == "brief_pause" else 6)  # bounds this test even if a pipe write blocks the caller
        continue
    if method == "close_input":
        import time
        os.close(0)
        send({"id": rid, "ok": True, "result": True})
        time.sleep(7)
        os._exit(0)
    if method == "close_output":
        import time
        send({"id": rid, "ok": True, "result": True})
        os.close(1)
        time.sleep(7)  # bounded even if the app loses track of this helper
        os._exit(0)
    if method == "hello":
        if os.environ.get("FAKE_SKIP_HELLO"):
            continue
        send({"id": rid, "ok": True, "result": {"protocol": int(os.environ.get("FAKE_PROTOCOL", "1")), "engine_version": "test",
                                                 "data_dir": "/tmp/x", "database": "/tmp/x/q", "ready": True, "pid": os.getpid()}})
    elif method == "jobs.list":
        if "cursor" not in params:
            page = {"jobs": [{"id": "a"}], "next": "first"}
        else:
            mode = os.environ.get("FAKE_QUEUE")
            page = {"jobs": [{"id": "a" if mode == "duplicate" else "b"}]}
            if mode == "loop":
                page["next"] = "first"
            elif mode == "error":
                send({"id": rid, "ok": False, "error": {"code": "invalid", "message": "Expired"}})
                continue
        send({"id": rid, "ok": True, "result": page})
    elif method == "ping":
        send({"id": rid, "ok": True, "result": {"pong": True}})
    elif method == "echo":
        send({"event": "task.event", "task": "t1", "data": {"type": "progress", "percent": 50}})
        send({"id": rid, "ok": True, "result": params})
    elif method == "garbage":
        out.write("this is not json\n{\"v\":9}\n")
        send({"id": rid, "ok": True, "result": "after garbage"})
    elif method == "error":
        send({"id": rid, "ok": False, "error": {"code": "invalid", "message": "Bad input"}})
    elif method == "slow":
        pass
    elif method == "crash":
        os._exit(3)
    elif method == "ignore_eof":
        import signal
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        send({"id": rid, "ok": True, "result": True})
        import time
        while True:
            time.sleep(1)
    else:
        send({"id": rid, "ok": False, "error": {"code": "unknown_method", "message": method}})

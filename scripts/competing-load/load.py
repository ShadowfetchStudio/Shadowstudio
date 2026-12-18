"""R16 competing-load harness for Shadow Studio. Synthetic media only, loopback only.

Mirrors scratch/crucible-r15-followup/tools/overlap9.py: two muted 720p30 fault-soak
publishers (each recording locally, one faulted and one clean loopback receiver),
11 late-join publisher tests, and a 215-second 4K60 hardware H.264 load. The R15
board writer source was retired, so the 4K60 load is an ffmpeg lavfi source encoded
by h264_videotoolbox in real time to the null muxer (no file, no display, no camera).

usage: R=<scratch dir> [LOAD=board|board2] [HOGS=n] [BOARD_BIN=...] python3 -B load.py TAG BUNDLE MODE [ENV=VALUE ...]
Build the writer with: swiftc -O -o "$R/tools/board" scripts/competing-load/board.swift
MODE: default (hardware recording) | cpu (x264 recording)
"""
from pathlib import Path
import os, sys, subprocess, time, re, signal

r = Path(os.environ['R']).resolve()
assert 'scratch' in r.parts, 'Use a disposable scratch folder'
tag, bundle, mode, *extra = sys.argv[1:]
assert re.fullmatch(r'[A-Za-z0-9-]+', tag) and mode in {'default', 'cpu'}
suite = Path(bundle).resolve(strict=True)
assert suite.is_relative_to(r)
runs = r / 'runs' / tag
runs.mkdir(parents=True, exist_ok=False)
fault = 'StreamShadowsTests.FaultSoakTests/testStreamSurvivesInjectedNetworkFaults'
join = 'StreamShadowsTests.PublisherIntegrationTests/testLateMultistreamReceiverJoinsRunningBroadcast'
cmd = ['nice', '-n', '10', 'xcrun', 'xctest', '-XCTest']
overrides = dict(x.split('=', 1) for x in extra)


def settings(path):
    home = path / 'home'; tmp = path / 'tmp'
    home.mkdir(parents=True); tmp.mkdir()
    env = dict(os.environ, HOME=str(home), CFFIXED_USER_HOME=str(home), TMPDIR=str(tmp) + '/', NSUnbufferedIO='YES',
               STREAMSHADOWS_TEST_DIRECTORY=str(tmp), CS_TEST_ROOT=str(tmp),
               STREAMSHADOWS_CPU_RECORDING=str(int(mode == 'cpu')), STREAMSHADOWS_FAULT_SOAK_SECONDS='285',
               STREAMSHADOWS_FAULT_SOAK_OUTPUTS='2', STREAMSHADOWS_FAULT_SOAK_ENCODER='vt')
    env.update(overrides)
    return env


def log(*a):
    line = ' '.join(str(x) for x in (time.strftime('%H:%M:%S'),) + a)
    print(line, flush=True)
    with (runs / 'harness.log').open('a') as fp: fp.write(line + '\n')


def runjoin(i):
    path = runs / f'join{i:02d}'
    env = settings(path)
    out = path / 'log'
    with out.open('w') as fp:
        code = subprocess.run(cmd + [join, str(suite)], env=env, stdout=fp, stderr=subprocess.STDOUT, timeout=90).returncode
    s = out.read_text(errors='ignore')
    ok = code == 0 and 'Executed 1 test, with 0 failures' in s and 'skipped' not in s
    log('late join', i, ok, ' '.join(x for x in s.splitlines() if x.startswith(('DROP SOURCES', 'error: '))))
    return ok


children = []


def wait_for(p, glob, token, limit=60):
    end = time.monotonic() + limit
    while time.monotonic() < end:
        if any(token in f.read_text(errors='ignore') for f in runs.glob(glob)): return
        if p.poll() is not None: break
        time.sleep(.2)
    raise RuntimeError('missing ' + glob)


def start(args, env, logfile):
    out = logfile.open('w')
    p = subprocess.Popen(args, env=env, stdout=out, stderr=subprocess.STDOUT)
    children.append(p)
    return p


log('tag', tag, 'mode', mode, 'overrides', overrides, 'bundle', suite)
passed = full = 0
codes = []
try:
    for label in 'AB':
        if label == 'B': time.sleep(8)
        folder = runs / ('pub' + label)
        p = start(cmd + [fault, str(suite)], settings(folder), runs / f'pub{label}.log')
        wait_for(p, f'pub{label}/tmp/ss-fault-soak-*/soak-events.log', 'cycle 1')
        log('publisher', label, 'started')
    for h in range(int(os.environ.get('HOGS', '0'))):
        # CPU contention only: a nice 10 busy loop for the load window, no I/O.
        start(['nice', '-n', '10', sys.executable, '-c', 'import time\ne=time.time()+215\nwhile time.time()<e: pass'], os.environ, runs / f'hog{h}.log')
    if os.environ.get('LOAD', '').startswith('board'):
        for n in range(2 if os.environ['LOAD'] == 'board2' else 1):
            load = start(['nice', '-n', '10', os.environ.get('BOARD_BIN', str(r / 'tools' / 'board')), str(runs / f'board{n}.mov'), '215'], os.environ, runs / f'load{n}.log')
    else:
      load = start(['nice', '-n', '10', 'ffmpeg', '-hide_banner', '-nostdin', '-nostats', '-loglevel', 'warning',
                  '-progress', str(runs / 'load-progress.txt'), '-re', '-f', 'lavfi',
                  '-i', 'testsrc2=size=960x540:rate=60,scale=3840:2160:flags=fast_bilinear,format=nv12',
                  '-an', '-c:v', 'h264_videotoolbox', '-b:v', '32M', '-realtime', 'true', '-bf', '0',
                  '-t', '215', '-f', 'null', '-'], os.environ, runs / 'load.log')
    log('4K60 load started', os.environ.get('LOAD', 'ffmpeg'), 'hogs', os.environ.get('HOGS', '0'))
    for i in range(1, 12):
        if i == 7: time.sleep(29)
        passed += int(runjoin(i))
        if all(p.poll() is None for p in children): full += 1
    log('late joins passed', passed, 'overlap through end', full)
finally:
    for p in children:
        try: codes.append(p.wait(timeout=600))
        except subprocess.TimeoutExpired:
            p.send_signal(signal.SIGINT); codes.append(p.wait())
    log('publisher A / publisher B / load exit', codes)
sys.exit(int(any(codes) or passed != 11))

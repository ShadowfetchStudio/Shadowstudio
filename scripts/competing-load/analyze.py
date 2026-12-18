"""Summarize an R16 load run: clean-receiver 10 s windows (threshold 28.5 fps), gaps, drops, CPU, load rate.
Window method copied from scratch/crucible-r15-followup/tools/profile-flv.py (>=285 frames per 10 s)."""
from pathlib import Path
import os, sys, re, csv, bisect, subprocess, json

r = Path(os.environ['R']).resolve()
out = []
for tag in sys.argv[1:]:
    run = r / 'runs' / tag
    summary = {'tag': tag}
    for label in 'AB':
        folder, = (run / f'pub{label}' / 'tmp').glob('ss-fault-soak-*')
        events = (folder / 'soak-events.log').read_text()
        done = events.rstrip().endswith('done')
        starts = list(map(float, re.findall(r'^ *([0-9.]+) state starting', events, re.M)))
        paths = sorted(p for p in (folder / 'clean').glob('*.flv') if p.stat().st_size > 1024)
        aligned = len(paths) == len(starts)
        if not aligned: starts = [0.0] * len(paths)
        windows, frames, gap, last = [], 0, 0.0, 0.0
        with (run / f'windows{label}.csv').open('w') as fp:
            wr = csv.writer(fp); wr.writerow(['segment', 'elapsed_s', 'frames', 'fps', 'longest_ms'])
            for p, offset in zip(paths, starts):
                lines = subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'packet=pts_time', '-of', 'csv=p=0',
                                                 '-select_streams', 'v:0', str(p)]).split()
                t = [float(x.split(b',')[0]) for x in lines if x]
                assert all(b > a for a, b in zip(t, t[1:]))
                frames += len(t); last = max(last, t[-1])
                gap = max([gap] + [b - a for a, b in zip(t, t[1:])])
                for i in range(0, int(t[-1]) - 9, 10):
                    a = bisect.bisect_left(t, i); b = bisect.bisect_left(t, i + 10)
                    g = max(y - x for x, y in zip(t[max(0, a - 1):b + 1], t[max(0, a - 1) + 1:b + 1]))
                    windows.append((round(offset + i, 2), b - a, round(g * 1000)))
                    wr.writerow([p.name, *windows[-1][:2], (b - a) / 10, windows[-1][2]])
        metrics = list(csv.DictReader((folder / 'soak-metrics.csv').open()))
        live0 = re.search(r'^ *([0-9.]+) state live', events, re.M); stop = re.search(r'^ *([0-9.]+) stopping', events, re.M)
        share = round(frames / (30 * (float(stop.group(1)) - float(live0.group(1)))), 3) if live0 and stop else None
        near = min(metrics, key=lambda m: abs(float(m['elapsed_s']) - 166))
        lastm = metrics[-1]
        extra = {k: lastm[k] for k in lastm if k in ('drop_mailbox', 'drop_capacity', 'drop_send', 'recording_dropped', 'encoder_drops', 'send_drops', 'live_encoder')}
        summary[label] = dict(done=done, frames=frames, received_share=share, segments=len(paths), starts_aligned=aligned, restarts=len(re.findall(r'state reconnecting', events)), windows_ok=sum(w[1] >= 285 for w in windows), windows=len(windows),
                              worst_fps=min([w[1] for w in windows] or [0]) / 10, gap_ms=round(gap * 1000), fps=round(frames / last, 2) if last else 0,
                              dropped=lastm['dropped'], enc_cpu_166=near['encoder_cpu_s'], xctest_cpu_166=near['xctest_cpu_s'],
                              decode='recording decode exit=0 errors=0' in events, **extra)
    prog = (run / 'load-progress.txt').read_text() if (run / 'load-progress.txt').exists() else ''
    fr = re.findall(r'^frame=(\d+)', prog, re.M); sp = re.findall(r'^speed=\s*([0-9.]+)x', prog, re.M)
    summary['load'] = dict(frames=int(fr[-1]) if fr else None, speed=sp[-1] if sp else None)
    h = (run / 'harness.log').read_text()
    m = re.search(r'late joins passed (\d+) overlap through end (\d+)', h)
    summary['joins'] = m.groups() if m else None
    out.append(summary)
    print(json.dumps(summary))

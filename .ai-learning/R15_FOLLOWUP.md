# Round 15 follow-up · Shadow Studio

**Build 4, developer preview. Certification blocked on recording.** The [initial report](CRUCIBLE_2026-12-17_R15.md) remains the historical baseline. The published code under test was a1db057. The following 3d1f0f9 added a CI note. Tests used an M6 Mac mini with 24 GB, macOS 27.2.1, test-only bundle IDs and synthetic sources. No account, public stream or personal capture was used.

## Compare first

For the job of bringing material into an edit, the [Riverside project panel](https://support.riverside.com/hc/en-us/articles/38427310555933-Project-panel-in-the-editor) earns 10/10 on documented guidance. Entry, feedback, correction, returning to work and confirmation each earn 2. The guide covers previews, selection, filters and returning to finished work. There was no timed run of the competing binary. The guide grade contributes no points to Crucible.

## Evidence from the first milestone

| Check | Observation |
| --- | --- |
| Destruction | Killing build 2 at 0, 5, 10, 20, 40, 80 and 160 ms in three rounds left six unlisted 37 MiB copies. The previous harness accepted this. It now checks the signal or exit code, termination marker, helpers, saved project, media pool, clip references and unlisted files. Completed transfers receive a SHA-256 comparison. |
| Reconstruction | A private staging directory and a receipt cover import, relink and package installation through the project save. Recovery checks the dead process, directory identity, generated name, device, inode, size and modification time. Any unreadable revision defers withdrawal. Active, duplicate, legacy and previous projects are checked. Existing unrelated media remain untouched. |
| Forced quits | 28 of 28 same-volume kills reopened cleanly. 16 transfers persisted and 12 were absent. No partial or unlisted copy, lost caption, dangling clip or stranded helper. Two cross-volume runs of 14 forced quits each also passed using a separate mounted APFS disk image and a 389 MiB source. |
| Acceleration | With the blocking copy, 2 of 14 normal quits missed the 8 s bound. The other 12 had a 5,242 ms median. The cancellable copy passed all 14 with a 352 ms median and 820 ms maximum. Same-volume clones remain enabled. Two completed 389 MiB transfers matched the original SHA-256 after relaunch. Timings are debug measurements under concurrent load. |
| Refinement | 10 of 10 repeated transfers followed by Quit passed, median 375 ms and maximum 577 ms. 10 of 10 direct imports followed by Quit passed, median 297 ms and maximum 377 ms. The packaged accessibility walk found 38 labels, no missing expected capture labels and no unnamed buttons. A synthetic capture transferred and reopened, then 48 room switches completed during a separate synthetic recording. |
| Regression | The first full package run passed 375 XCTest and 339 Swift Testing cases. Twenty cases in each framework were skipped. This corrects the earlier tally that omitted the Capture XCTest suite. The shared import task change then passed 26 focused Swift tests and the hardware bitrate case at 2,897 kbps against a target of 3,000. The earlier hosted failure delivered 14% of the expected frames. A local pass does not resolve this variability. |
| Size | Before this milestone the gross count was 64,417 lines. After safeguards and the debug probe it was 64,576 of the six repositories’ 67,129. This is 3.80% below the combined baseline and 0.46% above the Mac-only baseline of 64,282. The 15% target remains open. |

## Build 4 • presentation and recording

- Consolidating the metadata for each room, canvas, capture type, category and destination removed 161 lines. Giving the viewer its own system background added one. The compact light screenshot now shows readable playback controls and timecode. This snapshot omits the separate player surface, so it cannot verify playback. The packaged probe counted 38 accessibility labels, no missing required capture labels and no unnamed buttons. It transferred and reopened a synthetic capture.
- The complete default suite passed again. Stream ran 294 XCTest cases with 19 skips and Capture ran 101 with one skip. Swift Testing reported 359 cases including 20 skips. Total passed 714, skipped 40, failed 0. Local low-motion VideoToolbox measured 2,914 kbps against a 3,000 target with 99% frame share and two drops. The [build 3 workflow](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/50211629610) passed on GitHub.
- The measured tree was 64,416 gross production lines, down 4.04% from the six originals. Reaching the 15% target still requires 7,357 fewer lines. Mac-only sources are 134 lines above that baseline. No blank-line stripping, exclusion changes or test removal.
- A 1,800-second recording through the same capture implementation saved 854,608,466 bytes at 1920 × 1080. Startup took 730 ms and finalization took 213 ms. AVFoundation decoded the test pattern from all 48,015 frames and FFmpeg decoded the stream with strictly increasing timestamps. **The motion test failed.** Mean delivery was 26.67 fps at a requested 60, with a worst interval of 4,231.67 ms. Sustained gaps began near 472 seconds, after approximately 300 seconds without input. The pattern still updated near 100 Hz. The Mac reported an awake display and an unlocked session. The app reported no interruption. A 45-second repeat at idle delivered 13.22 fps. A separate diagnostic build observed several seconds without ScreenCaptureKit callbacks and no writer backpressure at the gaps. The synthetic test window was occluded. The same effect in a genuinely visible window remains unconfirmed.

## Repeat the checks

Run `swift test --no-parallel` with an isolated scratch path. Build with `CONFIGURATION=debug ./scripts/build.sh` and use the printed test app path with `scripts/probe.sh "$app" "$scratch"`. Run `python3 -B scripts/quit-stress.py "$app" "$scratch" --only kill --source-seconds 9 --rounds 4`. For physical copying, point `--source-dir` to a disposable directory on a different volume, use `--source-seconds 96 --rounds 2` and run `--only transfer`, `kill`, `repeat`, `direct` and `complete` separately. Each invocation creates its own project. Keep generated media separate from the installed app and personal projects.

Initial local evidence is in the workspace under `scratch/crucible-r15-followup/log` including `kill-before`, `kill-ss3`, `cross-*`, `faster-*`, `complete-ss5`, `ss6-*`, `studio-full1`, `test-ss6` and `probe-ss6`. Retain summary logs after clearing the generated media and build caches.

### Reproducing the low-motion publisher check

[Hosted run 50214880752](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/50214880752) delivered only 18% of nominal video frames at 720p30, 74 drops and 677 kbps including audio. Rendering the same solid rectangle once per tick competed with the encoder. The test now supplies one immutable pooled BGRA frame on a monotonic 30 Hz clock. It retains the local RTMP receiver, real audio mixer, five-second run, monotonic packet checks, decoded frame counts and both absolute limits. It excludes container and audio bytes from bitrate and independently requires 75% of the requested per-frame video budget. The real-time compositor remains under separate integration tests. Local VideoToolbox and x264 produced 2,983 and 2,862 kbps against 3,000, at 98% and 97% frame delivery respectively. The hosted runner still has to demonstrate this change.

## Build 5 · separate motion from file validity

**Developer preview. Certification remains blocked.** The earlier score and failed runs remain part of this record. No microphone, camera, desktop recording, account, live service or public destination was used. The generated moving image was in the test process. The editor received local fixtures.

### Capture

The old 1080p60 run averaged 26.67 frames per second with a worst interval over four seconds. A stalled window can stop delivering frames without reporting a disconnect. For window-only capture, short bursts of small redraw requests use the same selected window. Only original stream frames enter the movie. A still source, a suspended source and an explicit Stop inhibit this recovery. The watchdog bounds reconfiguration and finalization. See [Apple’s idle frame status](https://developer.apple.com/documentation/screencapturekit/scframestatus/idle). Still footage and hidden windows have separate checks.

The continuous-motion check requires at least 95% of target on average and 90% in each complete minute, no unreadable or backward pattern codes and no interval above 500 ms. A valid movie can fail this check. All samples use the same 100 Hz display. The pattern advances on every refresh, so omitted source codes are expected at 60 fps. No added copies of frames count toward recovery.

| Synthetic source | Decoded frames | Mean fps | Longest hold | Result |
| --- | ---: | ---: | ---: | --- |
| 1080p60 for 1,800 s | 107,394 | 59.66 | 1,317 ms | Failed. The app warned. Both timestamp checks and full decode passed. |
| 4K60 for 900 s | 53,903 | 59.89 | 645 ms | Failed. The app warned. Both timestamp checks and full decode passed. |
| Instrumented 4K60 for 1,050 s | 62,816 | 59.82 | 495 ms | Motion passed with only 5 ms of margin. |

On the instrumented repeat no encoder readiness checks rejected frames around the long interval. The maximum measured append was 3.33 ms. The pattern continued to animate. This narrows the investigation to delivery timing. It does not establish the cause of the earlier gaps. A separate 150 s process-only system-audio run at 1080p60 produced 51.05 fps and a stereo AAC track. It failed the motion rate criterion. This input was deliberately silent. Synchronization with speech remains untested.

### Interruption, handoffs and regressions

- One full suite exited with signal 11 in the export cancellation section. Twenty narrower repeats on the earlier code did not reproduce the signal. A controlled test proved that pending frames could outlive cancellation, contrary to [Apple’s compositor contract](https://developer.apple.com/documentation/avfoundation/avvideocompositing/cancelallpendingvideocompositionrequests()). The old implementation returned immediately while a frame was held. Now it drains that batch. The timeout, cancellation and cleanup paths share one reader shutdown. Thirty subsequent repetitions of five cancellation points, stalled reads, active rendering and simultaneous release passed. The exact cause of the original signal remains unproven.
- The next full run caught stale build metadata. After correction, 379 XCTest and 341 Swift Testing tests executed and passed. Another 20 XCTest and 21 Swift Testing tests were skipped. Opt-in checks are recorded separately. The packaged test app played the muted preview to 0.635 s, rendered normal and compact layouts, found 38 expected accessibility labels and zero unnamed buttons in the sampled window, rejected an empty transfer and reopened a transferred capture. This was an in-process check, not a spoken VoiceOver session.
- Run bash scripts/workflows.sh with an existing absolute scratch folder. Both the development Python engine and bundled engine passed the same five jobs from Capture, Voice, Stream, Import and Wire into Edit, each fresh and returning. The tests compare reopened content and the timeline and check menu state and late permission completions. They do not start a real transmission. The hosted workflow now checks each handoff explicitly.
- The packaged quit plan completed 64 requests with 50 normal exits and 14 deliberate kills. Median normal exit was 246 ms, maximum 2,988 ms. No unlisted media or missing projects after relaunch. Eight transfers passed SHA-256 comparison.
- [The hosted low-motion test](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/50217993589) passed on the preceding revision. The runner delivered only 13% of nominal video frames with VideoToolbox and 42% with libx264 at 1,208 and 1,197 kbps respectively. Use that result for payload regression checks only. Never infer real-time broadcast readiness from it.

### Performance and size

The one-hour editor run on the intermediate build completed 575 cycles including 58 exports. Editing, save and composition medians were 0.91, 4.67 and 9.10 ms. A complete cycle varied from a 39.09 ms median to 10,409 ms at worst under load. The 119 process samples showed 27–29 descriptors. RSS started at 82.27 MiB and ended at 33.27 MiB. The slope after the first ten minutes was +4.11 MiB/hour. Recheck over a longer run before drawing conclusions.

Two interleaved old/new/new/old blocks compared optimized builds with debug probes enabled. Each version ran four room sweeps and four sets of 20 returns from Wire to Edit. The median of the four return medians changed from 120.50 to 95.52 ms, child CPU time from 8.46 to 7.11 s and sampled peak RSS from 183.75 to 188.40 MiB. Total elapsed time across six returns changed from 723.5 to 634 ms, with sampled peak RSS of 237.7 and 227 MiB. These are local timings on a busy host, including helper and measurement overhead. The first trial predates the cancellation change.

The unchanged source counter reports 64,246 production lines against 67,129 across the six original repositories, a 4.29% reduction. The 15% gross target is 57,059 lines. Relative to the 64,282-line Mac-only baseline, the change is 0.06%. Consolidating the shortcut pane removed duplicate behavior. Moving the unused archive installer and preview fixtures into tests removed them from the shipped product but did not delete their test code. The count includes new safety and integration code. No source files were excluded from the counting script.

Evidence keys in the local scratch log folder include main-full5, probe-main5, flow-dev, flow-media1, reader-before, reader-fixed, frame-before, frame-after, edit-soak, quit-5-normal, fullmotion1, fullmotion4k, trace-2 and audiosilence1. Do not attach user media or private documents to a report.

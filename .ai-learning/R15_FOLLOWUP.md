# Round 15 follow-up · Shadow Studio

**Build 10, developer preview. General release remains blocked by lost frames under heavy load with the default encoders.** The [initial report](CRUCIBLE_2026-12-17_R15.md) remains the historical baseline. The initial follow-up tested a1db057. The following 3d1f0f9 added a CI note. Tests used an M6 Mac mini with 24 GB, macOS 27.2.1, test-only bundle IDs and synthetic sources. No public stream or service account was used. An earlier test window contained a live display preview. The local images were removed and the probe was replaced in build 8.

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

## Build 6 · December 18

### Destruction

- A later build 5 run captured 107,080 frames in 30 minutes at 1080p60. It warned about holds of 812 and 793 ms near minutes 16 and 17. The test wrapper changed during execution and did not finish normally. We reran the timestamp checks and full decoder separately. Both passed. We froze the next recording harness for the duration of each test.
- Suppressing the screen callbacks for 1.20 and 1.15 seconds in a disposable copy of the recorder yielded 50.10 fps with a 1,218 ms hold. The picture carried a sequence number. The generator ran at 100 Hz and the requested output was 60 fps, so skipped numbers alone are expected.
- The export tests moved the destination directory, substituted a staged file and saved a third copy during recovery. The previous code could write into a replacement folder or delete the competing save. Those were release blockers.
- The first full suite exposed a publisher reconnect failure. Five of ten isolated attempts failed. With 13 video slots withheld after the first frame, the local FFmpeg receiver accepted one video and 16 audio packets, then failed with error -22. Audio could reach the muxer before the initial video packet with timestamp zero.

### Reconstruction

For silent and system-audio-only capture, the writer paces video and accepts stereo 48 kHz AAC on the same capture clock. It rejects stale input. When the selected window stops delivering frames, a bounded redraw request targets that selection. Only a valid frame from the original filter can fill a gap. The stream heartbeat remains independent. In a 17-second repeat of the two missing bursts, the revised recorder delivered 57.68 fps with a 155 ms maximum hold. On a 75-second audio-enabled repeat the longest hold fell from 1,220 to 140 ms. A 100 ms polling experiment had left a 213 ms gap and poor throughput. We discarded it.

Static content and unavailable content need different treatment. Two ten-second stills produced no false interruption. Hiding the window for nine seconds caused a warning and a 13.2-second picture gap. Restoring the window did not instantly restore screen delivery. More requests and replacing the filter were unreliable. Studio now signals a paused picture in the menu and popover and records a sustained interruption even when stopped before the window returns. Never widen the selection to work around a hidden window.

Exports recheck the staged file and directory, pin the directory during renames and preserve the displaced file when recovery cannot safely swap it back. The tests cover retention and stale cleanup. During a separate manual removable-volume exercise, a refused ExFAT mount repeatedly requested administrator approval. We stopped that exercise and removed the administrative fallback. An identity test uses synthetic property lists. The default test suite must never mount media. The earlier APFS detach checks do not certify ExFAT. Leave physical and manually mounted removable-volume behavior pending.

The hardware and software publishing paths now share a 100 ms lead-in. Both streams retain their relative timing. The controlled receiver took 211 packets in order with audio starting at 1 ms and video at 100 ms. The reconnect case passed 12 consecutive repeats. A former test required the internal origin to be zero. Three repeats confirmed that assertion was stale. Five new runs checked the saved MP4 itself, including decode and per-track order. Video began at zero. Relative audio offsets were 29, 7, 7, 7 and 7 ms, all within the 2 ms tolerance of their source offsets.

### Acceleration and refinement

- The 130-second and 1,200-second 1080p60 runs with system audio enabled captured 7,809 and 71,963 frames. They averaged 59.98 and 59.96 fps with maximum holds of 40 and 110 ms. Both passed packet and frame timestamp checks and full audio and video decode. The 20-minute run used the writer change before the final pause UI change. Its test pattern occupied only the fixture app's own window. Audio was silent. Separately, a synthesized PCM tone intended for 0.500–1.250 seconds decoded at 0.500021–1.249979 seconds. Neither check establishes real microphone sync.
- On successful loopback attempts median first media was 326.6 ms before and 323.84 ms after. The earlier five successes had no drops. There were four dropped frames across the next twelve attempts. An additional 500 export publication samples showed 598 µs median with a 15.5 ms 95th percentile under contention.
- System Settings instructions now identify Shadow Studio. The regression check failed nine times on the former strings. Existing project paths, storage identifiers and preferences stay compatible.
- The source count is 64,385 lines against 67,129 in the six originals, a reduction of 4.09%. Reaching 15% requires 7,326 more lines of savings. Against the Mac-only 64,282-line baseline the merged build is 103 lines larger. Keep the recovery code until a measured replacement is safer.

### Certification in progress

The complete default run passed 384 XCTest cases and 346 Swift Testing cases. It skipped 20 and 21 respectively. One additional editor mutation run with seed 151206 completed 1,000 cases. The editor rejected 795 and accepted 205. A packaged debug probe verified 38 expected accessibility labels with no unnamed buttons in the sampled window, transferred the selected capture, reopened the project and exited without a modal sheet. This does not establish spoken accessibility. [The product review](PRODUCT_EXCELLENCE_R15.md) records the ten handoff checks separately.

The six packaged quit groups passed 114/114 with a reopen after each attempt. That includes 64 room / transfer / forced termination cases, ten repeated commands, ten direct saves, two completed copies, 14 forced exits and 14 cancellations across volumes. All 28 cross-volume early exits left a clean project without a newly committed transfer. They verify abandonment only. The two completed transfers passed byte checks on the original volume. The maximum regular exit across the six groups was 634 ms. The temporary cross-volume fixture was detached and retired.

Three interleaved blocks of build 2, 6, 6, 2 on the same computer produced these medians. Each optimized build had the debug probe enabled and ran six room sweeps plus six sets of 20 returns from Wire to Edit. Other test jobs were active.

| Measure | Build 2 | Build 6 |
| --- | ---: | ---: |
| First sweep, sum of six switches | 627 ms | 628 ms |
| Second sweep | 480.5 ms | 448 ms |
| Median of the repeated Edit returns | 79.85 ms | 79.17 ms |
| Sweep sampled peak RSS | 244.55 MiB | 247.85 MiB |
| Sweep CPU, including child processes | 3.64 s | 3.77 s |
| Repeated returns sampled peak RSS | 184.5 MiB | 189.2 MiB |
| Repeated returns CPU | 5.92 s | 6.17 s |

Return times improved slightly. CPU and memory rose. Performance parity remains open. A separate 5,000-shot test produced 6,666 clips, 2,500 captions and 500 markers. Reopen took 81 ms and median editing took 5.71 ms across 60 edits. The near-end one-second export decoded to 30 blue frames and a sound track. Export took 18.9 seconds on first pass, 28.4 seconds on replay and 0.417 seconds on another replay. A different 2,200-shot composition with music and captions took 0.257 seconds to export the deep range. Profile the long tail before changing composition logic.

## Build 7 · December 18

### Destruction and reconstruction

- The [hosted build 6 test](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/50239513697) measured 204 kbps against 3,000, a frame share of 0.09 and 45 drops. Keep both payload and elapsed-time checks. A local success alone cannot certify the hosted video path.
- A stream that kept its connection for 350.84 seconds delivered 5,313 frames at 15.14 fps. It had 181 picture gaps longer than half a second. The local recording delivered 30 fps. The fault test now reads the clean receiver's actual picture timestamps, checks continuity in each segment and checks the frame count over the session. Run with synthetic sources, a local listener and fake keys.
- Alternating 0.8 ms early ticks produced 100 missing frames in 600 at both 30 and 60 fps. Changing rates at ten seconds produced 119 false misses. The compositor and reduced-rate publisher now share a clock which uses the original time and integer slots, tolerates early callbacks and starts a new series on a rate change. It emits the latest frame once after a long gap. Six timing expectations failed in the old implementation. The revised focused run executed 54 tests successfully with one skip.
- Severe frame loss could appear as Fair when an earlier test saw a mild problem. Three assertions reproduced it. The worst condition wins now. A separate four-second measurement samples recent encoder progress even when no new telemetry arrives. It resets on reconnect. The health run executed 83 tests successfully. The display cannot confirm what a remote viewer received.
- Capture now lets the editor request an exact saved item. A disappeared selection cannot silently send another file. The in-app accessibility walk initially exposed the hidden editor toolbar in Capture. The revised debug app showed 28 labels in each of two Capture checks, all expected controls, no unnamed buttons and no hidden editor commands. The probe activated a recent capture, confirmed the transfer after reopening and checked that the Edit toolbar returned. The earlier label counts include controls that did not belong in Capture.
- The import bridge rejects fractional protocol versions and bounds oversized fields before narrowing them to integers. StudioKit shares file and directory selection while retaining callers' prompts, allowed types and cancellation behavior.

### Endurance and acceleration

The recording harness used its own synthetic window, with no microphone or system audio, on the build 6 capture path. Each completed file passed motion checks, strict packet and frame timestamp checks and full FFmpeg decode. The pattern inspector recorded no unreadable or backward samples. Repeated pattern values matter separately from output frame count.

| Requested capture | Measured duration | Decoded frames | Mean fps | Longest hold | Repeated pattern values |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1080p60 | 1,800.032 s | 107,339 | 59.63 | 163 ms | 1,594 |
| 4K60 | 1,200.042 s | 71,694 | 59.74 | 300 ms | 1,556 |
| 4K60 | 900.040 s | 53,452 | 59.39 | 213 ms | 1,095 |
| 4K60 alongside two broadcasters | 600.070 s | 35,775 | 59.62 | 135 ms | 670 |

Hiding the source until Stop in a separate 12-second negative control caused an 8,043 ms hold. The picture warning appeared and the file decoded. That is a correct warning and a failed motion check. There is no evidence for a microphone mix or arbitrary occluded third-party windows.

The build 5 editor workload ran 10,800 seconds with 1,535 cycles, including 154 export cycles. There were 26–28 sampled descriptors, starting and ending at 27. Sampled RSS went from 87.73 to 37.89 MiB with a 0.22 MiB/hour slope after the first ten minutes. Non-export cycles had a 31.84 ms median and 101.15 ms p95. Export cycles had a 7.32 s median and 24.05 s p95. Six took over 30 seconds, with a worst of 232.22 seconds. Samples during competing media work showed waits inside the system video encoder. Shorter mixed trials completed 89 exports across 885 edit cycles in 95 seconds and 226 across 2,251 cycles in 212 seconds. They did not establish a bound on the long tail.

### Separate connection recovery from picture quality

Both fault runs used two loopback destinations, one local recording and a muted slate. The test injects throttling, resets, stalls and refusals. It restarts both outputs intentionally to test a one-minute recovery window. The remaining route should stay continuous between planned restarts. Each run finished the cycle it had started.

| Clock | Recording | Recoveries | Worst recovery | Unexpected clean restarts | Longest clean picture gap |
| --- | ---: | ---: | ---: | ---: | ---: |
| Previous | 1,905.7 s | 21/21 | 11.6 s | 0 | 7.894 s |
| Revised | 1,209.1 s | 13/13 | 11.8 s | 0 | 8.530 s |

Both recordings decoded at 30 fps. Both live tests failed. Across the shared 600-second 4K load, the median of complete ten-second receiver windows moved from 23 fps to 30 fps. None of 59 windows on the previous clock and 54 of 58 on the revised clock reached 28.5 fps. The sessions started at different times, so the windows do not align exactly. On the revised clock 116 of 120 complete windows across the entire run met that mark. Four gaps over 500 ms remained. Keep the longest-gap test.

While the two streams and 4K capture were running, a further late-join test delivered 36 pictures on the original route and seven after reconnect. The encoder lost 55 frames and the send queue dropped 168. A second disconnect test also failed. In isolation the same tests delivered 273 and 243 frames, then 333 and 244, with no counted drops. The isolated low-motion test measured 2,757 kbps, 97% frame share and one drop. Preserve the overlapping failures when reporting an isolated suite pass.

### Limit the pictures waiting inside VideoToolbox

The one-frame input mailbox protected the app’s queue but could not bound work already accepted by the encoder. During six late-join trials, median completion time reached 520–538 ms. The low-latency send queue correctly discards stale pictures at 500 ms. This combination left a connected receiver with no new picture for seconds.

A forced hardware flush at 100 ms dropped delivered pictures from 268 to 74 in one comparison. A nonblocking admission limit worked better. In the additional publisher trial, limits of 3, 5, 7 and 9 yielded 129, 187, 211 and 200 pictures respectively on the original feed. At 7 the measured median delay was 257 ms, the 95th percentile 322 ms and maximum 360 ms. These are separate trials, with no statistical claim about an optimal limit on other Macs.

The new [VideoToolbox output handler](https://developer.apple.com/documentation/videotoolbox/vtcompressionsessionencodeframe%28_%3Aimagebuffer%3Apresentationtimestamp%3Aduration%3Aframeproperties%3Ainfoflagsout%3Aoutputhandler%3A%29) holds a slot until its closure is released. Low latency allows seven pending pictures. Balanced allows fourteen against its longer budget. Rejected inputs, discarded submissions and stale send packets remain visible as drops. Lost submissions request a keyframe. Missing-sample and cancellation tests check that slots return, and that a successfully delivered sample is never counted as discarded.

The overload test ran two pairs of local receivers with separate recordings and fault injection. A third synthetic 4K60 capture ran for 215 seconds. Additional publishers joined while the encoders were busy. The unbounded reference also included the limit sweep on the short publisher. These runs are a stress comparison with overlapping work, not a controlled measurement of one option in isolation.

| Live encoder | Clean A / B fps | Worst A / B gap | Windows meeting 28.5 fps, A / B | Synthetic 4K fps | Longest hold |
| --- | --- | --- | --- | ---: | ---: |
| Unbounded input | 22.44 / 22.33 | 8,830 / 8,030 ms | 19 / 19 of 35 | 59.71 | 158 ms |
| Seven submissions | 28.20 / 28.22 | 129 / 105 ms | 22 / 22 of 35 | 59.64 | 143 ms |
| Seven with separate NV12 conversion | 28.16 / 28.17 | 106 / 103 ms | 20 / 20 of 35 | 59.51 | 155 ms |

The local recordings decoded at 30 fps. Both destinations recovered from four faults on each guarded run. All eleven additional guarded late joins passed. The two long-running receivers still fell short of 95% delivery. Keep the rate and 500 ms checks separate so the diagnostic identifies the failure. The separate color conversion failed to deliver more frames and was discarded. The final drop-accounting revision passed seven focused checks and the full suite. The overload figures above belong to the preceding bounded prototype.

### Inspector visibility and help

The original packaged test hid Edit’s inspector and detected that Import inherited that choice. Wire used the same storage key. Each room now remembers its own choice. The test closes and reopens Import’s inspector through accessibility, opens Wire with a local fixture, toggles its inspector and confirms that Edit still offers Show Inspector. No article, agent or bridge is needed.

The editor toolbar now uses [ToolbarContent.hidden](https://developer.apple.com/documentation/swiftui/toolbarcontent/hidden%28_%3A%29). Six interleaved trials per variant, each returning to Edit 20 times, measured a median of 73.62 ms with the old leaking controls, 94.30 ms with conditional items and 84.33 ms with hidden items. First room sweeps took 603, 610 and 610 ms. Repeat sweeps took 445, 451 and 479 ms. Removing unavailable actions improved correctness and cost time. Keep the performance comparison open.

Import previously directed people to the standalone installer. All support routes now point to the merged project. Use the releases list even before a first public release. Reading a closed Help menu reproduced stale commands in all six background checks. Opening the menu let SwiftUI refresh the active room. The final probe opens and closes Help without choosing a link, checks four common commands and the room-specific actions, then verifies the transfer and reopened project.

### Local candidate verification

The complete local run recorded 413 XCTest cases and 372 Swift Testing cases. Of those, 744 passed and 41 were skipped. Low-motion hardware video measured 2,660 kbps against 3,000 with zero drops and a 0.97 frame share. Software measured 2,862 kbps with zero drops and a 0.97 share. The packaged probe completed in 32.10 s, including fixed waits, and verified all six Help menus. Both Capture passes found 28 accessibility labels, zero missing controls and zero unnamed buttons. First-use and returning handoffs passed for all five sources. These checks used local synthetic data. They do not certify spoken feedback, microphone input, live destinations or performance on another Mac.

Production source including comments and debug branches totals 64,553 lines. Compared with 67,129 original lines this saves 2,576 (3.84%). Another 7,494 would be needed for 15%. The Mac-only comparison starts at 64,282. Never credit removed tests, compressed formatting or moving code outside the measurement.

The packaged quit test repeated the normal plan twice, then repeated direct, duplicate and completed transfers twice each. All 86 relaunch checks passed. The 72 ordinary exits had a median of 171 ms and a maximum of 626 ms. The 14 forced exits left no missing files, partial files, unlisted copies or changed projects on relaunch. One Import transition at 150 ms still had a helper at process exit. None remained at three seconds. Investigate that interval before claiming immediate teardown.

### Provisional Crucible assessment

| Category | Initial R15 | Build 7 | Judgment |
| --- | ---: | ---: | --- |
| Reliability | 19/25 | 20/25 | Repeated interruption and save protection passed. Severe concurrent load still loses video. |
| Performance | 14/20 | 15/20 | Reduced gaps and long capture samples. Room switches and sustained delivery need work. |
| Workflow | 15/20 | 17/20 | Five handoffs, direct selection and recovery repeated. No independent human trial. |
| Regression | 13/15 | 14/15 | Packaged actions, clock, media, receiver and helper checks added. Some paths remain skipped. |
| Security and integrity | 7/10 | 8/10 | Guarded replacement and synthetic key checks. Device and live service review remains open. |
| Distribution | 2/5 | 2/5 | Local debug app verified. This score excludes pending hosted and archive checks. |
| Visual and accessibility | 3/5 | 4/5 | Compact and full-size captures, label checks and button presses. Spoken behavior remains untested. |
| Total | 73/100 | 80/100 | **Blocked for general release.** The delivery failure overrides the total. |

The next gate is an actual receiver under long concurrent capture, with frame and time thresholds unchanged. Compare one complete Studio workload with the multi-publisher overload. Keep the negative cases in the record.

## Build 8 · December 18, 2026

### Destruction

[Build 7 on GitHub](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/50258956367/job/155012511852) measured only 391 kbps on the hardware low-motion check against a 750 kbps floor. Import could leave a helper at process exit, start another from a late refresh or fail to reap one after it closed stdout. A 1 MiB write into a blocked pipe let a 0.4 s timeout take over 6 s. The prior bookkeeping retained 20,000 entries after 10,000 completed jobs. A player waiting for a result could hang on a restart.

An earlier debug probe photographed the app’s own window while its Stream preview showed the Mac display. That made the test images unsafe. The run stopped and the affected local image folders were removed. No images went into the repository. Earlier window images are excluded as release evidence.

### Reconstruction

Import shares one teardown across callers, closes the pipe asynchronously, reaps a stalled helper and distinguishes a reusable stop from final shutdown. Release completed jobs, handle an early result and resume waiters on cancellation or restart. The low-motion check now uses the compositor timer settings and counts offered, decoded and missed pictures. The bitrate and frame thresholds are unchanged.

The new debug probe uses a synthetic slate, isolated preferences and empty credentials. It skips Stream device startup and Capture shortcut registration. It checks the slate before rendering, uses the AppKit view cache and checks playback progress separately. Both runner scripts refused a test bundle without the new marker. Do not accept a system password or screen permission prompt for this check. This fixture does not prove live display or microphone behavior.

### Acceleration

In the matched two-project challenge, two senders each wrote a local MKV and sent a muted 720p30 slate to two loopback receivers. A separate 4K60 source ran for 215 s, with eleven short late joins. One route per sender was throttled, reset, stalled and refused. Both recovered four times. No device or network service was needed for the receiver checks. Minimum delivery is 28.5 fps with no gap over 500 ms.

| Route | Clean A fps | Clean B fps | Largest gaps A / B | Result |
| --- | ---: | ---: | ---: | --- |
| Original queue | 22.44 | 22.33 | 8,830 / 8,030 ms | Failed |
| Seven pending frames | 28.20 | 28.22 | 129 / 105 ms | Failed rate |
| Hardware broadcast and optional x264 recording | 29.99 | 30.00 | 66 / 46 ms | Passed |

The optional route delivered 10,524 and 10,511 frames. All 70 complete ten-second intervals reached at least 29.9 fps. Both MKVs decoded without errors at 30 fps. The additional capture had 12,794 readable frames at 59.50 fps and a maximum hold of 157 ms. In the earlier matched prototype at 166 s, the sampled encoder CPU totals rose from 18.85 and 18.23 seconds to 40.00 and 39.80 seconds. The new choice is opt-in. Old profiles continue using the original encoder.

A separate single-project control ran for 1,207.5 s with two receivers and a local recording. All 13 recoveries succeeded. The clean receiver stayed above 28.5 fps in each of 120 complete intervals. A concurrent 900 s silent 4K60 fixture yielded 53,683 readable frames at 59.65 fps with a 155 ms maximum hold. This is evidence for the capture path on that revision, not a device test of a later signed binary.

### Refinement

Stream offers **Record with x264 (CPU)** in its recording controls. Check system load and test a short take first. The setting does not change the broadcast or replay encoder. A new and returning project each completed the five handoffs. The packaged probe verified six Help menus, separate inspectors, two Capture label scans with zero unnamed buttons, the selected saved file, and save and reopen.

### Certification

The default local suite registered 415 XCTest cases and 385 Swift Testing cases. It passed 759 with 41 skipped. Hardware and x264 measured 2,663 and 2,862 kbps against a 3,000 kbps target. Both offered and decoded 150 of 150 frames with zero drops. The isolated Import targets passed 40 Thread Sanitizer tests, including delayed output, concurrent writes, cancellation, result retention and helper shutdown. The blocked write timed out in 425 ms. Shutdown took 2.02 s.

All 86 exit cases passed, including 14 forced kills. Ordinary exits took a median 126.5 ms and a maximum 617 ms. In 30 extra quits 150 ms after opening Import, helpers still present at exit fell from 8 to 0. None remained after three seconds on either version.

| Crucible | 7 | 8 local | Evidence limit |
| --- | ---: | ---: | --- |
| Reliability | 20 | 21 | Improved shutdown and waiters. Default competing load still fails. |
| Performance | 15 | 15 | Optional route passes at higher CPU cost. |
| Workflow | 17 | 17 | Ten local handoffs. Independent trial open. |
| Regression | 14 | 14 | Additional failure cases and synthetic preview guard. Hosted checks pending. |
| Security and integrity | 8 | 8 | Safer fixtures. No live account or permission review. |
| Distribution | 2 | 2 | Debug package only for this revision. |
| Visual and accessibility | 4 | 4 | Packaged labels and actions. Spoken review pending. |
| Total | 80 | 81 | Blocked for general release. |

Source is 64,751 lines against 67,129 in the original six, a 3.54% reduction. Another 7,692 lines would be required for 15%. The Mac-only reference is 64,282 lines. Avoid removing safety checks or changing the counting method.

Reproduce the default suite and packaged checks as above. For the receiver case, use the opt-in FaultSoakTests test with STREAMSHADOWS_FAULT_SOAK_OUTPUTS=2, STREAMSHADOWS_FAULT_SOAK_SECONDS=285, STREAMSHADOWS_FAULT_SOAK_ENCODER=vt and STREAMSHADOWS_CPU_RECORDING=1. Use isolated test roots. The local evidence includes main-full8c, imp-tsanio, import-quit-8c, quit8c, hand8c, split8-4k and the two soak-fault-split8 receiver reports. A short run alone cannot certify long sessions.

## Save collisions and Import under load · build 9

**Hold build 8.** Its [hosted run](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/50267760837) measured 388 kbps on the hardware check against the 750 kbps floor. It offered 102 of 150 frames and decoded 19 with 75 reported drops. An additional recording test also found a data protection defect. That defect overrides the earlier 81/100.

### Destruction

A synthetic writer changed the selected destination just before the recording exchange. Another save landed during recovery. The earlier code restored the older edit over the newest one, which was then hidden as a partial recording. Moving the parent folder and recreating its path also led to publication or deletion of an unrelated file on both successful and failed encoder exits. No real recording or user file was involved.

Import lost a completion when 5,000 progress updates filled its 4,096-message buffer. A helper that closed its input while staying alive could appear connected. Oversized split lines could be mistaken for a new record. A release build of the encoder checks also exposed a Capture test that depended on a debug-only fixture.

### Reconstruction

[File publication](../Sources/StudioKit/FilePublication.swift) now shares metadata preservation, folder identity and recovery names. Check the file under the selected name before a rollback. A third save in that interval stays where it was. Use an exclusive rename in the open directory for the displaced copy. Check the original folder before finishing or discarding a partial. [Interruption fixtures](../Tests/StreamShadowsTests/SaveInterruptionTests.swift) cover a moved folder, an occupied recovery name, a broken link occupying the second name and an unrelated file under the old path. [Export tests](../Tests/ClipShadowsTests/ExportTests.swift) cover captions and movies. Actual removal of an external volume remains unverified. The default tests do not request a disk image or elevated privileges.

[Import](../Sources/VideoShadowsCore/EngineClient.swift) now waits for the single listener to drain at 4,096 queued records or 8 MiB of input lines. It combines adjacent progress for the same task and job. Completion messages remain ordered. The parser discards an oversized record through the newline. A broken input pipe ends the unhealthy session. [Boundary tests](../Tests/VideoShadowsCoreTests/ImportBoundaryTests.swift) cover 12,000 ordered completions, 128 large completions, a waiting reader during shutdown, progress bursts, malformed input and a closed input pipe. The saved-file handoff rule is tested in debug and release configurations.

### Acceleration

| Workload | Before | After |
| --- | ---: | ---: |
| Parse a fragmented 4 MiB page, 8,192 pieces | 1,781.822 ms | 7.269 ms |
| Parse 100,000 short records | 35.094 ms | 12.924 ms |
| Read all 10,000 queued jobs from the local Python helper | 2.614 s | 1.634 s |
| Completed tasks retained after 5,000 updates | 0 | 1 |

The parser numbers are medians of four interleaved release runs per revision. The queue used six pairs of the same local integration fixture with order verification. The queue timings include the full test. They do not measure Internet downloads. A separate generated input drove the actual CaptureMovieSink at 3840 × 2160 for 15 s. All 900 frames decoded, with 16.67 ms maximum spacing. This does not verify live ScreenCaptureKit behavior or simultaneous overload.

### Refinement

The recovery warning identifies the destination and the displaced filename. If it cannot publish the copy, the warning identifies the hidden file. The [guide](../docs/Guide.md#recover-from-a-mistake) explains how to compare the versions. The test bundle rendered its own views, verified the muted Stream slate and checked Help in all six rooms. Both Capture checks found 30 labels, no missing controls and no unnamed buttons. The probe rejected an empty capture, transferred the selected recent file and reopened the project. The [ten handoffs](PRODUCT_EXCELLENCE_R15.md) used synthetic files.

### Certification

- Local suite with both rate checks included, 768 passed and 41 skipped. Thread Sanitizer passed 46 Import and 20 recording, replay and recovery cases. A separate set of 8,000 concurrent renames completed 5,952 replacements, rejected 2,048 and lost no competing edits.
- The optimized encoder check measured hardware at 2,924 kbps with 147 of 150 frames decoded and three drops. Software measured 2,862 kbps with all 150 and no drops. The debug suite measured 2,662 and 2,862 kbps with all frames. The target remained 3,000 kbps. CI now runs [the same two tests](../scripts/verify-encoder-rate.sh) separately in release mode and requires output from both. It runs the rest in debug.
- All 86 interruption cases passed. The 72 ordinary quits took a median of 387 ms and at most 946 ms. Fourteen forced stops recovered. No helper was observed at normal exit. Another 30 rapid Import exits averaged 330.4 ms with zero helpers at exit and three seconds later.
- Source measured 64,910 lines versus 67,129 across the six repositories, down 3.31%. The Mac-only reference is 64,282. The 15% goal requires another 7,851 lines of genuine simplification. The count includes added safety checks.

| Crucible | 8 | 9 local | Evidence still needed |
| --- | ---: | ---: | --- |
| Reliability | 21 | 22 | Moved-folder and competing-editor fixtures passed. Removable-volume interruption remains open. |
| Performance | 15 | 16 | Faster parser and ordered queue. Repeat the default competing broadcast load. |
| Workflow | 17 | 17 | Ten handoffs. Independent first use pending. |
| Regression | 14 | 14 | Hosted results and optional skips remain separate. |
| Security and integrity | 8 | 9 | Preserved other edits and folder identity. Real permission boundaries pending. |
| Distribution | 2 | 2 | Isolated debug bundle. No 9 archive verified here. |
| Visual and accessibility | 4 | 4 | Live app labels and actions. Spoken walkthrough pending. |
| Total | 81 | 84 | Blocked for general release. The earlier overload failure still applies. |

Next, replay fault injection on the same current source while the Capture writer consumes generated 4K frames. Judge received frames, timestamps and readable local recordings independently. Record the new stimulus separately from the earlier desktop path.

### Quit timing check

Two additional comparisons each alternated 36 exits per revision across six rooms and three transfer cases. The first comparison overlapped other packaged app checks. The medians were 232.0 ms before the latest recording changes and 376.6 ms after them. The second alternated within each case with compilers and other app launch tests paused. The three long endurance tests continued. Its medians were 122.7 and 123.6 ms respectively. All 144 quits reopened intact, all 26 completed transfers matched their source hashes and no helpers survived. The slowest revised quit took 3,063 ms on the first Import launch in the second comparison. The next seven Import exits across the two revisions took 115–234 ms. Check this outlier on independent fresh profiles before concluding that first use is consistently fast.

## Save, quit and timing · build 10

### Destruction

The [build 9 hosted run](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/50278517257) passed. Its hardware check decoded 18 of 150 frames in the hosted environment. That test verifies encoder rate on a low-motion scene. It cannot certify motion or smooth delivery.

- A second Voice instance could overwrite a newer draft. A bad draft could displace the previous recovery copy. Tests also exposed a later script change hidden by canonically equivalent text and a clock adjustment that prevented another save.
- Ordinary Quit could bypass Capture's stop and save path. A direct test of AppKit termination from both a main queue callback and a task hit the fixture watchdog. The timer path did not.
- The earlier two-hour run recovered 85 times but 49 of 750 complete ten-second windows fell below 28.5 fps. A whole-file average masked the late losses.

### Reconstruction

The draft and Wire credential writers use a shared lock, an open parent directory, single-link checks and a synchronized staging file. Refuse a replaced destination and keep a distinct backup of unreadable draft data. The comparison protects cooperating Studio instances. The tests do not establish immunity to an adversarial rename in every interval between system calls. A failed autosave leaves the current text available for Save Script.

The workspace now waits for a transfer, settles Capture, flushes Edit, checks Voice and then stops background services. A veto leaves the app open. The normal path returns control to AppKit before completing the save. A system request gets a bounded [deferred termination decision](https://developer.apple.com/documentation/appkit/nsapplicationdelegate/applicationshouldterminate(_:)) and [one reply](https://developer.apple.com/documentation/appkit/nsapplication/reply(toapplicationshouldterminate:)). Studio observes the system request even before Capture opens.

### Acceleration

On this Mac, a 60 fps timer interval rounded down became 399,999 clock ticks. Rounding up gives 400,000. Across 360 ten-second samples in a real hour, the fitted shift of minimum callback time was −41.12 versus +0.64 nanoseconds per frame. With 216,000 periods each, the old timer emitted 213,367 and the new timer 214,361. The pair had 1,398 versus 335 rejected callbacks, and 1,235 versus 1,304 merged timer periods. The clocks were offset by 8.33 ms. This was a scheduling test under other load, without a video encoder.

**Additional failure found in certification.** The first 30 fps callback in another run arrived 8.967 ms late. Even with corrected interval rounding, the first callback can shift every subsequent frame boundary. A deterministic three-hour simulation with that delay and alternating zero and two milliseconds of jitter rejected 161,999 of 324,000 callbacks. An experimental clock anchored to the scheduled deadline rejected none. The experimental change is outside build 10. Retest real publish and capture timing before release.

The competing load used two muted 720p30 streams, a local recording per publisher, 11 late joins and a 215-second synthetic 4K60 writer. All eight network recoveries finished. Decode the outputs and check complete intervals, even when the test process exits successfully.

| Revision and local recorder | Windows at ≥28.5 fps per receiver | Worst 10 s | Maximum gap | Combined publisher and recording CPU seconds A / B |
| --- | ---: | ---: | ---: | ---: |
| 9 default | 22 of 35 | 25.9 fps | 185 ms | 23.69 / 23.37 |
| 10 default | 23 of 35 | 25.9 fps | 100 ms | 22.62 / 22.79 |
| 10 x264 | 35 of 35 | 29.9 fps | 43 ms | 43.83 / 43.52 |

The 4K files decoded 12,897, 12,898 and 12,900 frames respectively. Keep software recording optional because its CPU demand nearly doubled. The synthetic writer does not exercise ScreenCaptureKit permissions, real system audio or microphone mixing.

### Refinement

Capture and Stream share a screen access decision. The user chooses whether to open Settings after denial. Voice shows the draft error beside the script. Edit loads a checked 2,103-byte black movie from resources instead of generating a temporary movie for each session. Its two decoded frames were black. Seventeen unused helpers were removed. The measured source total including new safety checks is 64,934 lines, down 3.27% from 67,129. The Mac-only baseline is 64,282. Reaching 15% against all six requires 7,875 further lines of actual simplification.

### Certification

- Two complete runs each passed 793 tests with 41 skips. The final selected Thread Sanitizer run passed 82. Address Sanitizer passed 108 with three skips. Neither emitted a sanitizer report. The two volume tests and a timing fixture were skipped under Address Sanitizer. The sanitizer runs did not start disk authorization.
- Eight isolated AppKit cases passed. The test app completed 86 interruption and reopen cases with 14 forced exits. The other 72 had a median of 121 ms and a maximum of 635 ms. No helper remained. Thirty additional Import exits averaged 107.35 ms without a helper at exit or three seconds later.
- Alternating 36 matched exits per build gave medians of 110.0 and 84.9 ms. Capture rose from 52.6 to 61.8 ms and Wire from 59.9 to 66.8 ms in four samples each. No blanket speedup claim.
- The optimized 3,000 kbps test offered 150 frames to each encoder. Hardware measured 2,739 kbps and decoded 149. Software measured 2,862 and decoded 150. The longer competing-load failure overrides this short result.
- The marked debug app verified a muted synthetic Stream slate, all six Help routes, two 30-label accessibility audits with no missing names, and a successful Capture transfer after reopening. AppKit view caching does not verify AVPlayer playback or spoken feedback. The two-profile transfer tests passed. See the [workflow review](PRODUCT_EXCELLENCE_R15.md#build-10-follow-up).

| Crucible | 9 | 10 local | Remaining evidence |
| --- | ---: | ---: | --- |
| Reliability | 22 | 22 | Quit and drafts improved. Late first frame and real removable media remain open. |
| Performance | 16 | 16 | The default simultaneous recording load fails the window threshold. |
| Workflow | 17 | 17 | Scripted new and returning users. Independent use pending. |
| Regression | 14 | 14 | New run-loop checks, simulated clocks and both sanitizers. |
| Security and integrity | 9 | 9 | Guarded recovery copies. Live permission changes pending. |
| Distribution | 2 | 2 | Verified debug app. Release archive pending. |
| Visual and accessibility | 4 | 4 | Keyboard actions and labels. Spoken review pending. |
| Total | 84 | 84 | Blocked for general release. |

# Shadow Studio · 25 December 2026 · Performance · Marcus Chen

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

## Marcus Chen · Performance verification · Shadow Studio

**83/100, up from 70.** Interactive responsiveness 20/25 (+6 for measured Edit returns), repeated workload 17/20 (+1 for synthetic playback and simultaneous recording), resource limits and cleanup 19/20 (+2 for bounded staging and speech checks), distribution size 10/15 unchanged, reproducible validation 17/20 (+4 for raw usage, packaged probe and boundary fixtures). **VERIFICATION INCOMPLETE.**

- **SS25-09 verified for staged file size.** Sources/StudioKit/FFmpegInstaller.swift:139,189–214 defaults to 512 MiB and checks both declared and actual length. Board logs/ss-suite1:48–62 show all six installer tests passing. Tests/StudioKitTests/FFmpegInstallerTests.swift:74,130–147 checks declared size only. The independent hayes/second/transfer.log adds undeclared-length evidence at 65,537 bytes and one byte over, preserving the prior tool on excess and leaving no staging file.
- **Challenge to Hayes.** Disk checks and cleanup are supported by ss-sre-second:1–8 and hayes/second/space.log. The reserve cannot bound RAM. Engine/videoshadows/media_tools.py:347–398 still loads the whole decoded array, about 230.4 MB per hour before model overhead. ss-verify1:1–2 verifies browser and voice activity detection. The 97.2 s denotes fixture duration (scripts/verify-engine.py:42). Large real-model transcription throughput and peak memory are open.
- **Historical R32 versus candidate.** In scratch/crucible-r32/shadowstudio/probe/probe.8N5RIc and scratch/board25/ss/cs/probe.bbmTKu, log shows whole scripted probes of 51.44 and 52.61 s. edit-return-1.log:3 gives 21 returns each, median 95.554 to 119.924 ms, maximum 102.823 to 157.105 ms. Both medians met the 300 ms target. The usage files contain 53 and 54 main-process samples. Observed peak RSS was 339,280 and 315,536 KiB, mean sampled CPU 39.9% and 35.9%. One run per build with differing load and no child-process totals cannot establish a regression or saving.
- **Hold.** Debug hot-path test duration increased from 25 to 34 ms (ss-baseline:684, ss-suite1:498). These are whole-test timings. Short replay and simultaneous recording passed at ss-suite1:618–620. Moving recording and compositor timing were skipped at 521 and 178. Repeat matched release runs with frame pacing, drops, audio sync, resource recovery, energy and older hardware before certification.

## Independent intake

# 06 · Marcus Chen · Shadow Studio performance · main 6d3c8c9

1. **Executive summary.** Queue pressure and release of buffered data have useful test coverage. The current audio microbenchmark cannot demonstrate continuous video performance. Two browser executables account for most unpacked bytes.
2. **Initial score 70/100.** Fixed rubric for both rounds, with partial credit for implemented controls and historical measurements. Interactive responsiveness 14/25 (historical frames, missing current UI timing), repeated workload 16/20 (hot path tests, endurance skipped), resource limits and cleanup 17/20 (queue cap and release tests, staging gap), distribution size 10/15 (large attributable dependencies), reproducible validation 13/20 (repeatable synthetic checks, missing current integrated run). Domain judgment separate from test coverage.
3. **Areas inspected.** Distribution, engine, live queue and pacing, audio/packet microbenchmarks, sleep and icon caching, FFmpeg staging and progress.
4. **Evidence.** Measured scratch/board25/assets/ss/Shadowstudio-0.1.0-24.zip at 209,257,076 bytes and app at 548,628,829 logical bytes across 1,640 regular files excluding symlinks. Chromium headless shell and Node total 325,308,000 bytes (59.3%). Identity from Info.plist, source equivalence unverified. Sources/StreamShadows/Services/LiveSendQueue.swift:162–225 limits media backlog and drops stale frames. Board logs/ss-baseline:597,609,611,627 record passing release, cap, pacing and keyframe tests. Lines 682–685 show 0.025 s for the entire debug benchmark test. Tests/StreamShadowsTests/PerformanceBenchmarkTests.swift:10–39 asserts positive output only. Line 707 of the log skips moving-source endurance. Historical only, .ai-learning/SESSION_HANDOFF.md:3 reports R31 HTML stripping 197.52 to 45.04 ms and two 150-frame encoder samples without drops. Board logs/ss-verifybase.cmd:1 and ss-verifybase:1–5 show missing wave on a separate R32 engine path. This does not establish a defect in the downloaded archive.
5. **Confirmed deficiency · P3 · dormant installer.** Sources/StudioKit/FFmpegInstaller.swift:171–220,238–245 buffers 64 KiB at a time but uses expected length only for progress and checks integrity after EOF. A local synthetic overlong stream continues filling the staging file until termination or I/O error. No aggregate byte budget. Static finding only. Sources/StreamShadows/ViewModels/StreamViewModel.swift:1282–1324 exposes install and browser download separately. No production call to installFFmpeg(spec:) found, so no current user slowdown established.
6. **Potential concerns.** Per-buffer main actor progress tasks may backlog on fast downloads. Browser payload cost is measured, safe removal and offline tradeoffs are unknown.
7. **Recommended corrections.** Before enabling managed installs, set an explicit size policy, enforce actual bytes and cancel oversize transfers with cleanup. Preserve the previous executable. Retain offline browser capability unless measured alternatives preserve functionality.
8. **Required tests.** Local fixed-length and chunked fixtures below, at and above the byte bound, cancellation, no staging residue and existing-tool preservation. Compare three release runs on the same idle Mac and moving source with identical resolution, codec and duration. Collect launch time, RSS, CPU, frame pacing, drops, audio sync, throughput and post-stop resources. Require no unexpected drops, no sustained memory growth, playable output and no regression against the matched baseline.
9. **Unverified areas.** No app launched in this pass. Current end-to-end capture, editing/export, startup, long sessions, frame consistency, memory, CPU, energy, older hardware and before/after effects remain pending.
10. **Initial recommendation · VERIFICATION INCOMPLETE.** Repeat real-time and packaged-engine checks before approval.

---

## Earlier board record

# Performance review · Shadow Studio

Reviewer 06, Marcus Chen, Performance Engineering Lead. Round 1, 22 December 2026, commit 7e8ded5, build 24.

## 1. Executive summary

**Score: 76/100.** Launch is excellent at 0.16 seconds, idle work is close to zero and memory is bounded where I checked. One P2 needs fixing before release: **switching to Edit freezes the app for about half a second, every time.**

The cause is known. The editor's inspector sliders make macOS calculate a position for every possible step, over 1,200 of them on one page. That work took 84% of the time spent opening Edit. Leaving Edit pays for it too, because the hidden editor is still laid out.

Is the hardware used as efficiently as reasonably possible? In the background, mostly. In the room every transfer returns to, no.

## 2. Criteria and initial score

These criteria are locked for later rounds.

| Criterion | Weight | Score | Why |
|---|---:|---:|---|
| Launch and idle cost | 15 | 14 | Ready in 0.156 to 0.165 s, five launches. The idle Import engine uses 0.02% CPU |
| Main-thread responsiveness | 25 | 14 | PERF-S1. Capture and Voice also take about 0.3 s |
| Media pipeline under load | 20 | 16 | Drops are bounded and most cycles had none, but a loaded run lost 565 frames |
| Memory and long sessions | 10 | 9 | No growth trend found. The replay buffer has a fixed limit |
| Background, network and database work | 10 | 9 | Indexed paged reads, cached feeds, background project saves |
| Download and installed size | 10 | 6 | 616 MB installed and 243 MB to download. PERF-S2 |
| Repeatable performance evidence | 10 | 8 | Good latency and soak tools. Room switching has no limit that fails a build |

Scope note: live-broadcast and real-device parts were left out of the media criterion. Its weight stays on synthetic streaming and recording.

## 3. Areas inspected

Launch, room switching, the editor and its saves, Stream encoding and recording, the replay buffer, the Import engine, Wire storage and feeds, Capture history, Voice library saves and everything in the release bundle.

## 4. Evidence collected

All runs were on one Apple silicon Mac mini with 24 GB, macOS 27.3. Other reviewers were using it, with load averages of 4 to 9.

**Room switching** (`quit-stress.py --scenario latency --times 5`, a project with one clip):

| Room | First visit, ms | Return visit, ms |
|---|---:|---:|
| Edit | 509–591 | 503–535 |
| Capture | 309–380 | 283–337 |
| Voice | 262–300 | 287–352 |
| Stream | 160–200 | 91–126 |
| Import | 100–141 | 75–92 |
| Wire | 34–58 | 26–50 |

**Returning to Edit** (`--scenario editloop:20 --times 2`): median 517 and 567 ms, worst 707 ms.

These figures come from the debug test build, because the release build has no such probe. The profile shows almost all the time inside Apple's frameworks, with app functions barely visible. I therefore expect a similar release result, but have not measured one.

**Other checks**

- Release launch, five times: ready in 0.156 to 0.165 s, and quit in 0.080 to 0.140 s.
- Slider comparison, same ranges, three runs: 28 to 38 ms with steps, 5 to 14 ms without.
- Import engine idle, three 20-second runs: 0.01 to 0.02% CPU and 18 to 39 MiB.
- Existing mixed-media soak log: 229 cycles, 565 dropped frames, 199 cycles with none.
- Voice library save, equivalent data: 5 ms for 1,000 clips and 22 to 24 ms for 5,000.
- Release bundle: every large file measured, and the suspect library tested by removing it from a copy.

## 5. Confirmed deficiencies

| ID | Severity | Defect |
|---|---|---|
| PERF-S1 | P2 | Opening Edit blocks the main thread for about 0.5 s on every visit |
| PERF-S2 | P3 | The bundle ships a 35 MB library that nothing uses |

### PERF-S1 · Half-second freeze when opening Edit

- **Category:** Main-thread responsiveness.
- **Place:** `Sources/ClipShadows/InspectorPane.swift:390-393`, with the step defaulting to 0.01 at lines 373 and 376. `Sources/Shadowstudio/StudioSurface.swift:48-53` keeps the hidden editor in the layout.
- **Reproduce:** Build the debug test app and run the two scenarios above.
- **Expected:** A room already in memory appears within about 100 ms.
- **Actual:** About 500 to 590 ms, no faster on return. Clicks and keys wait.
- **Evidence:** Of 1,988 profile samples opening Edit, 1,677 (84%) were in AppKit rebuilding slider tick marks. Of 902 samples switching from Edit to Wire, 679 (75%) were the same work.
- **Impact:** Edit is where every transfer lands, so people meet this pause many times in a session.
- **Root cause:** Giving a macOS slider a `step` creates one tick mark per step. The Clip page alone has 1,231. macOS rebuilds them all whenever the editor's appearance changes, which happens on every switch in or out.
- **Refutation attempted:** I suspected the debug build, but app code barely appears in the profile. I also tested the sliders alone. Removing steps cut their cost by half to four fifths, but saved only about 15 to 30 ms per change. The app rebuilds them under heavier conditions, so the full gain must be measured in the app.
- **Smallest correction:** Remove `step: step` from this slider. Its setter already rounds to the step. Check that arrow keys and VoiceOver adjustments still move by a sensible amount, and add an explicit adjustment if not.
- **Regression test:** Run `editloop:20` and fail above an agreed limit. I suggest a 150 ms median. Add a test for the arrow-key and accessibility step.

### PERF-S2 · Unused 35 MB library in the bundle

- **Category and place:** Installed size. `Engine/packaging/engine.spec`, in the `needed()` filter.
- **Reproduce:** Look for `libonnxruntime.1.32.0.dylib` in the bundled engine.
- **Expected:** Only files the engine loads are shipped.
- **Actual:** The file is 35.1 MB, or 9.6 MB compressed. The Python module that does the work does not link to it, and no other bundled file mentions it. Speech detection ran correctly on a copy with it removed.
- **Impact:** Extra download and disk use for every customer, about 4% of the download.
- **Root cause:** The packaging step collects everything in the package.
- **Smallest correction:** Exclude that file in `needed()`.
- **Regression test:** The packaged-engine check fails if the file is present, and speech detection still runs.

## 6. Concerns needing verification

- **Dropped frames in long mixed sessions.** This is the known item and my top concern. 342 of the 565 drops fell in three of 229 cycles, with no upward trend. Other heavy tests ran at the same time, and the test uses software encoding. That suggests load rather than a leak, but I have not proved it. The app drops the oldest waiting frame by design.
- **Capture and Voice take about 0.3 s to open.** I measured the delay but did not profile the cause. Leaving Edit for Capture includes some PERF-S1 work, so measure both again after that fix.

## 7. Preferences and P4 enhancements

- Strip local symbols from the main program and keep a separate symbol file for crash reports. It would shrink from 40.9 to 14.5 MB, or 3.3 MB compressed.
- Leave out the browser package's small unused extras, a 3 MB video tool and a 4 MB viewer, if a test confirms they are unused.
- Considered and rejected:
  - Changing the Import engine's half-second check. It costs 0.02% CPU.
  - Moving Voice library saves off the main thread. They take 5 ms at 1,000 clips.

## 8. Required tests

1. Room-switch timing after PERF-S1, for all six rooms, at least five launches.
2. The mixed-media soak repeated with nothing else running, with load recorded per cycle.
3. Speech detection from a package without the unused library.

## 9. Unverified areas

- Room switching in a release build.
- Battery use and hardware-encoder behaviour over long sessions.
- Edit with hundreds of clips, and Wire with a very large library.
- The separate release packaging scripts, which are not in this repository.

Out of scope: microphones and cameras, live broadcasts, paid providers and accounts, a clean second Mac, older Macs, drive removal, power loss, spoken VoiceOver review and first-time users.

## 10. Initial release recommendation

**Reject this round.** PERF-S1 is an open P2 in the app's central room. The code change is small, but it must be measured in the app and checked for keyboard and VoiceOver use. PERF-S2 is a one-line exclusion.

## Round 2

**Score: 93/100**, up from 76. The half-second freeze when opening Edit is fixed, and I measured it on the packaged test app. The merged branch at 41acb81 was used throughout.

### How I measured

I ran the Round 1 test app and the new one in turn, so both met the same conditions. Both are debug test builds with separate, empty data folders. Other reviewers were using the Mac. Load averages were 8 to 16, against 4 to 9 in Round 1, so compare the two columns below and not the Round 1 table.

| Measurement | Round 1 app | New app |
|---|---:|---:|
| Edit, first visit, median of 5 | 694 ms | 147 ms |
| Edit, return visit, median of 5 | 610 ms | 139 ms |
| Repeated returns to Edit, medians of three loops | 540–554 ms | 89–100 ms |
| Repeated returns to Edit, worst | 599 ms | 142 ms |
| Capture, first and return | 452 and 358 ms | 176 and 168 ms |
| Voice, first and return | 300 and 417 ms | 76 and 129 ms |
| Import, first and return | 140 and 114 ms | 133 and 113 ms |
| Wire, first and return | 53 and 51 ms | 62 and 41 ms |
| **Stream, first and return** | **218 and 149 ms** | **271 and 168 ms** |
| Start to usable in Edit, median of 9 | 1,795 ms | 789 ms |
| Idle in Edit, 28 s, two runs | 0.04% CPU | 0.04% CPU |
| Memory footprint, idle in Edit | 94 MB | 86–91 MB |
| Installed test app, on disk | 652,180 KB | 615,460 KB |
| Same app compressed | 247.9 MB | 234.9 MB |

**New audio mixer.** The latency recovery costs 0.31 to 0.35 µs per 20 ms block when idle and 5.9 to 7.1 µs while recovering, at a load near 16. That is under 0.04% of the time available. After one delivery 200 ms late, the delay was down to 80 ms after 20 s and 60 ms after 60 s.

**Mixed-media soak.** 23 cycles over 25 minutes, all on this Mac, at an average load of 13. It lost 38 of about 38,000 pictures (0.1%), and 11 cycles lost none. The worst cycle lost 10. Memory showed no upward trend.

### Score by criterion

| Criterion | Weight | Round 1 | Round 2 | Why |
|---|---:|---:|---:|---|
| Launch and idle cost | 15 | 14 | 15 | Starts faster in the paired test, and idle CPU is 0.04%. No defect found |
| Main-thread responsiveness | 25 | 14 | 23 | PERF-S1 fixed. Capture and Voice are much faster too |
| Media pipeline under load | 20 | 16 | 18 | Audio delay now recovers. Drops were small at a high load |
| Memory and long sessions | 10 | 9 | 10 | No growth in the soak, and a slightly smaller footprint |
| Background, network and database work | 10 | 9 | 9 | Exports no longer count sleep as a stall. Captions still do |
| Download and installed size | 10 | 6 | 9 | PERF-S2 fixed |
| Repeatable performance evidence | 10 | 8 | 9 | A test now fails if slider tick marks return |
| **Total** | **100** | **76** | **93** | |

### Remaining deductions

| Points | Reason |
|---:|---|
| 1 | Stream's first visit takes 271 ms and is about 50 ms slower than before. The ranges do not overlap (200–256 against 263–372). I have not found the cause |
| 1 | Returning to Capture takes 168 ms, above the 150 ms limit I suggested |
| 1 | When a microphone's clock runs slow, short dropouts remain. A simulated hour gave 9 silent blocks of 20 ms at 50 parts per million slow, and 36 at 200. This is older than the fix |
| 1 | The dropped-picture concern is smaller but not closed. Drops did not follow load from cycle to cycle, and no quiet run was possible |
| 1 | PERF-S3, below |
| 1 | The test app is still about 600 MB installed. This is a judgement on size. I know of no other sizeable file confirmed unused |
| 1 | No build fails when room switching becomes slow. The tick-mark test covers only the known cause |

### Closed from Round 1

PERF-S1 and PERF-S2. The library is gone from the package, and speech detection passed in the packaged engine. The slider's arrow-key and VoiceOver step tests passed.

### New defects

- **PERF-S3, P3, by trace: sleep can end automatic captions.** `Sources/ClipShadows/SmartAutoTools.swift:98` allows 120 seconds on a clock that counts sleep. If the Mac sleeps that long during transcription, Edit can say "Transcription timed out. Try a shorter clip." No saved work is lost. Use the awake clock that exports now use.
- **PERF-S4, P3, measured: some small Capture text is still too faint.** "(Preview)" beside Video (`CapturePopover.swift:307`) and the Capture settings captions measure 3.95:1 in light mode, below 4.5:1. Use the ink from SS-030. No points here, because it is outside this area.

### What closes the gap to 95

Any two of these would do it:

1. Use the awake clock for automatic captions (PERF-S3).
2. Add a room-switch limit that fails a build. A 150 ms median for returning to Edit is met today.
3. Find and remove Stream's extra 50 ms.
4. Repeat the soak on a quiet Mac and show close to no drops.

### Limits

Room switching and launch in a new release build are still unmeasured, and so is real sleep. All timings come from one busy Mac.

Out of scope: microphones and cameras, live broadcasts, paid providers and accounts, a clean second Mac, older Macs, drive removal, power loss, spoken VoiceOver review and first-time users.

### Recommendation

**Approve on performance.** No P1 or P2 performance defect remains. Fix PERF-S3 and add the room-switch limit before release if time allows.

## Round 3

**Score: 96/100**, up from 93. I checked e4dfff0 against 41acb81. The speed check works, sleep no longer ends captions, and I withdraw one Round 2 deduction that came from an unrecorded setting.

### Timings were not possible

Load averages ranged from about 50 to over 700 because of other projects on this Mac. My limits were 20 for paired timings and 6 for a soak, so I took neither. Launch, idle, memory, room switching and the soak keep their Round 2 numbers. I read the changes that could affect them and found no new repeated or heavy work. Checking for another copy's changes adds almost nothing to a normal Voice save.

### What I checked now

- **Speed check for returning to Edit.** I ran it on both apps in copies of the folder the real probe leaves behind. The Round 1 app failed twice, at 872 and 903 ms. The current app passed at 225 ms. The load was between 180 and 312, so these show that the check works and are not performance results. It still told the two apps apart when each was told that the Mac is Dark.
- **Captions and sleep.** I compiled the product's own wait against a clock that stops during sleep. Time asleep no longer counts, and cancelling still works. No real sleep was run.
- **Size.** The test app is 609,796 KB installed and 233.8 MB compressed. In Round 2 it was 615,460 KB and 234.9 MB.

### Correction to Round 2: Stream's first visit

I reported that Stream had become about 50 ms slower. I did not record that all test launches share one preferences file, or how Voice was set there. My Voice times fit Voice set to Dark. I recalculated the engineer's raw records, with six launches per case:

| Median, Round 1 app against 41acb81 | Voice on System, the default | Voice on Dark |
|---|---:|---:|
| Stream, first visit | 161 and 162 ms | 172 and 214 ms |
| Stream, return | 96 and 91 ms | 106 and 133 ms |
| Voice, first visit | 11 and 11 ms | 263 and 46 ms |
| Main-thread CPU over Stream's whole first visit | 231 and 225 ms | 529 and 283 ms |

There is no slowdown at the default setting. With Voice on Dark, Stream is about 40 ms slower but Voice is about 215 ms faster, and the total work is lower. The cause is not proven. I withdraw the point. The Voice improvement in my Round 2 table also applies only to Voice on Dark.

### Score by criterion

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Why it changed |
|---|---:|---:|---:|---:|---|
| Launch and idle cost | 15 | 14 | 15 | 15 | Not measured again |
| Main-thread responsiveness | 25 | 14 | 23 | 24 | Stream deduction withdrawn |
| Media pipeline under load | 20 | 16 | 18 | 18 | Not measured again |
| Memory and long sessions | 10 | 9 | 10 | 10 | Not measured again |
| Background, network and database work | 10 | 9 | 9 | 10 | PERF-S3 fixed |
| Download and installed size | 10 | 6 | 9 | 9 | Slightly smaller |
| Repeatable performance evidence | 10 | 8 | 9 | 10 | The packaged probe now fails on the Round 1 freeze |
| **Total** | **100** | **76** | **93** | **96** | |

### Remaining deductions

| Points | Reason |
|---:|---|
| 1 | Returning to Capture took 168 ms in my Round 2 run. The engineer's records show 105 to 109 ms for the same version. I keep the point until I can repeat it on a quieter Mac |
| 1 | Short dropouts remain when a microphone's clock runs slow |
| 1 | Dropped pictures in long mixed sessions have not been tested on a quiet Mac |
| 1 | The test app is still about 600 MB installed. This is a judgement on size, not a defect |

### New defects

None.

### Limits of the speed check

- It allows 300 ms, so a slowdown from about 100 to 299 ms passes.
- It times Edit only, when someone runs the packaged probe. Hosted checks do not run the probe.
- At a load of 163, the current app reached 250 ms. Repeat a failure on a very busy Mac before acting on it.

### Still unmeasured

Room switching and launch in a new release build, real sleep, and a soak on a quiet Mac.

Out of scope: microphones and cameras, live broadcasts, paid providers and accounts, a clean second Mac, older Macs, drive removal, power loss, spoken VoiceOver review and first-time users.

### Recommendation

**Approve on performance.** No P1 or P2 performance defect is open, and PERF-S1 to PERF-S3 are fixed. Before release, run the probe once on the release candidate while the Mac is quiet.

## Round 4

**Score: 94/100**, down from 96. I checked 0ac90d2 against e4dfff0. My five assigned corrections do what they promised. One of them, the address redaction, brought in a new P2: a web page with a made-up title can stop Import from answering, and the stop comes back every time the library list is read.

### Results

| ID | Result | Evidence |
|---|---|---|
| SS-095 | VERIFIED | The same hostile feed, in optimised copies of the feed parser: 54.5 s of processor time before, 1.7 to 2.2 s now, when it is refused. The slow case ran once, the new one three times. The worst feed I made that stays within the limit takes 0.20 to 0.33 s. An ordinary 500-story feed takes about 0.02 s in both. The project's test passed |
| SS-023 | VERIFIED for the leak | Addresses without `https://` are cut to their host. "and/or", "H.264/AAC" and "50/100" stay. The new patterns are slow on some long input: PERF-S5 |
| SS-088 | VERIFIED for the leak | The same fault and correction as SS-023, reported twice |
| SS-089 | VERIFIED | One refused link no longer ends the page. 20,000 refused links took 0.06 s for one site, with one message, and 0.34 s for 20,000 different sites |
| SS-093 | VERIFIED | The pause adds no polling to the app's engine: 0.012 to 0.017% CPU and about 2 wake-ups a second, paused or not, as before. An automatic start is refused while paused. The background queue now reads the pause once a second, but only while it is downloading (read, not run). The project's pause tests passed |

### New defect

**PERF-S5, P2: a long page title can stop Import from answering. Caused by the correction of SS-023 and SS-088.**

- **Place:** `Engine/videoshadows/runtime.py`, `_NAME` (line 120), used by `_SHOWN_NAME` in `redact()`. `redact()` shortens its result to 4,000 characters only after the work is done. In reports, `_NAMED_HOST` has the same weakness.
- **What happens:** The part of the pattern before the colon has no length limit and can start again at every "@". The time grows with the square of the length. The engine does this work while it holds Python's global lock, so every other request waits.
- **Reproduction:** I served a page from this Mac with a video and a title made only of "@", then used the real engine to inspect it, add the video and list the queue.

| Title | Version | Inspect | Slowest reply meanwhile | Each reading of the list |
|---|---|---:|---:|---:|
| 64,000 characters | e4dfff0 | 1.7 s | under 0.01 s | under 0.01 s |
| 64,000 characters | 0ac90d2 | 8.1 s | 6.4 s | 7.1 and 7.3 s |
| 270,000 characters | 0ac90d2 | 124.5 s | 122.9 s | 98.0 and 98.2 s |

- **Impact:** The title is saved in the library, so the wait returns with every refresh and after a restart. The app gives up after 120 seconds. By calculation, a title somewhat longer than 300,000 characters would keep the queue and library lists from loading at all, so the item could not be removed in the app. No file is lost.
- **Limits:** Only a page made for this purpose does it, and someone must add its video. Ordinary text is not affected: 1,000 usual strings take 6 to 9 ms in both versions.
- **In reports:** 4,000 characters of "é。" take about 0.1 s and 32,000 take 6.6 s. Before the change it was about 5 ms at most.
- **Smallest correction:** Limit each open part of the new patterns. With `{1,300}` in place of `+` in `_NAME`, 16,000 "@" took 20 ms instead of 420 to 590 ms, and the time grew in step with the length. Do the same for the host name parts. I measured the time only, so run the redaction tests again.
- **Regression test:** Clean 64,000 characters of "@", "-.", "é。" and "1" through both functions, and compare with half that length.

### Score by criterion

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Why it changed |
|---|---:|---:|---:|---:|---:|---|
| Launch and idle cost | 15 | 14 | 15 | 15 | 15 | Engine idle cost measured again, no change |
| Main-thread responsiveness | 25 | 14 | 23 | 24 | 24 | Return to Edit: 95 ms in the complete check |
| Media pipeline under load | 20 | 16 | 18 | 18 | 18 | No new long measurement |
| Memory and long sessions | 10 | 9 | 10 | 10 | 10 | Not measured again |
| Background, network and database work | 10 | 9 | 9 | 10 | 8 | PERF-S5 |
| Download and installed size | 10 | 6 | 9 | 9 | 9 | 610,032 KB installed |
| Repeatable performance evidence | 10 | 8 | 9 | 10 | 10 | The Edit check ran in the complete check |
| **Total** | **100** | **76** | **93** | **96** | **94** | |

### Remaining deductions

| Points | Reason |
|---:|---|
| 2 | PERF-S5 |
| 1 | Returning to Capture took 168 ms in my Round 2 run. It has not been timed again under the same conditions |
| 1 | Short dropouts remain when a microphone's clock runs slow |
| 1 | Dropped pictures in long mixed sessions have not been tested on a quiet Mac |
| 1 | The test app is still about 600 MB installed. This is a judgement on size |

None of these points depends on a decision by the owner.

### Not checked

Room switching other than the return to Edit, launch time, the app's memory, a long mixed-media soak, a new release build's speed, the background queue's one-second check in a real run, the app's own window during PERF-S5, and real sleep. The result of GitHub's run for this commit was not known. The Mac's load was between 6 and 9.

### Recommendation

**Do not approve yet.** Correct PERF-S5 first. It is a small change, and it returns this score to 96. Nothing else in this area blocks a release.

## After Round 4

**Score: 96/100**, up from 94. I checked 3885cc6 against 0ac90d2. PERF-S5 is fixed, which returns the two points I took for it. The same correction can show a password in a support report that used to be hidden, so **SS-116 should not be merged as it is**.

### Results

| ID | Result | Evidence |
|---|---|---|
| SS-116, speed (PERF-S5) | VERIFIED | A page title of 64,000 "@" held up the real engine's replies for 7.1 s before and 0.001 s now. Reading the list took 6.3 to 6.9 s before and under 0.001 s now. At 270,000 characters, cleaning takes 0.013 s of processor time |
| SS-116, redaction | REOPENED | PERF-S6 |
| SS-117 | VERIFIED | In a real background download, resuming while it was still stopping cancelled the item in 6 of 6 cases before. Now it waits in 6 of 6. The correction adds no polling |

The engine's 194 tests passed. The Mac's load was between 7 and 14 during the timings, so I used processor time wherever the table does not name a wait.

### New defect

**PERF-S6, P3: a support report can show a name and password that used to be hidden. Caused by SS-116.**

- **Input:** `{"address":"media.example/a;t:1","next":"demo%3ASECRETxyz%40media.example%2Fb"}`
- **Expected, and the result before:** both addresses end in `[redacted]` and the name is gone.
- **Actual:** the second address shows `demo:SECRETxyz@media.example/[redacted]`.
- **Cause:** all possible addresses are now found before any is cleaned. One that begins inside the first address runs over the second. It is skipped, and the rest is not searched again.
- **Impact:** rare. It needs compact JSON with two addresses without `https://`, and an escaped name and password in the second. By reading the source, the app shows the report before it is saved.
- **Correction:** search again from the end of the last address. A trial in memory hid both of my examples, gave the old result for 400,000 random texts and stayed fast.
- **Points:** none here, because privacy is outside this area. It should still be corrected before the merge.

**A new slow case, not a separate defect:** "[:]/" repeated 16,000 times, with a letter at the end, takes 1.5 s in a report instead of 0.004 s. The app limits a report's size, so the worst full report of this kind takes 2.1 s. The slowest I tried before the correction took 9.4 s. It has the same cause, and the same trial correction removed it.

### Score by criterion

| Criterion | Weight | Round 4 | Now | Why it changed |
|---|---:|---:|---:|---|
| Launch and idle cost | 15 | 15 | 15 | Not measured again |
| Main-thread responsiveness | 25 | 24 | 24 | Not measured again |
| Media pipeline under load | 20 | 18 | 18 | Not measured again |
| Memory and long sessions | 10 | 10 | 10 | Not measured again |
| Background, network and database work | 10 | 8 | 10 | PERF-S5 fixed |
| Download and installed size | 10 | 9 | 9 | Not measured again |
| Repeatable performance evidence | 10 | 10 | 10 | A test now checks that cleaning time grows with length |
| **Total** | **100** | **94** | **96** | |

### Remaining deductions

| Points | Reason |
|---:|---|
| 1 | Returning to Capture took 168 ms in my Round 2 run. It has not been timed again under the same conditions |
| 1 | Short dropouts remain when a microphone's clock runs slow |
| 1 | Dropped pictures in long mixed sessions have not been tested on a quiet Mac |
| 1 | The test app is still about 600 MB installed. This is a judgement on size |

### Not checked

The app was not opened: this round covers its engine and its background download process. Launch, main-thread, media, memory and size scores carry over from Round 4.

Out of scope, by the owner's decision: real microphones and cameras, live broadcasts, paid accounts, other Macs, power loss, and tests with people.

### Recommendation

**Approve on performance, once PERF-S6 is corrected.** After that change, run the redaction and time tests again with the two inputs above.

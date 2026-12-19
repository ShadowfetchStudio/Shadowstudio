# Shadow Studio 0.1.0 · build 15 · December 19, 2026

The [build 14 record](CRUCIBLE_2026-12-19_R18.md) remains the baseline. This follow-up compares 75e8e61 with 49adcb2 on an M6 Mac mini with 24 GB running macOS 27.3. The [product scorecard](R18-ProductExcellence.md) covers fresh and returning projects. All media and projects were test fixtures.

## 1 · Destruction

- **Medium, Save and retry.** Both could wait for serialization and file replacement on the main actor. A regression test routed through the old synchronous command failed the pending state and completion checks.
- **Medium, timeline.** Transport, menu and viewer repeatedly walked the same project for duration and a possible split. Fixed-count probes showed a measurable cost even without decoding.
- **Medium, measurement.** A 30-seek trial asserted the wrong final playhead. The test now checks the actual last request. A cached test runner had sanitizer dependencies. Rebuild before comparing. The first packaged Voice recovery probe checked the index while it was still opening. It now waits up to ten seconds for a terminal result and still requires failure, repair and successful retry.
- **Residual, loaded interaction.** The worst forced layout took nearly one second. Do not extrapolate command latency to smooth playback.

## 2 · Reconstruction

Save submits immediately to the existing serial autosave queue. The command reports success only for a completed current generation. The next edit can supersede it. Switching projects and quitting still drain outstanding writes and retain revision checks. Interactive commands share a duration cache per project revision and a split result for the current frame and selection. Project changes invalidate both, including Undo. See `manualSaveQueuesAndFlushKeepsNewestEdit` in AutosaveTests and `timelineQueriesFollowMutationAndUndo` in StudioTests. A future change should again exercise rapid edits, pointer failure, conflicting writers, Undo and reopen before changing queue ownership.

## 3 · Acceleration

Debug milliseconds on a shared machine. The short runs had different competing workloads. The burst test measures a synchronous persistence path and the command test measures submission. A shorter command does not guarantee earlier durability.

| Probe | Build 14 | Build 15 |
| --- | ---: | ---: |
| Manual Save return, single observation | 2.544 | 0.077 |
| 120 seeks × 10 queries, 1,000 clips, total | 535.075 | 20.815 |
| Autosave with debounce, 1,000 cuts and 1,000 idle assets, median of 3 | 467 | 453 |
| Median peak main actor gap during those saves | 6.70 | 6.91 |
| 180 clips, 36 forced seeks, median / max | 340 / 612 | 86 / 127 |
| 1,000 clips, 36 forced seeks, median / max | 279 / 521 | 106 / 987 |
| 20 s burst, cycles / exports | 57 / 6 | 201 / 21 |
| Burst save median / p95 | 29.50 / 230.43 | 6.38 / 8.72 |

The 183 s candidate run passed 646 cycles including 65 exports. Save median / p95 / max was 6.67 / 41.11 / 346.29 ms. Total cycle p95 was 1,008 ms and max 3,684 ms. Seven late worker RSS samples ranged from 34 to 40 MiB over 18 seconds, insufficient to infer a growth rate. Repeat with CS_LAYOUT_PROBE=1, CS_LAYOUT_COUNTS=180,1000 and CS_LAYOUT_SEEKS=36. Set CS_STRESS_BURST=1, CS_SOAK_SECONDS=180 and CS_SOAK_LOG to a disposable CSV for sustainedEditing. Use an isolated CS_TEST_ROOT. Compare idle-host distributions and capture frame presentation timestamps next.

## 4 · Refinement

The packaged debug probe finished in 66.67 s. Six room shortcuts and six room accessibility actions worked. Compact and wide checks found no missing room buttons, unnamed buttons or clipped controls. Both Edit samples exposed 31 required labels. The compact light view kept track labels and audio controls visible. In wide dark mode the selection outline and purple room indicator stayed distinct. The black viewer in synthetic stills provides no playback evidence. Voice index recovery, muted Stream preview, Capture transfer and reopen, inspector restoration and six Help entries ran in isolation.

## 5 · Certification

The sampled UI process peaked at 271 MiB RSS and 98.1% CPU in the active synthetic probe. This includes room setup and snapshots. The focused Edit package compiled the production editor sources with StudioKit and its tests. Address Sanitizer and Thread Sanitizer each passed 11 tests with no reported findings. These checks exclude third-party engines and other rooms. The AppKit quit fixture exercised eight termination paths. The promotion fixture passed 1,000 atomic swaps and rejected wrong identities, invalid executables and symlinks.

The changed code uses existing project storage and updates no network endpoint, Keychain entry, on-disk schema or permission. The app entitlements dictionary is empty. The bundled import engine retains its separate signing rules. The build reused the R18 packaged engine. No private media, raw audio, signing material or machine-local logs belong in the source repository. Preserve isolated fixture homes when repeating checks. SwiftPM reported stale build paths when the same intermediate directory was reached through a symlink. Use a single canonical path throughout the next pass.

### Repeated use

All ten scripted handoffs passed. In the returning sample Voice and Import took longer to transfer. Measure both preparation and transfer again on an idle machine before claiming a broad speedup. Each fresh trial includes an invalid first attempt and recovery. Room latency used three isolated debug launches and one forced draw per room per visit. Median milliseconds in order of first visit / repeat were Capture 374 / 290, Import 306 / 210, Wire 105 / 97, Voice 112 / 272, Stream 404 / 297 and Edit 311 / 350. The Voice and Edit returns warrant profiling. These are main-thread draw timings with synthetic sources.

The stress fixture checks undo, flush, reopen, composition duration, audio ranges, export duration and bounded project files. It does not simulate several hours of user editing, a disconnecting physical drive, permission revocation or a real streaming destination.

The packaged build passed one round of scripts/quit-stress.py with an eight-second transfer source. All 32 interruptions and relaunch checks passed, including forced kills. Ordinary exits took 276 ms median and 843 ms maximum across 25 observations. Four completed transfers matched SHA-256. No unexpected helper or orphan remained.

### Engineering review

| Category | Cap | Build 14 | Build 15 | Basis |
| --- | ---: | ---: | ---: | --- |
| Workflow and usability | 20 | 17 | 19 | Immediate command submission, ten handoffs and recovery |
| Reliability | 20 | 18 | 19 | Save queue, interruption and relaunch cases |
| Performance | 15 | 11 | 13 | Query reuse and median latency gains, visible long tail |
| Engineering | 15 | 13 | 14 | Focused sanitizer coverage and deterministic state tests |
| Visual quality | 15 | 14 | 14 | Both widths, six rooms, synthetic inputs |
| Usefulness | 10 | 9 | 9 | One edit accepts five sources with no app switch |
| Accessibility | 5 | 4 | 4 | Keyboard and accessible names |
| **Total** | **100** | **86** | **92** | Engineering judgment |

## Return to reconstruction · build 16

**High, stalled export.** Build 15 passed [hosted checks](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/50505089278) and its notarized ZIP opened with a disposable home. The local combined run then stopped advancing. A process sample showed the export queue inside AVAssetReaderOutput.copyNextSampleBuffer. A separate unbuffered run located the stall in stalledReaderEndsByWatchdogOrCancel using deliberately withheld captions. Last lines in buffered output had incorrectly suggested the silent stereo test. Use NSUnbufferedIO=YES for reproductions.

The watchdog ran, saw four held compositor requests and returned from cancelReading. The pending read could still wait indefinitely. Finishing held frames with a cancellation error improved the first run but failed a repeat. Build 16 (2d20547) gives the serial reader and cancellation handler one shared continuation protected by a lock. Exactly one takes it. A stopped read cannot start the next request. The exporter checks for a timeout or cancellation before finishing a writer input. The output stays retained until the underlying system call returns. A stuck OS worker remains a resource risk. Monitor thread counts under prolonged fault injection.

Five consecutive isolated runs passed both timeout and manual cancellation, including cleanup of the staging folder. These use the existing 20 second bound. Each run also passed the Capture blank-window test. The older Capture fixture failed twice after delivering 30 fps video at 200 callbacks per second. Build 16 preserves the sequence and heartbeat assertions while pacing those callbacks at the intended rate. The Stream library comparison exceeded the 2.2% and 13% drift thresholds once, then passed unchanged in isolation. The snapshot now waits for four rows and still compares the original image using the same thresholds. The initial Import run lacked the Python environment. All 32 checks passed after setting STUDIO_PYTHON to the workspace VideoShadows environment. Keep that variable distinct from VIDEOSHADOWS_ENGINE used by room handoffs. Updated count from scripts/measure.py is 65,333 production lines.

### Build 16 verification

- Both sanitizers passed 14 focused tests each. The 38-suite editor run reported 210 tests with 16 opt-in skips. The held export cases took 3.09 seconds together in this run.
- The six-room interface probe completed in 56.19 seconds. Another 32 quit scenarios passed, including forced termination. The 25 regular exits took 515 ms median and 1,533 ms maximum. Four transferred files matched their hashes.
- The same ten handoffs passed again with the signed-version source and isolated debug test products. Every returning transfer took longer than the build 14 observation while the host ran concurrent workloads. The product table uses this later sample. The timing variation prevents attribution of end-to-end gains to this change.
- **Live VoiceOver.** The operator heard the clip, its position in the results and timing in the Alpine Light sample after searching for “valley” and pressing Down. The accessibility tree identified result 2 of 2, Blue Valley, 00:00:04:00, duration 4 seconds. The operator check used the build 15 debug sample. Build 16 leaves the search and speech code unchanged. Remote input alone routed speech outside the editor, so the remote audio is excluded from the result. VoiceOver was verified off again. No claim of a complete spoken audit of all controls or every room.
- **Clean user.** The extracted build 15 sample went from an empty project to four clips and three captions using Try a Sample. Search, Down and Return moved to the four-second mark. Right, M and Command-S produced a saved marker at 00:00:04:01. The smoke test suppressed onboarding and used a disposable home on this Mac. A separate machine, earlier macOS versions, live permission revocation, a human five-job study and full-day editing remain unverified.

### Release and sustained workloads

Five optimized checks passed. Command submission was 0.113 ms and the repeated query workload took 1.275 ms. Forced layouts over 36 seeks took 34.15 ms median and 58.91 ms maximum at 180 clips, then 50.59 ms median and 75.29 ms maximum at 1,000 clips. These are separate from the debug comparison. The larger layout still exceeds a 60 Hz frame budget. Instrument SwiftUI invalidations and measure decoded playback before grading scrubbing as consistently smooth.

The second sustained run used the final editor code. In 301 seconds, 841 cycles and 85 exports passed. Save median / p95 / maximum was 8.19 / 59.99 / 1,202.80 ms. Cycle p95 was 1,361 ms. The worker used 41.08 CPU seconds after 303 seconds elapsed. The 72 RSS samples peaked at 85.6 MiB. Consecutive groups of 12 samples had medians of 48.2, 35.9, 35.7, 35.3, 35.3 and 35.5 MiB. No sustained rise appeared in that window. Peak contention exceeded a one-minute load average of 200. Retest on a quiet machine.

The release encoder script passed both low-motion checks at a 3,000 kbps target. VideoToolbox delivered 3,311 kbps, 144 decoded from 150 offered and six drops. Software x264 delivered 2,862 kbps and 150 of 150 with zero drops.

A subsequent Capture gap check in a preliminary combined run also failed at accelerated delivery. One of three isolated retries failed. Applying the 30 fps pacing to the shared callback helper preserved the assertions across all recording cases. Three isolated runs of 25 tests each passed. This final change affects only the fixture.

### Streaming and repeatability

The combined build 16 run reported 413 passed, 20 skipped and two failed XCTest cases. Swift Testing reported 419 tests across its targets with 21 skips. A software publisher restart missed the expected audio marker and a transient two-destination disconnect hit a mux error. Both passed in an earlier run, failed the first isolated pair and passed the next two pairs. No public destination was used. A late audio sample under load is a hypothesis. The logs do not establish a cause. Keep these failures visible. Capture audio and video timestamps around reconnect in the next isolated loopback run. Avoid treating a green hosted run as proof against intermittent local failures.

## Certification decision

**Blocked for public release.** The local developer preview is scoped to this Mac. A repeated package run also saw the hardware encoder fail to mux when audio overtook initial video. This had passed in the preceding run. All three intermittent Stream cases exercise behavior that matters during live use. Reproduce with an isolated local receiver, timestamp every audio and video enqueue and delivery, and verify output by decoding both tracks. Require repeated clean startup and recovery before promoting this preview. Do not dismiss the failures because other workloads were active.

| Crucible category | Cap | Build 14 | Build 16 | Judgment |
| --- | ---: | ---: | ---: | --- |
| Reliability and stability | 25 | 24 | 23 | Cancellation and recovery improved, intermittent live publishing failures remain |
| Performance and efficiency | 20 | 18 | 17 | Measured command gains, missed frame budgets and high tail latency |
| Workflow and usability | 20 | 18 | 19 | Saved marker, five persisted room workflows and immediate Save |
| Testing and regression protection | 15 | 14 | 14 | Repeated fault injection, two sanitizers, combined runs remain inconsistent |
| Security and data integrity | 10 | 9 | 9 | Conflict and transfer checks passed, physical media loss untested |
| Distribution readiness | 5 | 3 | 5 | Signed arm64 preview, stapled ticket, verified archive and local installation |
| Visual quality and accessibility | 5 | 4 | 4 | Spoken search and room checks, full spoken navigation and motion review incomplete |
| **Total** | **100** | **90** | **91** | Release gates override the number |

The product score is **85 → 91**, engineering **86 → 92** and Crucible **90 → 91**. The three measures are separate judgments. The target above 95 remains open. Feature count has no weight.

### Scale and installation evidence

The optimized large-project test generated a 2 h 46 min 40 s timeline with 6,666 clips, 2,500 captions and 500 markers. Create and save took 104 ms and reopen took 63 ms. Across 60 operations model edits took 0.48 ms median, Undo 0.09 ms and Redo 0.04 ms. Seven queries on 9,666 rows took 4.33 ms median. The test decoded all 30 expected frames of a tail excerpt, confirmed a sound track, refused an offline export, then relinked 5,000 shots, exported and reopened successfully. The separate fiveCoreJobs test passed. Starting, marking, finding, refining and exporting required 3 / 4 / 3 / 5 / 9 modeled actions for new projects and 0 / 4 / 3 / 5 / 7 for returning projects. Rendering took 798 and 781 ms respectively.

The signed executable is from [2d20547](https://github.com/ShadowfetchStudio/Shadowstudio/commit/2d205472d49560fa93ba3e13d8138c87dcf82263). The subsequent test-only change is 294a457. Apple notarized the hardened runtime bundle with 145 verified nested code files. The private archive is Shadowstudio-0.1.0-16.zip, SHA-256 `10d46573d9149b96b4772ea9b9ffb84c3998c2a6c684fa6a9a3c7536874ba50a`. After extraction the signature, ticket and Gatekeeper checks passed. The staged copy replaced build 13 by an atomic directory swap. The installed executable matched the extracted one, reopened the saved sample marker at 00:00:04:01 and found Blue Valley at 00:00:04:00. The isolated session quit cleanly. The superseded application was removed. No binary was published.

The repeated combined run had 414 passed, one failed and 20 skipped XCTest cases. The earlier restart and reconnect cases passed in that run. Hardware audio-before-video startup failed, then passed three isolated runs. Reproduce using PublisherIntegrationTests.testHardwareEncoderStartsWhenAudioOvertakesTheFirstPicture, testSoftwarePublisherDropsExpiredPCMAndKeepsRestartIsolated and testTransientMultistreamDisconnectRecovers. Keep loopback and synthetic sources only. The large-project and workflow checks were separate opt-in release tests.

The second Swift Testing pass again reported 419 tests with 21 skips and no failures. The hardware startup case later passed three isolated retries. [Hosted build 16 checks](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/50507702768) instead found that the allowed third preview arrived after the test sampled the count. The idle preview test now looks for 350 ms of quiet within the existing three-second bound and retains the three-frame cap, the subsequent 200 ms idle check and all exact resume counts. This is test-only. The release executable is unchanged.

The corrected preview check passed in a combined local run with the recording cases and in ten additional standalone runs. Check the latest branch workflow separately for the hosted result.

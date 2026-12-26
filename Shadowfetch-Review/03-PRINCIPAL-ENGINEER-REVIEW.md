# Shadow Studio · 25 December 2026 · Engineering · Alexander Hayes

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

## Alexander Hayes · Independent verification · Shadow Studio

**Final engineering score 92/100, up from 70.** Correct outputs and typed inputs 28/30 (+7 for compatible fixture and truthful setup), state and concurrency 18/20 (+3 for synchronized teardown), bounded failure and cleanup 19/20 (+5 for disk and transfer limits), separation and clarity 13/15 (+1 for shared speech setup, unused install branch remains), regression protection 14/15 (+6 for real package and isolated failure tests). Real-model memory use and malformed package metadata still warrant work.

- **SS-AH-1 / SS25-01 verified.** scripts/verify-engine.py:20–34,68–75,93–98 decodes the MP3 externally to float PCM and exercises the production import shim without packaged PyAV. ss-verify1 exited 0 with browser success, one speech region in 97.2 seconds and none in silence. This verifies speech detection only.
- **SS-AH-2 / SS25-02 verified.** Engine/videoshadows/media_tools.py:347–396 estimates mono float storage, checks before and after loading, and polls the reserve. My cached-model one-hour fixture at 64 MiB free now made zero decoder calls, raised the reserve error and left no scratch files. ss-sre-second passed three targeted cases including shrinking space. ss-engine1 passed 199 tests.
- **SS-AH-3 / SS25-06 verified for UI wording and view-model behavior.** InspectorSidebar.swift:685–701, StreamViewModel.swift:1319–1330, README and Guide agree on manual setup. I ran testDownloadsOpensWebsiteOnlyAndRecheckDetectsManualInstallation against the rebuilt test bundle. The injected browser captured the exact URL and the failure path, and recheck detected the synthetic executable. No external browser or installation was used.
- **SS-AH-4 / SS25-05 verified.** FFmpegInstallerTests.swift:30–31,108–121 protects state and serializes a single close. All six isolated tests passed under Thread Sanitizer against identical source and test files, including repeated stop and cancellation.
- **SS25-09 and SS25-14 verified.** FFmpegInstaller.swift:189–208,256–267 bounds declared and actual bytes and unlinks only unpublished staging. I additionally sent chunked bodies with no declared length. At the 65,537-byte limit the install succeeded, and one byte over preserved the prior executable. Neither left a staging file.
- **CTO challenge, SS25-04 verified for cache preflight.** My fixture exercised empty, non-executable and null metadata. Default builds rebuilt, explicit paths stopped before Swift. This cannot prove arbitrary binaries load. **Residual P3 diagnostic** at scripts/bundle.py:195,236. Passing JSON null directly to package_problems still raises AttributeError. Return a clear invalid metadata problem there and in notice checks. This path fails closed.

Evidence is in scratch/board25/hayes/tsan.log, hayes/second/{space,workflow,transfer,cto}.log and the named board logs. The isolated checks do not establish real model transcription, release packaging or full app stability. **Verification incomplete. Hold release.**

## Independent intake

# 02 · Alexander Hayes · Principal software engineer · Shadow Studio 6d3c8c9

1. **Executive summary.** Require changes. The external media tools transition introduced an incompatible verification fixture, a disk reserve gap and a misleading installation action.
2. **Initial score 70/100.** Acceptance criteria fixed for both rounds. Correct outputs and typed inputs 21/30 (executable detection, incompatible verifier and UI action), state and concurrency 15/20 (worker cancellation, unsafe test listener lifetime), bounded failure and cleanup 14/20 (temporary cleanup, missing speech disk check), separation and clarity 12/15 (shared lookup, dead installation flow), reproducible regression protection 8/15 (installer fixtures exist, invalid package probe and no low-space test).
3. **Areas inspected.** Swift package graph, shared media tool detection, Stream output controls, encoder lookup, Import launcher and Python paths, speech decoding, installer tests and packaged engine verification.
4. **Evidence collected.** Python 3.15.1 opened the exact verifier fixture with wave and raised “file does not start with RIFF id”. scratch/board25/hayes/space.py exercised production transcribe with a temporary root, mocked dependencies, disk statistics and decoder. One decode, zero space checks, zero temporary directories left after forced failure. Source search found no call to installFFmpeg(spec:).
5. **Confirmed deficiencies.**
   - **SS-AH-1 · P1 · Package verification.** scripts/verify-engine.py:20–28,88–91 passes an MP3 to a WAV reader. It cannot reach the speech assertions through that path. This is a broken verification step, not proof the shipped engine itself cannot transcribe.
   - **SS-AH-2 · P2 · Resource handling.** Engine/videoshadows/media_tools.py:325–368 ignores the probed duration and checks only model downloads. A cached model and one hour of audio with simulated 64 MiB free reached the decoder despite requiring 230,400,000 temporary bytes before the reserve. Expect a recoverable low-space message before writing. Compare lines 392–402.
   - **SS-AH-3 · P2 · Setup.** Sources/StreamShadows/UI/Components/InspectorSidebar.swift:684–701 calls openFFmpegDownloads at Sources/StreamShadows/ViewModels/StreamViewModel.swift:1319–1324. The promised Install action opens a web page. The progress and cancellation branch requires the uncalled method at 1282. docs/Guide.md:184 directs users to that control for on-demand installation.
   - **SS-AH-4 · P2 · Test reliability.** Tests/StudioKitTests/FFmpegInstallerTests.swift:29,64,81,104–112,125. The worker reads stopped concurrently with teardown writes. Both defer and deinit close the same descriptor. A reused descriptor could be closed accidentally. The race and duplicate close paths are visible in source. No secondary failure was observed.
6. **Potential concerns.** Verify whether faster_whisper.vad imports successfully without PyAV in the packaged verifier. Production uses a shim at Engine/videoshadows/media_tools.py:337–342. Long recordings also need peak memory measurement during numpy.fromfile.
7. **Recommended corrections.** Convert the fixture on the host to mono PCM WAV and verify the isolated engine. Estimate 64,000 bytes per second plus 512 MiB after model loading and use the existing runtime.py:425–450 guard during decoding. Label the manual download action and instructions accurately. Synchronize and make listener shutdown idempotent.
8. **Required tests.** Packaged speech and silence checks plus browser check, cached and new models with insufficient space, shrinking space, normal input and cancellation, missing-tools workflow through manual setup and detection, repeated listener shutdown under Thread Sanitizer, package and probe suites.
9. **Unverified areas.** Two isolated Python reproductions and source tracing. No app UI, packaged build, real low-storage write, live stream, real model download or sanitizer execution in this pass.
10. **Initial release recommendation.** Reject pending independent retests. Verification incomplete.

---

## Earlier board record

# Principal engineer review: Shadow Studio

Reviewer 02, Alexander Hayes. Round 1. Baseline commit 7e8ded5 (application code b14c0a5, build 24).

## 1. Executive summary

**Score: 89 / 100. Close, but not approved yet.**

This is very good engineering. The save, replace and recovery code is among the most careful I have reviewed. Child processes are stopped firmly, cancellation is handled, and queues have limits. I tried to break the broadcast, recording, library and engine code, and most of my suspicions turned out to be wrong.

One defect matters. The live audio mixer never works off extra audio. A single late delivery, or a small difference between two clocks, becomes a lasting delay of up to half a second between sound and picture. The class comment promises drift protection that the code does not provide.

## 2. Scoring criteria and initial score

These criteria are locked for later rounds. The checks the owner removed carry no weight here. No criterion depended on them, so no weight moved.

| Criterion | Weight | Score | Why |
|---|---:|---:|---|
| Correctness of the core logic | 30 | 26 | One P2 affecting streams and recordings. One P3 in clip export |
| Concurrency and lifecycle | 20 | 19 | Reconnect, stop, cancel and engine restart paths held up to tracing |
| Error handling and honest reporting | 15 | 14 | Specific, recoverable messages, with one misleading exception |
| Type, memory and compiler safety | 10 | 8 | 51 `@unchecked Sendable`, 19 `assumeIsolated` and 30 forced casts. Those I read were guarded, but the compiler can't help there |
| Structure, readability, dead code | 10 | 9 | Clear responsibilities. One unused audio function |
| Regression protection for risky paths | 15 | 13 | Broad tests. No late-delivery or clock-drift test for the mixer, and one resampling test covers unused code |
| **Total** | **100** | **89** | |

## 3. Areas inspected

- **Stream:** RTMPStreamer, AudioMixer, LocalRecorder, LiveSendQueue, StreamViewModel, PublishingSession, RecordingSession, SessionSafety, DestinationHub, MicMonitorEngine, and most of ReplayBuffer and BroadcastAlerts.
- **Voice:** WorkspaceStore and most of EngineWorker.
- **Edit:** EditorStore and the publishing part of HardwareExporter.
- **Wire:** Engine, ReaderStore, SnapshotPolicy, GroupRepairStore, and parts of LibraryStore, StorageStore and SourceHealth.
- **Capture:** RecordingSession and half of FrameCompositor.
- **Import:** EngineClient and AppModel.
- **Shared:** all of StudioKit.

## 4. Evidence collected

- Baseline build: succeeded with 0 warnings. The full baseline test result was not available when I finished, so I make no claim about it.
- I compiled the real `AudioMixer.swift` with a simulated clock and measured how old microphone audio was when it reached the output.

| Input | Delay before | Delay after |
|---|---:|---:|
| Steady input, 60 minutes | 40 ms | 60 ms |
| One delivery 60 ms late | 40 ms | 80 ms |
| One delivery 200 ms late, then 10 seconds of normal input | 40 ms | 220 ms |
| One delivery 400 ms late | 40 ms | 420 ms |
| Microphone clock 50 parts per million fast, 60 minutes | 40 ms | 240 ms |
| The same, 180 minutes | 40 ms | 500 ms (buffer limit) |

- I made a small exFAT disk image and ran the exact system call that replaces a file. It returned error 45, "Operation not supported".

## 5. Confirmed deficiencies

| ID | Severity | Location | Defect |
|---|---|---|---|
| PSE-S1 | P2 | `StreamShadows/Services/AudioMixer.swift:384-398`, `426` onward | Late audio or clock drift becomes a lasting delay of up to 500 ms |
| PSE-S2 | P3 | `VoiceShadows/WorkspaceStore.swift:661`, `701-702` | Replacing a WAV on an exFAT drive always fails, with the wrong advice |
| PSE-S3 | P4 | `StreamShadows/Services/AudioMixer.swift:702` | Unused resampler is the one the test checks |

All files are under `Sources`.

### PSE-S1. The mixer never removes a backlog (P2, audio sync)

- **Reproduce:** feed steady 20 ms blocks, hold one delivery back for 200 ms, deliver it as a burst, then continue normally.
- **Expected:** a brief glitch, then the normal delay of about 40 to 60 ms.
- **Actual:** the delay rises to 220 ms and stays there. Drift adds up the same way, to the 500 ms limit. The system-audio path uses the same code.
- **Impact:** speech arrives visibly after the picture in the stream and the recording. It lasts until the source is muted or the session stops. The app gives no warning.
- **Root cause:** `appendCaptured` fills missing time but never trims extra time. `mixTick` removes exactly one block per 20 ms slot, so any surplus stays. The resampler uses a fixed ratio.
- **Refutation attempted:** the recovery path for missed mixer deadlines does re-align the buffers. It runs only when the mixer itself is late, not when input arrives late or fast.
- **Severity note:** this is a simulation. I do not claim how often real devices trigger it. The behaviour is certain once they do. A 50 ppm clock difference is within the usual range for consumer audio hardware.
- **Smallest fix:** track the lowest buffer level over about one second. If it stays above a small target, for example 60 ms, remove the surplus with a short crossfade. The microphone delay the user chose must stay untouched. Then correct the comment at line 179.
- **Regression test:** simulated clock, one 200 ms burst and drift of plus and minus 50 ppm for 60 minutes. The delay must return to 80 ms or less within 2 seconds, with no audible step. Cover the microphone and system audio.

### PSE-S2. Replacing a voice clip on an exFAT drive (P3, error handling)

- **Reproduce:** export a generated clip to an exFAT drive, then export again to the same name and confirm Replace.
- **Expected:** a message that this drive can't safely replace a file, so choose a new name. Edit already does this (`HardwareExporter.swift:127`), and Stream saves alongside the old file.
- **Actual, by trace:** the swap returns "Operation not supported". No handler catches it, so the banner says to check free space and write permission. Neither is the cause. The original file is safe and a new name works.
- **Smallest fix:** catch the same two error codes and show Edit's message.
- **Regression test:** pass the shared `replace` function's existing `swap` test hook through the export, return the unsupported result, and check the message and the untouched original.

### PSE-S3. The resampling test checks unused code (P4, hygiene)

- `AudioMixer.resampleStereo` has no production caller. Its only user is `StreamShadowsTests.swift:300`. The mixer uses `StereoStreamResampler`.
- **Smallest fix:** delete the function and point the test at the production resampler.

## 6. Concerns needing verification

- I judged the `@unchecked Sendable` types I read to be sound because each guards its state with a lock or queue. I did not check all 51. A Thread Sanitizer run over the Stream and Capture tests would settle it.

## 7. Preferences and P4 enhancements

- Wire passes story data around as untyped dictionaries with forced casts. Those I checked follow validation. Typed values at the group-repair and editorial boundaries would let the compiler enforce that. Do this when the code next changes, not as a project of its own.
- `StreamViewModel` and `RTMPStreamer` each exceed 1,500 lines. They read well. I see no benefit in splitting them for size alone.

**Suspicions I tested or traced and dropped:** the 1,000-item limit in Wire queries can't be reached with the current desks. Publishing launch and stop races, engine client continuations, voice worker shutdown and multistream process cleanup are handled.

## 8. Required tests

1. The mixer burst and drift tests in PSE-S1.
2. The unsupported-replace test in PSE-S2.
3. The resampling test aimed at the production resampler.
4. A complete, passing baseline suite, and a Thread Sanitizer run of the Stream and Capture tests.

## 9. Unverified areas

- I did not read the Import Python engine, CaptureManager, VideoToolboxEncoder, TimelineView, AgentBridge, half of FrameCompositor or most views.
- I took no memory, CPU or encoder measurements.
- Out of scope: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review by a person, and first-time human users.

## 10. Initial release recommendation

**Do not release yet.** Fix PSE-S1 and prove it with the simulated-clock test. PSE-S2 and S3 are small and should go in the same round. After that I expect to approve, provided the full suite passes.

## Round 2

Merged branch at 41acb81. Same criteria and weights as Round 1.

**Score: 96 / 100 (was 89). Approve after PSE-S4 is fixed.**

All 15 defects assigned to me passed verification, and so did my three Round 1 findings. My attacks on the new library switch found no way to lose data. They did find a false message during restore, which matters because a person reading it may throw away a good backup.

| Criterion | Weight | Round 1 | Round 2 | Why |
|---|---:|---:|---:|---|
| Correctness of the core logic | 30 | 26 | 29 | Mixer backlog and exFAT replacement fixed and tested. Two new P3 defects |
| Concurrency and lifecycle | 20 | 19 | 20 | 60 forced stops during the library switch left no bad state. No data race reported in any room's tests |
| Error handling and honest reporting | 15 | 14 | 13 | exFAT advice fixed. Restore now calls some good backups damaged |
| Type, memory and compiler safety | 10 | 8 | 10 | The hand-checked concurrency types passed under Thread Sanitizer. The remaining forced casts are a P4 preference |
| Structure, readability, dead code | 10 | 9 | 10 | Unused audio and engine code removed |
| Regression protection for risky paths | 15 | 13 | 14 | Mixer timing, recovery, feeds and the Python engine now have tests, and the CI workflow runs the engine tests. The three new defects have none |
| **Total** | **100** | **89** | **96** | |

### Remaining deductions

| Points | Reason |
|---:|---|
| 2 | PSE-S4, false "damaged" message |
| 0.5 | PSE-S5, lost feed dates |
| 0.5 | PSE-S6, an earlier restore can return |
| 1 | No tests for those three cases |

### New defects

**PSE-S4, P2. Restore calls a good backup damaged.** `Engine/videoshadows/maintenance.py:86-87`
- **Reproduce:** restore a good backup from a read-only disk image, or restore any good backup when the destination disk is nearly full. I ran both.
- **Expected:** "This backup can't be opened from here. Copy it to your Mac first", or "There isn't enough free space".
- **Actual:** "This backup is damaged or is not an Import library. Choose another backup."
- **Root cause:** every SQLite error becomes the same message. Backups are also saved in write-ahead mode, so opening one needs to create files beside it.
- **Fix:** save backups as one self-contained file, open older ones without writing beside them, and report a full disk and an unreadable location separately. Test both.

**PSE-S5, P3, regression from SS-003. Some feeds lose their date.** `Sources/WireShadows/RSSClient.swift:228-234`
- **Reproduce:** parse an RSS item whose only date is `<a10:updated>` or `<atom:updated>`.
- **Actual:** no date. The Round 1 parser read it. Wire then uses the time of the check, so an old story counts as new. I don't know how many real feeds do this.
- **Fix:** accept `updated` and `published` with an Atom prefix as dates only.

**PSE-S6, P3. An earlier restore can come back.** `Engine/videoshadows/maintenance.py:136-140, 146-148`
- **Reproduce:** with one restore still waiting, interrupt a second one just after its copy is ready. Start the app twice.
- **Actual:** the first start opens the new backup. The second switches to the older one and moves newer work to a Replaced Library folder. Nothing is deleted.
- **Fix:** when a switch finishes, remove the other waiting copies.

### What I read and ran

- I read the merged source changes for all rooms, the shell and the build scripts. In the engine I read these files in full: engine, recovery, library, scraper, enginehost and media_tools. I read most of discovery, and the changes in the rest.
- I ran the regression suites for my items, 37 engine tests and my own attack scripts. I also ran the tests of every room with Thread Sanitizer. The board's complete run passed its Swift and engine tests. One script test failed there because of a guide sentence. It passes at the current head.

**Still unread:** CaptureManager, VideoToolboxEncoder, AgentBridge and most of TimelineView, plus the unchanged parts of the engine's bridge, storage and downloader.

**Out of scope:** real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review by a person, and first-time human users.

### Recommendation

**Conditional approval.** Fix PSE-S4 before release and test both cases. PSE-S5 and PSE-S6 are small and should go in the same change.

## Round 3

Merged branch at e4dfff0, compared with 41acb81. Same criteria and weights as Round 1.

**Score: 99 / 100 (Round 2: 96, Round 1: 89). Approve.**

All five items assigned to me passed. My attacks on restore, backup, Voice conflicts and the new Trash names found no way to lose data. They found one small new defect: a feed built to be hostile can keep Wire busy.

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Why |
|---|---:|---:|---:|---:|---|
| Correctness of the core logic | 30 | 26 | 29 | 29.5 | Feed dates and the latest-restore rule fixed. PSE-S7 is new |
| Concurrency and lifecycle | 20 | 19 | 20 | 20 | 84 forced stops during a library switch left no bad state. Two Voice copies no longer overwrite each other. No data race reported in the changed Edit and Voice code |
| Error handling and honest reporting | 15 | 14 | 13 | 15 | Restore names the real cause, and only a damaged file is called damaged |
| Type, memory and compiler safety | 10 | 8 | 10 | 10 | No change |
| Structure, readability, dead code | 10 | 9 | 10 | 10 | The new code is small and explains its rules |
| Regression protection for risky paths | 15 | 13 | 14 | 14.5 | All three Round 2 defects have tests. I ran the restore tests against the old engine, and 13 checks failed there. Nothing limits feed parsing time |
| **Total** | **100** | **89** | **96** | **99** | |

### Remaining deductions

| Points | Reason |
|---:|---|
| 0.5 | PSE-S7, slow parsing of a hostile feed |
| 0.5 | No test for that case |

### Corrections checked

| Item | Result |
|---|---|
| SS-068, restore calls a good backup damaged (PSE-S4) | VERIFIED |
| SS-069, some feeds lose their date (PSE-S5) | VERIFIED |
| SS-070, an earlier restore can come back (PSE-S6) | VERIFIED |
| SS-077, a second copy can overwrite Voice changes (SRE-S6) | VERIFIED |
| SS-032 addition, Guide text for Stream's unreadable scenes | VERIFIED |

### New defect

**PSE-S7, P3, regression from SS-069. A hostile feed can keep Wire busy for over a minute.** `Sources/WireShadows/RSSClient.swift`, `namespaces` in `didStartElement`
- **Reproduce:** parse a 3.2 MB feed with 100,000 prefixes on its root and 99,000 small elements that each declare one more.
- **Actual:** 95 seconds of processor time. The parser at 41acb81 took 7. With 20 prefixes, 90,000 elements take 0.15 seconds.
- **Root cause:** the whole list of prefixes is copied for every element that declares one.
- **Impact:** only a feed made for this purpose. The refresh of that desk stays busy, and each refresh repeats it. Cancelling still works, because the parser checks for it at every element. I read that part of the code but did not run it.
- **Fix:** refuse a feed that declares more than about 100 prefixes, and test it.

Six P4 points with no score effect are in my Round 3 verification record.

### What I read and ran

- I read all of the engine changes and the source changes for Voice and Edit. For Wire I read the parser, library version, backup and launch changes. I skimmed the text color changes in the other rooms. I also read the build scripts and the Guide changes.
- I ran 66 engine tests, 49 script tests and two batches of Swift suites, all passing, and my own tests of restore, backup, feeds, subtitles, Trash names and Voice conflicts. Storage errors were simulated.
- I tested the packaged engine as well as the source. It restored an old-style backup from a write-protected folder.

**Still unread:** CaptureManager, VideoToolboxEncoder, AgentBridge and most of TimelineView. They changed little or not at all in this round.

**Owner's decision:** the license question for x264, x265 and FFmpeg is still open. It blocks giving the app to anyone else. It is not an engineering failure, and it is worth no points under my criteria.

**Out of scope:** real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review by a person, and first-time human users.

### Recommendation

**Approve** the engineering. PSE-S7 does not block a release, but the fix is a few lines. Sharing the app outside this Mac still waits for the owner's license decision.

## Round 4

Merged branch at 0ac90d2, compared with e4dfff0. Same criteria and weights as Round 1.

**Score: 99 / 100 (Round 3: 99, Round 2: 96, Round 1: 89). Approve.**

All six items assigned to me passed. The hostile feed from Round 3 is now refused in about 2 seconds instead of 95. I found one new, small defect: resuming the queue very soon after pausing it can leave one background download stopped.

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Why |
|---|---:|---:|---:|---:|---:|---|
| Correctness of the core logic | 30 | 26 | 29 | 29.5 | 30 | PSE-S7 is fixed |
| Concurrency and lifecycle | 20 | 19 | 20 | 20 | 19.5 | PSE-S8 is new |
| Error handling and honest reporting | 15 | 14 | 13 | 15 | 15 | Import now gives plain reasons for library, disk and backup problems |
| Type, memory and compiler safety | 10 | 8 | 10 | 10 | 10 | Wire is now checked in Swift 6 mode. Its two new exceptions are justified |
| Structure, readability, dead code | 10 | 9 | 10 | 10 | 10 | One constant decides which copy is the shipped app |
| Regression protection for risky paths | 15 | 13 | 14 | 14.5 | 14.5 | The prefix limit, the pause and every folder name have tests. The PSE-S8 case has none |
| **Total** | **100** | **89** | **96** | **99** | **99** | |

### Remaining deductions

| Points | Reason |
|---:|---|
| 0.5 | PSE-S8, a quick resume can leave a background download stopped |
| 0.5 | No test for that case |

I hold no points for the license question, or for the GitHub run whose result I don't know.

### Corrections checked

| Item | Result | What I did |
|---|---|---|
| SS-095, hostile feed (PSE-S7) | VERIFIED | Timed the old and new parsers on ten feeds. The Round 3 feed is refused after 2.2 seconds of processor time. The worst feed that stays inside the limit takes 0.4 seconds, with 99,900 elements that each add a prefix. The project's test passes |
| SS-093, pause does not last | VERIFIED, with one new defect | Read every path between pause, schedule, quit and resume. The pause is saved before anything stops, and it is checked in the same step that takes the next item. The five app tests with the real engine pass, also with Thread Sanitizer |
| SS-085, test runs and the installed app's Wire settings | VERIFIED | Tests pass, and the owner's folders were unchanged. In a throwaway folder, the clean-up removed only what a finished process had left. It kept a running process's folder, six odd names and the target of a link |
| SS-100, test copies and real folders | VERIFIED | Listed every folder, settings and Keychain name in the source. All of them depend on the same exact identifier. Tests pin the shipped app's folders and names as literal text |
| SS-104, probe settings | VERIFIED BY TRACE | The probe clears one fixed name that ends in `.test`, after a check that admits only that app. The complete run's log says it started without saved settings. I may not start the app |
| R3-2, Wire in Swift 6 mode | VERIFIED | The text checker's stored value is used only on its own serial queue. The source check's dictionary is never changed after it is made. 63 Wire tests pass with Thread Sanitizer and no reports. A small program with the same callback pattern ran without a stop in debug and release |

### New defect

**PSE-S8, P3, regression from SS-093. Resuming soon after a pause can leave a background download stopped.** `Engine/videoshadows/storage.py`, `interrupt_owner`; `Engine/videoshadows/background.py`, `stop_when_paused`
- **Reproduce:** let the background queue download an item while the app is open. Choose Pause Queue. Choose Resume Queue while that download is still stopping. I ran this on the real queue code with a stand-in download that takes 0.5 or 1.5 seconds to stop.
- **Expected:** the item goes back to waiting and continues.
- **Actual:** the item ends as cancelled, with "Stopped; retry to resume supported downloads." The other items continue. Without the quick resume, the item waits as it should.
- **Root cause:** the engine asks whether the queue is paused after the download has stopped, not when the stop was requested. The app offers Resume at once, because the download is not its own.
- **Impact:** one item needs Retry. The window is a second or two, and only with the background queue on. Downloads started by the app are not affected, because its button stays on Pause until they have stopped.
- **Fix:** let the background watcher record that a pause caused the stop, and return the item to waiting whatever the setting says by then. Add this case to the queue tests.

### Small points, no score effect

- One feed element with 330,000 ordinary attributes (3.5 MB) takes about 24 seconds. The time is almost all in the Mac's own reader, before Wire's checks run. The older parser is just as slow, so this is not a regression.
- The Voice setup script, if someone runs it by hand from inside a test copy without naming a folder, installs into the shipped app's folder. The app always names the folder.
- Two probe runs at the same time still share one settings file.
- The test helper and the debug probe read a private field of the Mac's settings class. If the field disappears, the name is not found and clean-up is skipped. No shipped code uses it.

### What I read and ran

- I read all source changes since e4dfff0 for the app and the engine, and the changes to the test helper, its check, and the probe and clean-up scripts. I only skimmed the new address-removal patterns, the messages in Voice and the solid backgrounds, which other reviewers cover.
- I ran two batches through the project's test script, both without failures, one of them with Thread Sanitizer. I read the results of the complete run and did not repeat its engine tests.

**Not checked:** a real background launch job, the installed app, Wire's local API through a running listener, Thread Sanitizer outside Wire and the queue tests, and the GitHub result for this version. CaptureManager, VideoToolboxEncoder, AgentBridge and TimelineView did not change, and most of their code is still unread.

**Out of scope:** as in Round 3.

### Recommendation

**Approve** the engineering. PSE-S8 does not block a release. Sharing the app with anyone else still waits for the owner's license decision.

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

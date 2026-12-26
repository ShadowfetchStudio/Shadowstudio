# Shadow Studio · 25 December 2026 · Reliability · Nathan Brooks

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

## Nathan Brooks · Independent reliability verification · 25 December

**87/100, up from 76. Verification incomplete.** Original weights give durability and ownership 27/30 (+1, interrupted decoding preserves prior transcript path), migration and restoration 20/25 (unchanged, no full restore drill), bounded work and cancellation 17/20 (+6, disk preflight and live guards), lifecycle and diagnostics 14/15 (+2, manual setup and browser failure feedback), operational verification 9/10 (+2, targeted and frozen engine evidence). Scope is the local working diff on 6d3c8c9.

- **SS25-02 verified for the reported path.** Engine/videoshadows/media_tools.py:348–398 checks finite duration, 64,000 decoded bytes per rounded-up second, optional model cost and a 512 MiB reserve. It rechecks after loading, during decoding and before reading PCM. Lines 423–432 cover Metal preflight and polling. My direct test rerun passed 3/3 in scratch/board25/logs/ss-sre-second. An independent 7,200-second probe against the corrected module with mocked storage, model, decoder and save boundary rejected both original failures at 1 MiB offline and 620 MiB online. It also rejected depletion after model loading, during decoding and at completion. Only exact-budget success reached publication. All six left no staging residue (ss-sre-probe:1–6). Polling cannot guarantee an invariant reserve between samples. No real drive was filled.
- **SS25-06 verified.** docs/Guide.md:9–12,186 and Sources/StreamShadows/UI/Components/InspectorSidebar.swift:685–701 now describe a browser download and manual setup. StreamViewModel.swift:1319–1330 handles opening failure. My SettingsDiscoveryTests run injected browser success and failure, then detected a manually supplied executable after permission change (ss-sre-ui-final:1–11). No external website opened.
- **Performance challenge.** The dormant installer was a smaller operational exposure than active PCM decoding. Sources/StudioKit/FFmpegInstaller.swift:189–208 now checks declared and received size. The oversized fixture verifies prior tool preservation, staging cleanup and repeated stop. A sandboxed bind failed at FFmpegInstallerTests.swift:52, which maps every bind/listen failure to address in use. Both setup and installer checks passed outside the sandbox (ss-sre-ui-final). This fixed-length fixture does not exercise a chunked body without a length. No current recording throughput claim follows from the debug audio benchmark.

**Additional evidence and limits.** The board's ss-engine1 passed 199 tests and ss-scripts1 passed 80. ss-verify1 passed browser and speech/silence detection on the 97.2-second fixture. This does not establish full offline model transcription, recovery after forced death, or physical recording endurance. Recheck long recordings, RAM pressure from numpy.fromfile, residual staging after process death and SS25-03 before release.

## Independent intake

# Nathan Brooks · Site Reliability Engineering · Shadow Studio 6d3c8c9

## Executive summary
Voice protects drafts and records repaired takes separately. The new transcription decoder can consume the free space used by the Import library. The setup guide also promises an installation workflow the Stream control does not start.

## Initial score and acceptance criteria
**76/100.** Durability and ownership 26/30 (staged recording repair, version-aware draft writes). Migration and restoration 20/25 (retained originals, delayed recovery, no restore drill). Bounded work and cancellation 11/20 (subprocess cancellation, missing PCM reserve). Lifecycle and diagnostics 12/15 (actionable Voice errors, ambiguous dependency setup). Operational verification 7/10 (isolated low-space probe, no full restart drill). Full credit requires preserved source work, reliable restoration, enforced resource budgets, accurate remediation and successful fault drills. Keep these weights across rounds.

## Areas inspected and evidence
Sources/VoiceShadows/DraftAutosave.swift:45–67 checks stale writes and preserves damaged data. TakeRecovery.swift:79–127 checks active writers, stages repairs and leaves originals. WorkspaceStore.swift:275–304,1538–1575 checks the index and surfaces save errors. Tests/VoiceShadowsTests/TakeRecoveryTests.swift:39–93 covers interrupted, recent and locked recordings by inspection. Engine/videoshadows/runtime.py:425–450 polls cancellation and terminates children. Sources/StudioKit/FFmpegInstaller.swift:171–260 stages, hashes and renames tools.

## Confirmed deficiencies and recommended corrections
1. **P1 · Import decoding can exhaust the library volume.** Engine/videoshadows/media_tools.py:331,344–367 discards probe duration, checks only optional model download space and writes unbounded 16 kHz mono float32 PCM beside the database. Two hours needs 460,800,000 bytes before the 512 MiB reserve. With cached models no space check runs. Unlike lines 392–395 in the Metal path, decoding can start below reserve and interfere with saves. Preflight decoded bytes plus reserve and model space, check again after model loading, and pass a live free-space guard to run_checked for unknown duration and competing writes. Stop cleanly without publishing or replacing prior transcripts.
2. **P2 · Missing-tool recovery instructions diverge from the product.** docs/Guide.md:184 directs customers to install on demand from Stream. Sources/StreamShadows/UI/Components/InspectorSidebar.swift:684–702 calls openFFmpegDownloads, which opens a website and tells the user to install manually in ViewModels/StreamViewModel.swift:1319–1323. Source search finds no caller of installFFmpeg(spec:) at line 1282. Users without tools still need a separate installation and Import requires ffprobe too. Label this as opening downloads and document manual install, recheck and both dependencies unless a verified managed distribution is provided.

## Potential concerns requiring verification
Check termination during PCM decoding for abandoned .speech-pcm- directories. Test a canceled installer followed by immediate retry if the managed flow becomes reachable. StreamViewModel.swift:1287–1317 clears shared task state without a request identity. docs/Guide.md:116 already explains the one-minute delay for finished unindexed takes.

## Required tests, verification coverage and unverified areas
The isolated Python probe scratch/board25/sre07/check-transcribe.py extracted transcribe and mocked the model, media probe, disk usage and decoder boundary. With a 7,200-second source, offline at 1 MiB free and online at 620 MiB free, both reached decode without a guard. No real disk exhaustion or FFmpeg launch. Regress low space, malformed duration, concurrent depletion, cancellation, exact-threshold success and preserved old transcript. Rehearse a clean offline setup, finished and interrupted take recovery, stale writer, corrupted index and previous-version restoration. Packaged engine, physical recording, broadcast reconnection and full restore remain unverified here.

## Initial release recommendation
**Reject. Verification incomplete.** Resolve resource protection and dependency guidance, then repeat fault and recovery checks.

---

## Earlier board record

# Shadow Studio: Reliability Review

Reviewer 07, Nathan Brooks, Site Reliability Engineering Director. Round 1. Scope: all six rooms and the Import engine.

## 1. Executive summary

Edit, Capture and Stream handle failure well. Edit keeps the previous project and checks for outside changes. Capture and Stream write recoverable recordings, stop before the disk fills, and list interrupted takes. Import resumes interrupted jobs and verifies finished bundles.

Voice and Import's backup path fall short of that standard. A Voice take in progress during a crash is never listed again, and its file opens with zero audio frames. Voice keeps one copy of its index. Import can restore a backup, but the app has no way to open the result.

Score: **79 / 100**. No P0 or P1 found. Three P2 and two P3 defects confirmed.

## 2. Scoring criteria (locked) and initial score

| Criterion | Weight | Score | Reason |
| --- | ---: | ---: | --- |
| Data integrity and atomic writes | 25 | 22 | Excellent in Edit, exports and Stream. Voice has one index copy (S2); Stream scenes can be overwritten (S4). |
| Failure surfacing and resource exhaustion | 20 | 17 | Clear low-space handling in Stream, Capture, Import and Wire. Unreadable scenes are silent (S4). |
| Crash and interrupted-work recovery | 20 | 15 | Strong except for a Voice take in progress (S1). |
| Lifecycle: quit, sleep, wake | 10 | 8 | Stream and Capture handle sleep. Import does not prevent idle sleep (S5). |
| Backup, migration and rollback | 15 | 9 | Wire has verified backups. Import's restore is a dead end (S3); Voice has none (S2). |
| Network, timeouts and retry | 5 | 5 | Bounded reconnect with a fresh window after wake; retries with backoff. |
| Diagnostics and recovery documentation | 5 | 3 | The Guide is good, but omits a lost Voice take and a damaged Import library. |
| **Total** | **100** | **79** | |

Out-of-scope checks carry no weight, so nothing needed redistribution.

## 3. Areas inspected

Edit project library, saves, staging and export publication; Voice library, recorder and draft saving; Capture recording, storage and coordination; Stream recorder, recording library, reconnect, sleep handling, scenes and profiles; Wire journal, storage limits, settings and backup screen; Import storage, engine bridge, downloader and restore; Quit handling; the recovery guide.

## 4. Evidence collected

- **Executed, interrupted Voice take.** A small program wrote 20 s of audio with the same file settings as the recorder, then killed itself. The file held 2,879,872 bytes, yet opened with **0 of 960,000 frames**.
- **Executed, Import restore.** Using the real engine code on disposable files: a backup was made, the live library was replaced with invalid bytes, and Restore succeeded into a new file. The live library still failed with "file is not a database". Restoring onto the live path was refused.
- **Executed, damaged Import library at startup.** The engine's first reply was the error "file is not a database".
- **Coordinator's baseline:** the Studio build succeeded. The coordinator reports that the full suite on the same source passed, with 46 skipped.
- **Reviewer's test batch:** recovery, recording, lifecycle, saving, journal, reconnect and quit suites. All selected tests passed (exit 0): 147 XCTest tests with 4 skipped, and 87 Swift Testing tests.
- No screens were viewed. Statements about the interface come from source.

## 5. Confirmed deficiencies

| ID | Severity | Category | Location | Defect |
| --- | --- | --- | --- | --- |
| SRE-S1 | P2 | Crash recovery | InputCapture.swift:89; WorkspaceStore.swift:319-328, 1267-1312 | A Voice take is lost from the app if Studio stops mid-recording |
| SRE-S2 | P2 | Backup | WorkspaceStore.swift:1228-1241 | Voice keeps no previous copy of its index |
| SRE-S3 | P2 | Restore | SettingsView.swift:342-347; maintenance.py:38-67 | An Import backup is restored to a file the app cannot open |
| SRE-S4 | P3 | Persistence, rollback | StreamViewModel.swift:1444-1446, 1473-1474 | Unreadable Stream scenes or profiles are silently replaced |
| SRE-S5 | P3 | Lifecycle | VideoShadowsUI/AppModel.swift:651-654 | Import does not prevent idle sleep during a download queue |

### SRE-S1
- **Evidence:** the recorder writes straight into the references folder. The take is registered only after Stop. Opening the library reads the index and never looks for unlisted takes. The executed test shows the file header is unfinished.
- **Reproduction:** record a take and force quit before Stop, then reopen Voice.
- **Expected:** the take is offered for recovery, as in Capture and Stream.
- **Actual:** nothing is shown. Importing the file by hand also fails to yield audio, because it reports no frames.
- **Impact:** the take appears lost although nearly all its audio is on disk. Voice takes are normally short, which limits the damage.
- **Root cause:** the header is completed only on close, and there is no record of a take in progress.
- **Smallest complete correction:** record under a recognizable partial name in a format that survives interruption, or repair the WAV sizes from the file length. List unfinished takes when the library opens.
- **Regression test:** kill a disposable writer mid-take, reopen the library, and recover at least 95% of the frames.

### SRE-S2
- **Evidence:** the index is written atomically, but no earlier version is kept. If it cannot be read, Voice does not open. The Guide says to restore "a known-good copy", which Studio never makes.
- **Reproduction (traced):** open Voice with an unreadable `library.json`.
- **Expected:** offer the previous version, as Edit does.
- **Actual:** Voice stays closed until the person supplies a good index.
- **Impact:** names, transcripts, trims and history cannot be recovered in the app. Audio files remain. Likelihood is low because writes are atomic.
- **Root cause:** Edit's previous-copy protection was not applied to Voice.
- **Smallest complete correction:** keep a validated `library.json.previous` before each replacement and offer it on failure.
- **Regression test:** save twice, damage the index, reopen, and restore the previous version.

### SRE-S3
- **Evidence:** executed, see section 4. The app always uses its fixed library location, and no control for choosing another was found.
- **Reproduction:** back up in Import settings, damage the live library, then choose "Restore Backup to a New Library…".
- **Expected:** the restored library is in use, or clear steps for switching to it.
- **Actual:** success is reported, but Import still opens the damaged library. The startup error does not name the file or a next step.
- **Impact:** the backup feature cannot complete a recovery without manual file replacement. The data itself is safe.
- **Root cause:** restore was built for a command-line workflow that names its database.
- **Smallest complete correction:** after verifying the restored copy, stop the engine, set the live library aside, put the copy in place and restart. Offer this on the startup failure.
- **Regression test:** back up, damage, restore in the app, relaunch, and compare jobs and settings.

### SRE-S4
- **Evidence:** both lists are decoded with `try?`. One unknown value rejects the whole list, defaults remain, and the next scene edit saves over the stored data. The profile code already guards one field against this risk.
- **Reproduction (traced):** open preferences containing a scene value this build does not know, then edit a scene.
- **Expected / actual:** a warning with the original data kept / silent defaults, then permanent replacement.
- **Impact:** custom scenes can be lost when an older build opens newer preferences. No shipped pair of builds with this mismatch was found, so this is P3.
- **Correction:** on failure, copy the raw data to a separate key, show a notice, and decode entries individually.
- **Regression test:** one unknown and one valid scene; the valid one loads and the original bytes remain after an edit.

### SRE-S5
- **Evidence:** Stream and Capture hold sleep assertions. A search found none in Import or its engine; it only refreshes after wake.
- **Reproduction (traced):** start a long queue and leave the Mac idle with automatic sleep enabled.
- **Expected / actual:** the queue finishes / it can pause when the Mac sleeps. Retries may recover it after wake.
- **Correction:** hold an idle-sleep activity while the queue task runs.
- **Regression test:** assert the activity begins and ends with the queue, including on failure.

## 6. Concerns needing verification

- Import opens a library with a newer format number without refusing it. A test file numbered 99 failed only because it had no tables.
- Voice does not check free space before or during recording. Write errors stop the take and are shown.
- After a take, Voice can report "Saved take" even if the index save failed. A save error is set too; which message people see was not checked.
- Two running copies could overwrite each other's Voice index; no change check was found.
- Capture's microphone recording path may not be as recoverable after a crash as its other path.

## 7. Preferences and P4 enhancements

- Use one shared "interrupted work" pattern across Voice, Capture and Stream.
- Force casts in Wire were reviewed; the traced ones follow validation or use data the app has just built. No reachable crash was found.

## 8. Required tests

1. Voice recovery after a killed recording.
2. Voice index damage and return to the previous version.
3. Import backup, damage, restore and relaunch in the app.
4. Stream scenes and profiles with one unknown value.
5. Import sleep activity across success, failure and cancellation.

## 9. Unverified areas

- In scope but not fully covered: live-publisher internals, Edit's rendering code, the Wire migration coordinator, and the Voice engine worker.
- Out of scope: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review, first-time users.

## 10. Initial release recommendation

**Reject for now (79, below 95).** No P0 or P1 defect was found. Correct S1, S2 and S3 and add their tests before the next round.

## Round 2

Checked on branch review/board-1 at 41acb81, with the Round 1 criteria and weights. Round 2 score: **96 / 100** (Round 1: 79).

| Criterion | Weight | Round 1 | Round 2 | Reason for the change |
| --- | ---: | ---: | ---: | --- |
| Data integrity and atomic writes | 25 | 22 | 24 | Voice keeps a previous index and refuses a newer one. Unreadable Stream scenes keep their original data. |
| Failure surfacing and resource exhaustion | 20 | 17 | 19.5 | Unreadable scenes and profiles are reported. A failed Voice save stays visible after a take. |
| Crash and interrupted-work recovery | 20 | 15 | 19 | Interrupted Voice takes are recovered. |
| Lifecycle: quit, sleep, wake | 10 | 8 | 10 | Import downloads and Edit exports keep the Mac awake, and release it on failure and cancel. |
| Backup, migration and rollback | 15 | 9 | 14 | Import can switch to a restored backup or an empty library, and keeps the damaged one. Voice can open its previous version. |
| Network, timeouts and retry | 5 | 5 | 5 | No change found. |
| Diagnostics and recovery documentation | 5 | 3 | 4.5 | The Guide now covers interrupted Voice takes and a damaged Import library. |
| **Total** | **100** | **79** | **96** | |

### My Round 1 findings

| ID | Round 2 result | Evidence |
| --- | --- | --- |
| SRE-S1 | Fixed | I killed a real recorder process after 20 s of audio. The raw file opened with 0 frames. The next launch listed 19.97 s. |
| SRE-S2 | Fixed | I damaged the index. Voice offered the previous version and opened it with its one voice. |
| SRE-S3 | Fixed | The engine's restore tests and the app's Library restore suite pass, including damaged, missing and interrupted cases. |
| SRE-S4 | Fixed | The fix was read, and its four tests passed in my run. |
| SRE-S5 | Fixed | Import job tests pass for both download kinds and every ending. Real sleep was not tested. |

### Remaining deductions (4 points)

| Points | Reason |
| ---: | --- |
| 1 | SRE-S6 below: a second open copy can overwrite Voice changes. |
| 0.5 | If the disk is full while erasing Import history, the message blames a library in use (`Engine/videoshadows/storage.py`, `erase_removed`; read, not run). |
| 0.5 | A recovered take loses the passage that was read, so its transcript is empty. |
| 0.5 | The original of a recovered take stays on disk and cannot be removed in the app. |
| 0.5 | Voice keeps one previous version, and a small edit uses it up. |
| 0.5 | The kept copy of unreadable Stream scenes and profiles has no way back in the app. |
| 0.5 | The Guide does not explain the unreadable-scenes message. |

### New defect

**SRE-S6 · P3 · Voice · `Sources/VoiceShadows/WorkspaceStore.swift:1422` (`saveLibrary`)**
- **Status:** a Round 1 concern, now confirmed by running it. It is not a regression.
- **Reproduction:** open one Voice library in two stores, as two running copies of Studio would. Rename a voice in the first. Add a transcript in the second.
- **Expected:** the second save notices that the index changed, as Edit does.
- **Actual:** both saves succeed without a warning, and the rename is gone.
- **Impact:** names, trims, transcripts or clip entries can be lost. Audio stays on disk, and `library.json.previous` holds the overwritten version until the next change. It needs two copies of the app open at once, which is unusual.
- **Correction:** compare the file with the last index read or written (`savedIndex` already holds it) before saving, and stop with a message if it differs.

### Recommendation

**Approve for reliability.** No P0, P1 or P2 reliability defect remains in what I checked. SRE-S6 is small and worth fixing, but it need not hold the release. Verification of my twelve assigned defects found none to reopen.

## Round 3

Checked at e4dfff0 on branch review/board-1, compared with 41acb81, with the Round 1 criteria and weights. Round 3 score: **98 / 100** (Round 1: 79, Round 2: 96).

Storage errors were simulated with injected SQLite codes and a per-process file size limit. No disk was filled and no disk image was mounted. The Mac was very busy, so I judged no timings.

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Reason for the change |
| --- | ---: | ---: | ---: | ---: | --- |
| Data integrity and atomic writes | 25 | 22 | 24 | 25 | A second copy of Studio can no longer silently overwrite Voice changes. Both versions are kept. |
| Failure surfacing and resource exhaustion | 20 | 17 | 19.5 | 19.5 | A failed erase names its real cause (+0.5). A library with damaged pages is not named as damaged (SRE-S7, -0.5). |
| Crash and interrupted-work recovery | 20 | 15 | 19 | 19.5 | A recovered take keeps the passage that was read. |
| Lifecycle: quit, sleep, wake | 10 | 8 | 10 | 10 | No change found. |
| Backup, migration and rollback | 15 | 9 | 14 | 14 | Backups are now checked, and a failed one leaves nothing under the chosen name. The two open items below remain. |
| Network, timeouts and retry | 5 | 5 | 5 | 5 | Not re-tested. No timeout or retry change found in the parts of the diff I read. |
| Diagnostics and recovery documentation | 5 | 3 | 4.5 | 5 | The Guide explains the unreadable-scenes message and the two-copy conflict. |
| **Total** | **100** | **79** | **96** | **98** | |

### Results for my assigned corrections

| Item | Result | Evidence |
| --- | --- | --- |
| SS-077 (SRE-S6) | VERIFIED | Two stores on one library, in one process and in two. The second save was refused, both choices worked, and the version not chosen was kept byte for byte. |
| SS-012 addition (kept passage) | VERIFIED | A recorder killed after 20 s of audio came back as 19.97 s with its passage, title and a request to check the words. The original was unchanged. |
| SS-040 addition (failure messages) | VERIFIED | Nine simulated failures (three causes, each at three steps) gave the right cause and said correctly whether items had been deleted. A refused write in the real process did too. |
| R2-2 (interruption) | VERIFIED | Three refused writes and ten kills during a backup left nothing under the chosen name. An existing file was never replaced. |
| Import restore, end to end | VERIFIED | Back up, damage, restore and restart returned the same jobs, status, setting and search results. Six kills during a restore each opened a whole library. |

The engine checks that use a real process passed on both the source engine and the packaged engine. None of my corrections is reopened.

### Remaining deductions (2 points)

| Points | Reason |
| ---: | --- |
| 0.5 | SRE-S7 below. |
| 0.5 | The original of a recovered take stays on disk and cannot be removed in the app (O-4). The owner decides. |
| 0.5 | Voice keeps one previous version of its index, and a small edit uses it up (O-5). Unchanged. |
| 0.5 | The kept copy of unreadable Stream scenes and profiles has no way back in the app (O-6). Unchanged. |

### New defect

**SRE-S7 · P3 · Import · `Engine/videoshadows/storage.py` (`backup`, `erase_removed`)**
- **Status:** confirmed by running it through the engine process, not by clicking in the app. It is not a regression. At 41acb81 the same backup was reported as saved although the library was damaged, which was worse.
- **Reproduction:** overwrite 40 KB inside a closed library, past its header (tried at 25%, 50% and 75% of the file). Open it, choose Back Up Library, then Erase Removed Items.
- **Expected:** Studio says that the library is damaged and points to Restore Backup, as it does when the library cannot be opened.
- **Actual:** the library opens, and its list and search work. The backup is refused with "the copy did not pass its check. Try again." Trying again cannot help. Erasing shows "database disk image is malformed".
- **Impact:** the person has no current backup and is not told that the library itself is damaged. It needs disk damage, which is rare. No damaged backup is saved.
- **Correction:** when the copy fails its check, or SQLite reports damage in any action, use the existing damaged-library message and offer Restore Backup.

### Limits, no points taken

- Two Voice saves within about 2 ms can still both succeed. It happened once in 60 pairs at 0 ms and at 2 ms apart, and never at 5, 10 or 20 ms. The copy that lost still holds its edit and is asked at its next save.
- If the engine is killed during a backup, a hidden `.partial` file as large as the library can stay in the chosen folder.
- I drew the conflict banner in light and dark but did not click it in the running app. I read the conflict text of the Quit alert only.

### Recommendation

**Approve for reliability.** I found no P0, P1 or P2 reliability defect. SRE-S7 is worth fixing but need not hold the release.

## Round 4

Checked at 0ac90d2 on branch review/board-1, compared with e4dfff0, with the Round 1 criteria and weights. Round 4 score: **98.5 / 100** (Round 1: 79, Round 2: 96, Round 3: 98). With O-4 below settled by the owner: 99.

Storage errors were simulated. No disk was filled, and no launch job, installed app or saved setting was changed.

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Reason for the change |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Data integrity and atomic writes | 25 | 22 | 24 | 25 | 25 | No regression found. |
| Failure surfacing and resource exhaustion | 20 | 17 | 19.5 | 19.5 | 20 | A damaged Import library is named as damaged, and the message leads to Restore Backup (SRE-S7 fixed). |
| Crash and interrupted-work recovery | 20 | 15 | 19 | 19.5 | 19.5 | A pause and an unfinished erase now survive a killed engine. O-4 remains. |
| Lifecycle: quit, sleep, wake | 10 | 8 | 10 | 10 | 10 | No change found. |
| Backup, migration and rollback | 15 | 9 | 14 | 14 | 14 | O-5 and O-6 remain. |
| Network, timeouts and retry | 5 | 5 | 5 | 5 | 5 | Not tested again. |
| Diagnostics and recovery documentation | 5 | 3 | 4.5 | 5 | 5 | No change found. |
| **Total** | **100** | **79** | **96** | **98** | **98.5** | |

### Results for my assigned corrections

| Item | Result | Evidence |
| --- | --- | --- |
| SS-090 (SRE-S7) | VERIFIED | I overwrote 40 KB at 10%, 35%, 60% and 90% of eight throwaway libraries and used Back Up or Erase through the real engine process. All eight opened, then named the damage at the first action. No bad backup was left. A restore in the same session brought all 15 items back, and the damaged file was kept unchanged. Choosing a damaged backup did not condemn a good library. |
| SS-086 | VERIFIED | Nine simulated failures after the deletion. The command was still offered after a relaunch and after a killed engine, and finishing left no trace. Eight real kills during an erase never left traces without the command. |
| SS-093 | VERIFIED | The engine was killed 0 to 300 ms after Pause, and also while a chosen item ran in a paused queue. After each relaunch the queue was paused, every item waited and an automatic start did nothing. An item that came due stayed, and the background queue started nothing. Resume continued. Pause stopped a background download in 1 second. |
| SS-085 (killed test) | VERIFIED | I killed a real process that used the test helper. The next one removed its folder and left the folder of a live process alone. A link with a dead test's name was removed, but not what it pointed to. See SRE-S8 for a name that is matched too widely. |
| SS-105 | VERIFIED | The complete check removed the probe's two settings files, and its comparison of names found no new file of ours. The script's tests passed in that check. I read the code: only exact names can be removed. A killed script still leaves its files. |
| SS-110 | VERIFIED | The fault was real: at e4dfff0 only switching on checked where the app was. With a stand-in for the launch service, the shipped app switched the queue on, off, and off again after it was moved. A test copy was refused each time and called nothing. |
| SS-111 | VERIFIED | The fault was real: outside an app bundle, Voice took the folder it was started from. It now uses its own test folder. The tests passed, and the shipped app keeps its folder. |
| SS-113 | REOPENED | Copies remain. Of three test copies in the review's build folder, two are no longer needed. One of those was built before SS-100 and would use the person's real folders if opened. So would an older test copy in the workspace's scratch folder. The two release copies of build 24 wait for the owner. This is review housekeeping and costs no points. |

### Remaining deductions (1.5 points)

| Points | Reason |
| ---: | --- |
| 0.5 | The original of a recovered take stays on disk and cannot be removed in the app (O-4). The owner decides. |
| 0.5 | Voice keeps one previous version of its index, and a small edit uses it up (O-5). Unchanged. |
| 0.5 | The kept copy of unreadable Stream scenes and profiles has no way back in the app (O-6). Unchanged. |

### New defect

**SRE-S8 · P4 · Tests · `Tests/StudioTestSupport/StudioTestSpace.swift:28-31` (`makeRoot`)**
- **Status:** confirmed by running the helper. It costs no points and does not affect customers.
- **Reproduction:** put a folder named `studio-tests-2026-results` in the folder that `STUDIO_TEST_ROOT` names. Start any test while no process has the number 2026.
- **Expected:** only folders made by the helper are removed.
- **Actual:** the folder is deleted. The number at the start of any such name is read as a process number.
- **Impact:** a developer who keeps dated results under that name loses them. The name is unlikely.
- **Correction:** remove a folder only if its whole name has the helper's form: the process number, a hyphen and eight hexadecimal digits.

### Limits, no points taken

- A killed test process can leave a Wire or Stream settings file with a test name in the account's Preferences folder. The next run does not remove it (read, not run). That folder still holds 539 such files, all with test names. I counted names only.
- The background queue checks for a pause after each 128 KB. On a nearly stalled link it stops late: at about 640 bytes a second it had not stopped after 30 seconds. The item is still shown as downloading until then.
- Not checked: the running app, real sleep, a really full disk, network retry, a real launch job, and GitHub's run of this commit.

### Recommendation

**Approve for reliability.** I found no P0, P1, P2 or P3 product defect. Remove the leftover test copies named under SS-113.

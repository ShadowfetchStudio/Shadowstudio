# Shadow Studio · Regression report

This file records seven complete local runs. Sections 1 to 9 cover the first, on the first corrections. Section 10 covers the second, on e4dfff0. Section 11 covers the third, on 96ec9c0. Section 14 covers the last four, on 5fb5ffe, 0ac90d2, cc615d0 and e2528bf. Sections 12 and 15 cover GitHub's checks. Section 13 covers two faults in the review's own method.

**The last complete local check is of e2528bf. Every step passed.** Later commits change only `.github/workflows/checks.yml`.

**GitHub:** the run on da980fc passed in every step of both jobs. It is the first that did. Section 15 has each run. a46d52a is newer and is not on GitHub yet.

## The first run

This is a record of one full run on the merged corrections. The records officer ran nothing. The numbers come from the run's summary and logs.

**Run on:** commit 63aaf93, 22 December 2026, 12:07 to 12:20 EST. The reviewers checked 41acb81 in Round 2. It changes only `docs/Guide.md` and `Resources/RESEARCH_RECOVERY.md`.

**Result:** one test failed. Every other step passed. The failure was a missing line in the Guide, and 41acb81 puts it back. The coordinator and the Product Officer each reran the script tests with that change: 29 of 29 passed.

This report does not verify any defect. The named verifiers do that.

## 1. What ran

All of these results are executed. App size is measured.

| Step | Exit | Result |
|---|---:|---|
| Import engine tests (Python) | 0 | 131 run, all passed, 56.1 s |
| Script tests (Python) | 1 | 29 run, 28 passed, **1 failed**, 3.4 s |
| Swift tests | 0 | 1,072 run or skipped: 1,025 passed, 47 skipped, 0 failed |
| Interface tests at design version 15.0 | 0 | 92 run or skipped: 88 passed, 4 skipped, 0 failed |
| Package build and bundle check | Not recorded | `Shadow Studio.app` was built. The check passed for a test signature. App size 601 MB |
| Packaged app probe | 0 | Finished in 44.9 s |
| Packaged engine check | 0 | Speech detection found 1 spoken part in 97.2 s of sound and none in silence |

The app was a debug build with a test (ad hoc) signature. The Import engine was built again for it, with the older VideoShadows Python environment.

## 2. Swift tests

These ran in Xcode's own test runners, which use design version 27.0.

| Tests | Counted | Skipped | Failed |
|---|---:|---:|---:|
| Stream (XCTest) | 354 | 22 | 0 |
| Capture (XCTest) | 123 | 1 | 0 |
| Wire | 45 | 1 | 0 |
| Voice | 173 | 4 | 0 |
| Import, screens | 39 | 0 | 0 |
| Import, core | 35 | 0 | 0 |
| StudioKit | 15 | 0 | 0 |
| App shell | 14 | 1 | 0 |
| Edit | 274 | 18 | 0 |
| **Total** | **1,072** | **47** | **0** |

## 3. Interface tests at the app's design version

`scripts/test-interface.sh` runs these in copies of the test runners stamped 15.0, like the shipped app. Before the corrections, 51 image checks and two Edit timeline tests failed there.

| Tests | Counted | Skipped | Failed |
|---|---:|---:|---:|
| Capture interface | 9 | 1 | 0 |
| Stream experience | 30 | 0 | 0 |
| Stream snapshots | 4 | 0 | 0 |
| Stream accessibility and settings | 5 | 0 | 0 |
| Import drawing | 4 | 0 | 0 |
| Voice meter, engine states and captions | 3 | 0 | 0 |
| Edit studio | 16 | 1 | 0 |
| Edit interface | 21 | 2 | 0 |
| **Total** | **92** | **4** | **0** |

The snapshot tests compare images here. The timeline test for SS-064, goingToTheEndAfterAResizeRevealsThePlayhead, passed at both design versions.

## 4. Packaged app probe

- Every room reported no unnamed controls, no missing items and no clipped items.
- All 8 appearance checks reported the drawn result as correct.
- The six room shortcuts and the room buttons worked.
- The bundled Import engine started.

## 5. The one failure

- **Test:** test_guide_lists_the_tools_that_settings_ask_for, in `scripts/tests/test_documents.py`.
- **Message:** "Python 3.10" was not found in the Guide's table of tools.
- **Cause:** the merge commit 63aaf93 removed the Python row. Wire's own backup no longer needs Python, but its Terminal commands still do.
- **Fix:** 41acb81 adds the row "Run Wire's backup and pruning commands in Terminal", with Python 3.10 or later. It also corrects `Resources/RESEARCH_RECOVERY.md`.
- **State:** the test was right and the Guide was wrong. The test did not change. It passed on rerun.

## 6. Skipped tests

A skipped test is not a pass. The names suggest long runs, special equipment or a disposable disk. The reason for each skip was not checked.

**Stream (22).**

- CapturePipelineTests: testCameraCaptureSchedulingBenchmark.
- FaultSoakTests: testStreamSurvivesInjectedNetworkFaults.
- PublisherIntegrationTests (8): testDecodedLoopbackLatency, testEnduranceMixedMedia, testEnduranceMovingRecording, testExtendedMatrix, testMutedOfflineMixerCost, testSingleDestinationHardwarePresetMatrix, testSoftwareDecodedLoopbackLatency, testSoftwarePresetMatrix.
- RealPipelineStressTests (6): testQuitWhileRecordingAndWhileFinalizingSavesTheWholeTake, testRapidGoLiveStopAndRecordTogglingLeavesNothingBehind, testRecordingOnAFillingVolumeEndsSafelyWhileTheStreamStaysLive, testSleepAndWakeDuringARecordedLiveStream, testStalledDestinationIsDetectedWhileItsPeerKeepsSending, testStalledUplinkIsDetectedAndRecovers.
- Studio3Tests (3): testPublicUpdateMatchesApprovedVersion, testSignedPreviewSwapsOnlyScratchCopies, testUpgradeFixtureReplacesOnlyTestCopyAndKeepsPreviousBundle.
- StudioSnapshotTests: testGenerateStudioScreenshots. It skips at 27.0 and ran in the interface step.
- UplinkLatencyTests (2): testLatencyStaysBoundedOnCongestedUplink, testPublisherRestartAfterCongestion.

**Capture (1).** testKeyControlsHaveAccessibilityLabels. It was skipped in the interface step too.

**Other rooms (24).** concurrentDelivery, crashChild, crashRecovery, deepRangeExportProbe, dragPreviewTimings, editingWhileFitted, fiveCoreJobs, fullDiskCopyLeavesNoPartialProject, fullDiskIsExplainedAndLeavesNothing, importFuzzFolder, largeFeedRefreshAndOfflineReopen, mutatedProjectsAreRejectedOrRender, panTimelineAtFourScales, portableLayoutGeneratesSpeech, renderReviewScreenshots, renderTimingOneShotVersusWarm, replacementPublicationTiming, replayExport, studioEndurance, sustainedEditing, thousandsOfClipsOverHours, volumeDetachedAfterFinalCheckKeepsThePriorExport, volumeDetachedDuringRestoreKeepsBothFiles and workspaceHandoffs.

**Interface step (4).** testKeyControlsHaveAccessibilityLabels, editingWhileFitted, panTimelineAtFourScales and renderReviewScreenshots.

**Left out of the Swift run by its command.** testHardwareGameplayLowMotionBitrateStaysConstant and testSoftwareGameplayLowMotionBitrateStaysConstant, in PublisherIntegrationTests. They are not in the counts above.

## 7. Still open from the package check

- The licence review of x264, x265 and FFmpeg. The distribution gate (SS-025) stays.
- The licence text for SVT-AV1 4.3.0.
- The licence text for CTranslate2.

The check prints these. It does not fail for them.

## 8. Limits of the evidence

- The probe checks Voice and Stream appearance in its own window. Nobody checked those two rooms in a visible window.
- The image comparison does not guard the colour of buttons.
- The run did not use Wire's recovery command inside the packaged engine. The ordinary test covers the command only (SS-021).
- The logs contain errors from the Contacts database. macOS refused the test's access. These are not test failures.

## 9. What was not run

- The full Swift suite on 41acb81. The script tests and the Wire tests were rerun and passed.
- The hosted CI jobs, including the new engine test, bundle check and interface steps.
- A release build with a real signing identity and the hardened runtime.
- Thread Sanitizer.
- The skipped tests in section 6.
- Real VoiceOver.
- Live news, weather and media sites.
- Opening a project package from Finder, and Put Back from the Trash.
- Real sleep during a download or an export.
- A timing of Edit in a release build.
- A listening test of the mixer's speed change (SS-005).
- Wire's open inspector while the Mac changes between light and dark (SS-006).
- The Voice package hash check (SS-041), because it is not done.

Out of scope by the owner's decision: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review by a person, and first-time human users.

## 10. The Round 3 run

**Run on:** commit e4dfff0, 22 December 2026, 15:17 to 15:38 EST. Its product code is the same as a2acaab.

**Result:** every step passed. No test failed. The records officer ran nothing. The numbers come from the run's summary and logs.

The run verifies no defect by itself. The reviewers' results are in `13-DEFECT-REGISTER.md`.

### 10.1 What ran

All of these results are executed. App size is measured.

| Step | Exit | Result |
|---|---:|---|
| Import engine tests (Python) | 0 | 152 run, all passed, 63.9 s |
| Script tests (Python) | 0 | 49 run, all passed, 20.2 s |
| Swift tests | 0 | 1,112 run or skipped: 1,065 passed, 47 skipped, 0 failed |
| Interface tests at design version 15.0 | 0 | 106 run or skipped: 102 passed, 4 skipped, 0 failed |
| Package build and bundle check | Not recorded | `Shadow Studio.app` was built. The check passed for a test signature. App size 596 MB |
| Packaged app probe | 0 | Finished in 54.2 s. All 8 appearance checks were correct. No unnamed, missing or clipped controls |
| Return to Edit, in the probe | 0 | Median 195 ms, limit 300 ms |
| Packaged engine check | 0 | The hidden browser works. Speech detection found 1 spoken part in 97.2 s of sound and none in silence |

The Mac was very busy. The load average was between 264 and 493. The 195 ms shows that the check passed. It is not a fair speed measurement.

### 10.2 Swift tests

| Tests | Counted | Skipped | Failed |
|---|---:|---:|---:|
| Stream (XCTest) | 355 | 22 | 0 |
| Capture (XCTest) | 123 | 1 | 0 |
| Wire | 53 | 1 | 0 |
| Voice | 181 | 4 | 0 |
| Import, screens | 43 | 0 | 0 |
| Import, core | 35 | 0 | 0 |
| StudioKit | 21 | 0 | 0 |
| App shell | 14 | 1 | 0 |
| Edit | 287 | 18 | 0 |
| **Total** | **1,112** | **47** | **0** |

The skipped tests are the same 47 as in section 6. A skipped test is not a pass. The two bitrate tests named in section 6 were left out again.

### 10.3 Interface tests at the app's design version

| Tests | Counted | Skipped | Failed |
|---|---:|---:|---:|
| Capture interface | 9 | 1 | 0 |
| Stream experience | 31 | 0 | 0 |
| Stream snapshots | 4 | 0 | 0 |
| Stream accessibility and settings | 5 | 0 | 0 |
| Import drawing | 6 | 0 | 0 |
| Voice meter, engine states and captions | 3 | 0 | 0 |
| Edit studio | 16 | 1 | 0 |
| Edit interface | 21 | 2 | 0 |
| Edit adjustment (new here) | 6 | 0 | 0 |
| Edit typing keys (new here) | 5 | 0 | 0 |
| **Total** | **106** | **4** | **0** |

### 10.4 What the reviewers ran themselves

Each reviewer ran selected tests and attacks of their own at e4dfff0. None reports a failing product test. These runs overlap, so the numbers must not be added.

| Reviewer | Their runs |
|---|---|
| CTO | 46 Swift and 49 script tests. An engine built from a clean environment. 50 voice packages installed offline |
| Principal Engineer | 197 Swift, 66 engine and 49 script tests. Thread Sanitizer on the changed Edit and Voice code, with nothing reported. 84 forced stops |
| CISO | Selected Swift tests, 33 bundle, document and engine-reuse tests, and 39 engine tests. 205,095 hostile report lines |
| QA | Selected Swift tests, 49 script and 21 engine download tests. The packaged app's launch check |
| UX | 42 Swift tests. Measured pictures and real windows |
| Performance | Selected Swift suites. The speed check on two versions of the app. No fair timing and no soak |
| Reliability | 44 Swift and 38 engine tests. 55 checks of its own. Kills during a backup, a restore and a recording |
| Accessibility | Two batches of selected suites. The contrast scan on altered copies |
| Product | Selected Swift suites, 21 document and guide tests. Import's queue against a slow local server |
| Support | 53 Swift, 44 engine and 21 guide and document tests |

### 10.5 After this run

Corrections for Round 3 were merged up to 7ed82a3. Only the engineers' own runs cover them. They are in `15-CORRECTION-LOG.md`, section 8.4. One of those runs had a failure, in a Stream bitrate test that this run leaves out. It passed when it was run alone.

**Later:** the complete check of 96ec9c0 covers these corrections too. It is in section 11.

### 10.6 Limits and one correction

- **Correction to section 2:** the labels of the two Import rows had been swapped. They are now right. No number changed.
- **This run includes the test behind SS-085.** So does the first run. That test saved settings under the installed app's name.
- The two full-disk tests were not run in Round 3, by rule.
- The logs contain errors from the Contacts database. macOS refused the test runner's access. The CISO found no such request from the app.
- Not run, as before: the hosted CI jobs, a release build with a real signing identity, real VoiceOver, live sites, real sleep, and a fair timing or a soak on a quiet Mac.

## 11. The complete check of 96ec9c0

**Run on:** commit 96ec9c0, 22 December 2026, 17:34 to 17:57 EST. This commit holds Import's Round 3 corrections and both sides of SS-085.

**Result:** every step passed. No test failed. The records officer ran nothing. The numbers come from the run's summary and logs, in the board's evidence folder, round4-studio.

The run verifies no defect by itself. No reviewer has checked the corrections in it.

### 11.1 What ran

All of these results are executed. App size and the listing of the settings folder are measured.

| Step | Exit | Result |
|---|---:|---|
| Import engine tests (Python) | 0 | 181 run, all passed, 107.8 s |
| Script tests (Python) | 0 | 50 run, all passed, 21.7 s |
| Swift tests, without the two bitrate tests | 0 | 1,141 run or skipped: 1,094 passed, 47 skipped, 0 failed |
| The two bitrate tests, alone | 0 | 2 run, both passed |
| Interface tests at design version 15.0 | 0 | 106 run or skipped: 102 passed, 4 skipped, 0 failed |
| Package build and bundle check | Not recorded | `Shadow Studio.app` was built. The check passed for a test signature. App size 596 MB. It still prints the standing notice about the licence review of x264, x265 and FFmpeg |
| Packaged app probe | 0 | Finished in 53.8 s. All 8 appearance checks were correct. No unnamed, missing or clipped controls |
| Return to Edit, in the probe | 0 | Median 238 ms, limit 300 ms |
| Packaged engine check | 0 | The hidden browser works. Speech detection found 1 spoken part in 97.2 s of sound and none in silence |
| Listing of the owner's settings folder | Not recorded | The installed app's own settings file did not change. Section 11.5 has the rest |

The Mac was very busy. The load average was 544 at the start and 288 at the speed check. The median for Return to Edit was 195 ms in Round 3. Neither number is a fair speed measurement.

### 11.2 Swift tests

| Tests | Counted | Skipped | Failed |
|---|---:|---:|---:|
| Stream (XCTest) | 355 | 22 | 0 |
| Capture (XCTest) | 124 | 1 | 0 |
| Wire | 59 | 1 | 0 |
| Voice | 186 | 4 | 0 |
| Import, screens | 52 | 0 | 0 |
| Import, core | 35 | 0 | 0 |
| StudioKit | 28 | 0 | 0 |
| App shell | 15 | 1 | 0 |
| Edit | 287 | 18 | 0 |
| **Total** | **1,141** | **47** | **0** |

The first two rows are 479 XCTest tests, 23 of them skipped. The other rows are 662 Swift Testing tests, 24 of them skipped, so 638 passed. The coordinator's record says that 662 passed. That number includes the skipped tests.

The skipped tests are the same 47 as in section 6. A skipped test is not a pass.

### 11.3 Interface tests at the app's design version

The groups and their numbers are the same as in section 10.3: 106 counted, 4 skipped, 0 failed.

### 11.4 The two bitrate tests

The first two complete runs left out testHardwareGameplayLowMotionBitrateStaysConstant and testSoftwareGameplayLowMotionBitrateStaysConstant. This run executed them by themselves, after the other Swift tests. Both passed. The summary first printed the count of another group of tests. The coordinator corrected that from the log.

### 11.5 The owner's settings folder

The check listed the files with Studio names in the owner's Preferences folder, before and after the run. It took names, sizes and times only. It opened no file.

- The installed app's own settings file did not change. Its size and its time are the same.
- There were 673 files with Studio names before the run and 675 after it.
- Three files with test names were new or changed. All three were written during the probe step. Two are new files that the probe leaves behind (SS-105). The third is the settings file that all test builds share (SS-104).

This listing was too narrow. Section 13.2 explains why.

### 11.6 What is known about the owner's account on 22 December

These facts come from the coordinator's record and from the isolation audit.

- A test added by this review wrote to the installed app's settings (SS-085).
- The documented launch check ran eight times on the owner's real settings (SS-103). Five of those runs were in the board's own baseline script. They have been removed from it.
- One full test run, at about 06:03, used the real home folder. By reading, it could only list the captures folder, which does not exist.
- None of Studio's own data folders exists on this account. The coordinator checked that with counts only. No run that day could therefore have changed a library, a capture or a recording of the owner's.

### 11.7 Limits of the evidence

- The run did not build the tests in release mode. It could not find SS-099.
- The script tests ran without GitHub's own variable. That is why they passed here and failed on GitHub (SS-098).
- The run did not repeat the other steps of GitHub's check. Section 13.1 lists them.
- The logs contain errors from the Contacts database, as before. They are not test failures.
- Not run, as before: a release build with a real signing identity, real VoiceOver, live sites, real sleep, and a fair timing or a soak on a quiet Mac.

## 12. GitHub's checks

The branch `review/board-1` is on GitHub. The main branch there is untouched, and there is no pull request. The checks are in `.github/workflows/checks.yml`. This section covers the first two runs on this branch. **Both failed.** Section 15 has the later ones.

| Commit | Failed after | Failed step | What failed | Steps that passed | Steps that did not run |
|---|---|---|---|---|---|
| 96ec9c0 | 1 min 50 s | "Verify the scripts, guides and signing rules" | 2 of the 50 script tests (SS-098) | Only the set-up steps before it | The three steps after it |
| 22352c6 | 15 min | "Verify application and core workflows" | A Capture test does not compile in release mode (SS-099) | "Verify the scripts, guides and signing rules" and "Verify the import engine" | "Build, sign and check the app bundle" |

SS-098 was corrected in 22352c6, and the step that had failed then passed. The CTO checked that correction by reading in Round 4. SS-099 has been corrected since, and verified.

The step "Verify application and core workflows" has several parts. The record does not say which of them had finished before the failure at 22352c6.

Sections 9 and 10.6 say that the hosted CI jobs were not run. That was true for those runs.

## 13. Two faults in the review's own method

### 13.1 The local check did not repeat GitHub's steps

The board called its local check complete, but it left out part of what GitHub runs. It never built the tests in release mode. It never ran the source count (`scripts/measure.py`), the encoder check, the timeline checks, the editing soak, the quit check, the workflows script or a release package. That is why GitHub found SS-099 and the local check did not.

**What was changed:** the board's check script now has a second part that does all of these. It also runs the script tests a second time, with GitHub's own variable set. Section 14 has its results.

### 13.2 The before-and-after listing was too narrow

The listing in section 11.5 looked only at a fixed list of settings names. A new file with any other name would not have shown. The short, filtered test runs had no listing at all.

**What was changed:** both kinds of run now use one tool. It lists every new name in the owner's Preferences folder. It also compares the launch jobs and the data folders of the two apps that this board reviews, Shadow Studio and ShadowCode. It takes names, sizes and times only.

### 13.3 What was still missing

- A complete check, with the second part and the wider comparison. **Done:** section 14.
- A run on GitHub in which every step passes: see section 15.

The rows are in `14-TEST-MATRIX.md`, section 9.

## 14. The complete checks after the isolation corrections

These checks include the steps that GitHub runs and the wider comparison of the owner's folders. The records officer ran nothing. The numbers come from the summaries and logs. The runs verify no defect by themselves.

| Commit | When (EST) | Result |
|---|---|---|
| 5fb5ffe | 22 December, 20:53 to 21:18 | Every step passed |
| 0ac90d2, the commit of Round 4 | 22 December, 22:18 to 22:42 | Every step passed |
| 76ccc60 | 23 December, from 00:18 | Stopped before the interface tests, because a newer commit replaced it. What had run had passed. It is not counted as a complete check |
| cc615d0 | 23 December, 00:33 to 00:55 | Every step passed |
| e2528bf, the product's last version | 23 December, 03:50 to 04:12 | Every step passed. Section 14.4 |

### 14.1 What ran on cc615d0

All of these results are executed. Sizes, times and the comparison of folders are measured.

| Step | Exit | Result |
|---|---:|---|
| Import engine tests (Python) | 0 | 197 run, all passed, 95.6 s |
| Script tests (Python) | 0 | 74 run, all passed, 28.8 s |
| Script tests with GitHub's own variable set | 0 | 74 run, all passed, 26.7 s |
| Swift tests, without the two bitrate tests | 0 | 1,169 run or skipped: 1,122 passed, 47 skipped, 0 failed |
| The two bitrate tests, alone | 0 | 2 run, both passed |
| Interface tests at design version 15.0 | 0 | 107 run or skipped: 103 passed, 4 skipped, 0 failed |
| Test package and bundle check | Not recorded | Built. App size 596 MB. It prints the standing notice about the licence review |
| Packaged app probe | 0 | Finished in 50.6 s. No unnamed, missing or clipped controls. All 8 appearance checks were correct. It removed its 2 settings files |
| Return to Edit, in the probe | 0 | Median 93 ms, limit 300 ms, load about 6.5 |
| Packaged engine check | 0 | The hidden browser works. Speech detection found 1 spoken part in 97.2 s of sound and none in silence |
| Source count, information file, release build, recording tool | 0 | All four steps passed. The recording tool was built only |
| Encoder check in release mode | 0 | Hardware 2,712 and x264 2,862 kbit/s for a target of 3,000. 150 of 150 pictures, none dropped |
| Four timeline checks | 0 | Plain, with the viewer, with captions and with rapid changes |
| Editing soak, 20 s | 0 | 119 editing cycles. The log has two full rows |
| Quit check and room handoffs | 0 | Both passed |
| Release package | Not recorded | Built and checked, 574 MB. It was never opened |
| The owner's folders | Not recorded | No change to the installed apps' settings, the launch jobs or the library folders. 3,223 names in the settings folder before and after |

### 14.2 Swift tests

| Tests | 5fb5ffe | 0ac90d2 | cc615d0 | Skipped in each | Failed in each |
|---|---:|---:|---:|---:|---:|
| Stream (XCTest) | 356 | 357 | 357 | 22 | 0 |
| Capture (XCTest) | 125 | 125 | 125 | 1 | 0 |
| Wire | 60 | 63 | 63 | 1 | 0 |
| Voice | 186 | 186 | 186 | 4 | 0 |
| Import, screens | 56 | 58 | 65 | 0 | 0 |
| Import, core | 35 | 35 | 35 | 0 | 0 |
| StudioKit | 29 | 29 | 29 | 0 | 0 |
| App shell | 21 | 22 | 22 | 1 | 0 |
| Edit | 287 | 287 | 287 | 18 | 0 |
| **Total** | **1,155** | **1,162** | **1,169** | **47** | **0** |

The skipped tests have the same number as in section 6. A skipped test is not a pass. At 5fb5ffe and 0ac90d2, 184 engine tests and 72 script tests passed. Return to Edit took 127 ms at 5fb5ffe and 95 ms at 0ac90d2.

### 14.3 What this does not cover

- After e2528bf, da980fc and a46d52a change only the GitHub workflow. They were not checked in full on this Mac.
- By the coordinator's log, an interface run just before the commit of bcfc1a0 had no failure: 108 tests counted, 4 of them skipped. Import's layout tests are in it. In the check of cc615d0 they ran with the other Swift tests, in the plain test runner of macOS 27.3.
- Not run: a package with a real signing identity, a real full disk, real VoiceOver, live sites, real sleep, and a soak on a quiet Mac.
- The logs contain errors from the Contacts database, as before. They are not test failures.

### 14.4 What ran on e2528bf

All of these results are executed. Sizes, times and the comparison of folders are measured. The steps are the same as in section 14.1.

| Step | Exit | Result |
|---|---:|---|
| Import engine tests (Python) | 0 | 197 run, all passed, 87.2 s |
| Script tests (Python) | 0 | 74 run, all passed, 28.0 s |
| Script tests with GitHub's own variable set | 0 | 74 run, all passed, 27.8 s |
| Swift tests, without the two bitrate tests | 0 | 1,169 run or skipped: 1,120 passed, 49 skipped, 0 failed |
| The two bitrate tests, alone | 0 | 2 run, both passed |
| Interface tests at design version 15.0 | 0 | 108 run or skipped: 104 passed, 4 skipped, 0 failed |
| Test package and bundle check | Not recorded | Built. App size 596 MB. It prints the standing notice about the licence review |
| Packaged app probe | 0 | Finished in 51.1 s. No unnamed, missing or clipped controls. All 8 appearance checks were correct. It removed its 2 settings files |
| Return to Edit, in the probe | 0 | Median 96 ms, limit 300 ms, load about 11 |
| Packaged engine check | 0 | The hidden browser works. Speech detection found 1 spoken part in 97.2 s of sound and none in silence |
| Source count, information file, release build, recording tool | 0 | All four steps passed. The recording tool was built only |
| Encoder check in release mode | 0 | Hardware 2,706 and x264 2,862 kbit/s for a target of 3,000. 150 of 150 pictures, none dropped |
| Four timeline checks | 0 | Plain, with the viewer, with captions and with rapid changes |
| Editing soak, 20 s | 0 | 111 editing cycles. The log has two full rows |
| Quit check and room handoffs | 0 | Both passed |
| Release package | Not recorded | Built and checked, 574 MB. It was never opened |
| The owner's folders | Not recorded | No change to the installed apps' settings, the launch jobs or the library folders. 3,227 names in the settings folder before and after |

- The Swift groups have the same sizes as at cc615d0. Two more tests of Import's screens are skipped. They now run only in the app's design (SS-114), and the interface step ran them there.
- momentSearchKeyboardCommit passed in both passes (SS-126). StudioKit's 29 tests passed in 18.8 s (SS-127).

## 15. GitHub's checks after the isolation corrections

GitHub's Mac has macOS 27.0.1. The review's Mac has 27.3. From c9a702a on, there are two jobs. "mac" runs the scripts, the engine, the application and the bundle. "rooms" checks Import's page and visits every room in the packaged test app.

| Commit | mac job | rooms job |
|---|---|---|
| 5fb5ffe | Failed in "Verify application and core workflows": SS-114 and SS-115 | Did not exist |
| 0ac90d2 | Failed in the same step. The test program was stopped (SS-114) | Did not exist |
| c9a702a, ac8b8dc, 26f06a4 | Cancelled by the next push | Did not pass |
| 8126071 | Failed in the same step (SS-114) | Failed in all three checks: the page stopped the plain runner, and the visit could not press the Inspector button (test only) |
| b4d6163 | Failed in the same step (SS-114) | Failed in all three checks: the page as before, and the visit missed one button that was in the overflow menu |
| 27c3c80 | Cancelled by the next push, in the same step | Import's page settled in the app's design, and the visit passed. Drawing the page in the plain runner failed (SS-114) |
| bcfc1a0 (run 51276526469) | Failed in the same step, in the interface pass: 1 of 21 tests in Edit's `InterfaceTests`, momentSearchKeyboardCommit (SS-126). The room handoffs and the bundle step did not run | **Passed** |
| 9c7859a (run 51284123262) | Stopped at its limit of 60 minutes, in the same step. Every group that finished had passed. Then StudioKit's tests printed nothing for 28 minutes (SS-127). The interface pass, the room handoffs and the bundle step did not run | **Passed** |
| da980fc (run 51295954091) | **Passed**, in 47 minutes. Section 15.1 | **Passed** |

- a46d52a is newer than da980fc and is not on GitHub yet. It changes only the watcher's clean-up (SS-128).
- In every run that finished, "Verify the scripts, guides and signing rules" and "Verify the import engine" passed.
- Up to 9c7859a, "Build, sign and check the app bundle" had never run in the mac job. Since 9c7859a it also runs when a test has failed, but not when the job is stopped. The rooms job packages the test app with the same script.
- On bcfc1a0, the visit finished in 94 s. Return to Edit took 353 ms there. GitHub's machine is slower, so its limit is 900 ms.
- In the mac job of bcfc1a0, the full Swift pass had no failure, and momentSearchKeyboardCommit passed in it. The same test failed about three minutes later, in the interface pass.
- QA gave half a point back for the passing run of da980fc. The Chief did too, for the tests and for the app package. She then took half a point for SS-127, and her final score is 97.0. The CTO has not scored since that run.

### 15.1 The run on da980fc

Run 51295954091, on 23 December 2026, on macOS 27.0.1. The mac job ran from 09:17:35 to 10:04:15 UTC, and the rooms job from 09:17:33 to 09:30:07 UTC. All results are executed. The records officer took the counts from GitHub's log.

| Step of the mac job | Result |
|---|---|
| Script tests | 74 run, all passed |
| Import engine tests | 197 run, all passed |
| Release-mode checks | Passed. The editing soak finished 48 cycles in 20 s |
| Swift tests, without the two bitrate tests | 1,169 run or skipped: 1,120 passed, 49 skipped, 0 failed |
| Interface tests at design version 15.0 | 108 run or skipped: 104 passed, 4 skipped, 0 failed. momentSearchKeyboardCommit passed in both passes (SS-126) |
| Room handoffs | Passed, in a new project and after a relaunch |
| Release app: build, signing, bundle check and engine check | Passed, for the first time on GitHub. The signature is a test signature |

- **SS-127:** StudioKit's 29 tests finished in 61 seconds. The hang did not come back. There is no sample, and the cause is still unknown. The Chief ruled: P3, open, not blocking. If it happens again, read the sample before starting another run.
- **SS-098, SS-123 and SS-126:** the Chief ruled that this run counts for them. The script tests, the check of the finished app package and the keyboard test passed. They are no longer checked by reading only.

**What this run did not prove:**

- **The timing of the live encoders.** The two bitrate tests passed, but GitHub's log marks the timing of both encoders "unverified", because the runner supplied too few pictures: 93 and 76 of 150. The local check of e2528bf passed it, with 150 of 150.
- **The skipped tests.** Most of them need a switch: long and stress runs, benchmarks, a full disk, a drive that detaches, a forced crash, and real updates. A skipped test is not a pass. The soak, the room handoffs and the tests of Import's page are skipped in the main pass, and passed in their own steps.
- **a46d52a.** GitHub has not run its corrected watcher (SS-128, now P4). At da980fc the tests ended before the 35 minutes, so the fault did not show. The Chief ran the old and new lines herself, in eight combinations, and closed it.

**Is this pass enough? The Chief's ruling:**

- **Yes, for the conditional approval,** which covers only the owner's own use on the owner's own Mac. After da980fc, a46d52a changes one line of the workflow. The rest is review records.
- **No, for a release to other people.** Both jobs must pass on the exact commit that is released.
- If a46d52a is pushed, its run must be read. A failure caused by the product suspends the approval.
- If the product code changes, the full local check must pass again.

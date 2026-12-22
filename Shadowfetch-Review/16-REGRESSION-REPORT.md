# Shadow Studio · Regression report, round 2

This is a record of one full run on the merged corrections. The records officer ran nothing. The numbers come from the run's summary and logs.

**Run on:** commit 63aaf93, 22 December 2026, 12:07 to 12:20 EST. The branch head is now 41acb81. It changes only `docs/Guide.md` and `Resources/RESEARCH_RECOVERY.md`.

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
| Import, core | 39 | 0 | 0 |
| Import, screens | 35 | 0 | 0 |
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

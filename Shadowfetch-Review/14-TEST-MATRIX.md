# Shadow Studio: comprehensive test matrix

Prepared by Reviewer 04, Rebecca Lawson. Companion to `05-QA-REVIEW.md`.

## How to read this

- **Passed**: the named test or probe ran, and the full-suite log or `studio-probe.log` shows it passing. Every test name was read from the test sources or a log.
- **Passed in my targeted run**: a gated test I switched on and ran separately; it is not in the baseline log.
- **Reproduced defect**: I ran the condition and the product code gave the wrong result.
- **Not run**: the behavior can be checked here, but no execution evidence exists. The row either names a gated test or says MISSING.
- **Out of scope**: removed by the owner (real cameras, microphones, live broadcasts and so on). These rows carry no weight.
- A passing test proves only the condition in its row.

Baseline totals: 343 StreamShadows tests with 21 skipped, 118 SnapShadows tests with 1 skipped, and 475 Swift Testing tests across the other modules. There were no failures. The Swift Testing total includes gated tests that reported "skipped". The full suite was a separate coordinator run on the same commit. The packaged-app probe exited 0.

## 1. Launch, rooms and shared behavior

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| Launch and quit | Release build, five times | Baseline launch check | Passed: ready in 0.16 to 0.17 s |
| Room switching | All six rooms, buttons and shortcuts | Packaged-app probe | Passed |
| Labels | Unnamed or clipped controls, 1410 and 1120 points wide | Packaged-app probe | Passed: none found |
| Voice library blocked | Try Again recovers | Packaged-app probe | Passed |
| Handoff | Capture to Edit, project reopens | Packaged-app probe | Passed |
| Handoff | All handoffs, extended | `workspaceHandoffs` (gated) | Not run |
| Permission | Denial survives room changes | `denialInOneRoomSurvivesReentryAndSwitchingRooms` | Passed |
| Quit | Deadline cannot reopen closed rooms | `quitDeadlineCannotReopenClosedRooms` | Passed |
| Release check | Downgrade or changed bytes refused | `testReleaseValidationRejectsDowngradesAndChangedBytes` | Passed |
| Update | Installed copy replaced, previous kept | `testUpgradeFixtureReplacesOnlyTestCopyAndKeepsPreviousBundle` (gated) | Not run |
| Uninstall | What remains and how to remove it | MISSING | Not run |

## 2. Capture

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| Region | Accidental click or tiny drag | `testAccidentalClicksAndTinyDragsNeverCapture` | Passed |
| Region | Escape during a drag | `testEscapeDuringADragDoesNotCaptureOnRelease` | Passed |
| Displays | Mixed scale | `testMixedScaleDisplaysCropOnTheirOwnPixelGrid` | Passed |
| Files | Names follow the pattern | `testFileNamesFollowThePatternAndStaySafe` | Passed |
| Files | Folder missing or disk short | `testUnavailableFolderAndDiskShortage` | Passed |
| Recording | Save drive lost, simulated | `testSaveDriveDisconnectedDuringARecordingStopsWithAPlainReason` | Passed |
| Recording | Low disk | `testLowDiskDuringARecordingStopsAndSavesWhatWasRecorded` | Passed |
| Recovery | Unfinished recording | `testRecoverUnfinishedPublishesPlayablePartialAndPreservesCorruptPartial` | Passed |
| Settings | Upgrade from 0.1 | `testSettingsFromVersion01SurviveTheUpgrade` | Passed |
| Shortcuts | Conflict | `testConflictingShortcutsBecomeInactiveUntilResolved` | Passed |
| Accessibility | Labels | `testKeyControlsHaveAccessibilityLabels` | Not run (skipped); the probe found 31 labels, none missing |

## 3. Import

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| Addresses | Non-web text and duplicates | `addingURLsKeepsOnlyWebAddressesAndDeduplicates` | Passed |
| Engine | Crash and restart | `crashFailsPendingAndRestarts`, `repeatedCrashesEndInFailedState` | Passed |
| Engine | Missing program | `missingExecutableIsAPlainError` | Passed |
| Engine | Ignores quit signals | `stopLeavesNoProcessEvenIfTheEngineIgnoresEOFAndSIGTERM` | Passed |
| Engine | Bundled Python bridge | `talksToThePythonBridge` | Passed |
| Metadata | Extreme values | `hugeMetadataAndInputCannotOverflow` | Passed |
| Captions | Downloaded captions open in Edit | MISSING; QA-S3 repro | Reproduced defect |
| Download | From a public website | MISSING | Not run (review rules allow no network) |

## 4. Wire

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| Feed parsing | Item with media title and description | MISSING; QA-S1 repro | Reproduced defect |
| Feed parsing | Ordinary RSS and Atom | MISSING | Not run |
| Feed dates | Valid date without seconds or weekday | MISSING; QA-S2 repro | Reproduced defect |
| Feed dates | Two-digit year | MISSING; QA-S2 repro | Reproduced defect |
| Freshness | Stale or future-dated items | `staleOrFutureDatedItemsStayOut` | Passed |
| Read state | Persists after reopening | `seenPersistsAcrossReopen` | Passed |
| Offline | Large refresh, then offline reopen | `largeFeedRefreshAndOfflineReopen` (gated) | Passed in my targeted run |
| Damaged library | Bad stored identity | `repairRejectsMalformedPersistedIdentityWithoutReceipt` | Passed |
| Credentials | Damaged file kept | `damagedCredentialsStayIntact` | Passed |
| Weather | Rounding and region units | MISSING; QA-S6 trace | Not run |

## 5. Voice

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| Recording | Input removed mid-take, simulated | `unpluggingTheMicMidTakeSavesTheAudio` | Passed |
| Recording | Quit during a take | `quittingDuringATakeSavesAndListsIt` | Passed |
| Recording | Silence | `silentTakeNeverShowsReady` | Passed |
| Import | Mixed good and bad files | `mixedImportRetainsFailuresAfterSuccess` | Passed |
| Generation | Worker crash | `crashedWorkerReportsFailureAndNextGenerateStartsAFreshOne` | Passed |
| Export | Failure keeps earlier audio | `failedExportPreservesExistingAudio` | Passed |
| Draft | Autosave and restore | `draftAutosavesAfterAPauseAndRestoresAtLaunch` | Passed |
| Import | Fuzzed audio folder | `importFuzzFolder` (gated) | Not run |
| Generation | Real model | `portableLayoutGeneratesSpeech` (gated) | Not run |
| Live microphone | Real device | None applicable | Out of scope |

## 6. Edit

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| Import | Corrupt media | `corruptMediaDoesNotCreateCopies` | Passed |
| Undo | Edits and coalesced sliders | `reversibleEditsAndCoalescedSliders` | Passed |
| Timecode | Frame out of range, then valid | Packaged-app probe; `jumpToTimecodeRecoversWithoutLosingPosition` | Passed |
| Timecode | Comma decimal, "4,5" | MISSING; QA-S4 repro | Reproduced defect |
| Subtitles | Byte-order mark, multi-line, unordered | `importsUTF8BOMMultilineAndUnorderedCues` | Passed |
| Subtitles | Notes, identifiers, positions | `webVTTNotesIdentifiersAndPositionSettings` | Passed |
| Subtitles | Cue containing a blank-looking line | MISSING; QA-S3 repro | Reproduced defect |
| Subtitles | One empty cue; styling tags; entities | MISSING; QA-S3 repro | Reproduced defect |
| Export | Cancel keeps the existing movie | `cancellationPreservesAnExistingMovie` | Passed |
| Export | Destination removed | `destinationRemovedDuringExportIsExplainedAndLeavesNothing` | Passed |
| Export | Full disk | `fullDiskIsExplainedAndLeavesNothing` (gated) | Not run |
| Save | Conflict between two writers | `simultaneousWritersCannotBothCommit` | Passed |
| Projects | Mutated project files | `mutatedProjectsAreRejectedOrRender` (gated) | Passed in my targeted run, 60 rounds |
| Crash | Process killed, then recovery | `crashRecovery` (gated) | Not run |

## 7. Stream

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| Destination | Whitespace and control characters | `testDestinationRejectsInternalWhitespaceControlCharsAndExtractsURLSecrets` | Passed |
| Secrets | Hidden from logs and arguments | `testSecretRedactionInLogs`, `testFFmpegArgumentsHideKeyAndServerQuery` | Passed |
| Reconnect | Capped retries, then stop | `testFiveMinuteWindowKeepsRetryingWithCappedBackoffThenGivesUp` | Passed |
| Encoder | Hardware failure uses software | `testHardwareSessionCreationFailureSwitchesToX264` | Passed |
| Recording | Disk full | `testDiskFullEncoderExitPreservesPartialAndPreviousTake` | Passed |
| Recovery | Interrupted, every container | `testRecoverInterruptedMultiTrackRecordingsInEveryContainer` | Passed |
| Recording name | Non-Gregorian region | MISSING; QA-S5 repro | Reproduced defect |
| Quit | While recording and finalizing | `testQuitWhileRecordingAndWhileFinalizingSavesTheWholeTake` (gated) | Passed in my targeted run |
| Uplink | Local uplink stalls, then recovers | `testStalledUplinkIsDetectedAndRecovers` (gated) | Passed in my targeted run |
| Settings | Light and dark panes | `testSettingsPanesRenderInLightAndDark` | Passed |
| Live broadcast | Real provider | None applicable | Out of scope |

## 8. Presentation and localization

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| All rooms | 1120 points wide, no clipped controls | Packaged-app probe | Passed |
| Wire | Settled light appearance | MISSING; the captured image mixes light and dark | Not run |
| Region formats | Comma decimals and other calendars | MISSING | Not run |
| Spoken VoiceOver review | Person listening | None applicable | Out of scope |

## 9. GitHub's steps, release mode and the owner's folders

Added by the records officer on 22 December 2026, from the coordinator's record. Sections 1 to 8 describe the baseline and are unchanged. Later runs are in `16-REGRESSION-REPORT.md`.

The board's local check left these rows out. Its script now runs all of them, but no result is on record yet. The current commit is 22352c6. The last complete check is of 96ec9c0, without these rows.

Most of these parts belong to one step on GitHub, "Verify application and core workflows". That step failed at 22352c6. The record does not say which parts had finished before the failure. "Not run yet" means that the local check has no result. It is not a pass.

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| Release-mode build with tests | The app and all its tests are built in release mode | `swift build -c release`, then the release-mode tests below | Not run yet on the current commit by the local check. On GitHub it failed at 22352c6, because a Capture test does not compile (SS-099) |
| Script tests | GitHub's own variable is set, as on its runner | `scripts/tests` with `GITHUB_ACTIONS=true` | Not run yet as part of a complete check. By themselves they passed at 22352c6: 51 tests, run by the coordinator, and the same step on GitHub (SS-098) |
| Source count | Production source in a clean checkout | `scripts/measure.py` | Not run yet on the current commit |
| App information file | The file is well formed | `plutil -lint Info.plist` | Not run yet on the current commit |
| Capture, long recording | The recording tool compiles in release mode. Nothing is recorded | `scripts/endurance-recording.sh` with `MODE=build` | Not run yet on the current commit |
| Stream encoders | Both encoders keep their rate and picture order in release mode | `scripts/verify-encoder-rate.sh` | Not run yet on the current commit |
| Edit timeline | Clicks and drags, two made-up movies | `scripts/verify-timeline.sh` | Not run yet on the current commit |
| Edit timeline | The same, with the viewer for 25 seconds | `scripts/verify-timeline.sh` with `CS_VIEWER_SECONDS=25` | Not run yet on the current commit |
| Edit timeline | The same, with captions too | `scripts/verify-timeline.sh` with `CS_TIMELINE_CAPTIONS=1` | Not run yet on the current commit |
| Edit timeline | The same, with captions and rapid viewer changes | `scripts/verify-timeline.sh` with `CS_VIEWER_RAPID=1` | Not run yet on the current commit |
| Edit soak | 20 seconds of editing in release mode. The log must hold at least two full rows | `sustainedEditing` (gated) | Not run yet on the current commit |
| Quit | Eight pairs of quit request and answer | `scripts/verify-quit.sh` | Not run yet on the current commit |
| Handoffs | Capture, Voice, Stream, Import and Wire hand work to Edit in a new project, and again after a relaunch | `scripts/workflows.sh`, which runs `workspaceHandoffs` | Not run yet on the current commit |
| Release package | Built in release mode and checked. It is never opened, because it carries the shipped identity | `scripts/build.sh` with `CONFIGURATION=release` | Not run yet on the current commit |
| The owner's folders | Before and after a run: every new settings name, the launch jobs, the installed apps' settings files, and the data folders of Shadow Studio and ShadowCode | The board's comparison of names, sizes and times | Not run yet on the current commit. A narrower listing ran with 96ec9c0 |

The two bitrate tests, `testHardwareGameplayLowMotionBitrateStaysConstant` and `testSoftwareGameplayLowMotionBitrateStaysConstant`, passed by themselves at 96ec9c0 in debug mode. The encoder row above runs them in release mode.

The five launches in section 1 ("Launch and quit") ran on the owner's real settings (SS-103). They have been removed from the board's script.

## Gated tests and what they leave open

The two signed-update tests are the only tests that replace an installed copy, and neither ran. The disk-image tests cover a real full disk and a volume that detaches during export. The Stream stress tests cover rapid toggling, stalled destinations and simulated sleep. The Voice fuzz test covers damaged audio files, and the Edit crash test covers forced termination. The benchmarks leave speed regressions unguarded in the ordinary suite.

# Shadow Studio · 25 December 2026 · test coverage

| Check | Baseline | Candidate |
|---|---|---|
| Source | `6d3c8c9` | `caae47c` |
| Weighted | 75.30 | 88.80 |
| Chair | 51 | 80 |
| Primary Mac tests | 1,191 listed, 1,141 passed, 49 skipped, 1 failed | 1,199 listed, 1,150 passed, 49 skipped, 0 failed |
| Packaged verifier | Missing wave | Browser, speech and silence passed |
| Additional suites | See record 16 | 199 engine and 82 script tests passed |

No candidate hosted Mac rerun, complete real-model transcription, actual external receiver or physical input endurance trial, VoiceOver session, minimum OS upgrade, or intended signed package and distribution clearance for SS-025.

The matrix below is the intake test design. Use [the results by execution and explicit skips](16-REGRESSION-REPORT.md) for actual coverage. No unlisted device or OS combinations are credited.

# Shadow Studio · QA matrix

At intake the Swift retry reached debug build completion. The packaged verifier failed before speech and browser checks. Initial Python runs had errors and skips. Every workflow below remains pending end-to-end evidence unless an execution record identifies case, revision and outcome. A fixture name denotes a way to test the case.

Use synthetic media in private scratch, debug bundles and isolated receivers only. For each row run new and returning users. Inventory all visible toolbar, menu, context, inspector and Settings controls including every form, picker value and switch. Check keyboard, pointer, VoiceOver, disabled states, empty/loading, boundary and invalid values, repeated clicks, cancel, retry, backgrounding, termination and restoration. Run on Apple silicon macOS 15, 26 and current, at compact and expanded widths, low and normal memory, light/dark/system, increased contrast, reduced motion, long Unicode, right-to-left names and alternate number/date formats. Capture steps, elapsed time, output hashes or decoded frames, focus and persisted state. Record each skip distinctly.

| Case | Exercise | Expected evidence | Coverage route |
|---|---|---|---|
| S01 | Fresh preview, replace, interrupted update, rollback, removal and reinstall | Signed artifact verified separately, tooling health clear, projects intact | scripts/tests/test_build.py, test_bundle.py, isolated device |
| S02 | Setup and retry with unavailable tools, offline, low space or interrupted installation | No partial activation, actionable retry, local work remains possible | FFmpegInstallerTests, EngineIntegrationTests |
| S03 | Rail, menus, keyboard 1–6, inspector, Help, room settings, menu bar and window reopen | Correct room, retained project, independent preferences and focus | probe.sh:69–111, RoomAppearanceTests |
| S04 | Add selected item from all five source rooms via toolbar and shortcut, no selection, stale selection and double submit | Exactly the chosen asset or caption arrives once, private clipboard stays private | WorkspaceTests, StudioInteractionTests, workflows.sh |
| S05 | Capture display/window/area, clipboard/file, denied access, hidden source, missing volume | Correct crop and source, no file for clipboard-only, warnings before loss | CaptureTests, ScreenAccessTests, device |
| S06 | Recording stop, cancel quit, Stop and Save, interrupted write and restart | Decodable saved clip or visible recovery, no false success | quit-stress.py, verify-quit.sh, endurance-recording.sh |
| S07 | Import discovery, invalid URL, queue, pause/cancel, disconnect, retry, duplicate name, restart | No partial library item, recoverable job, original preserved | ClipShadowsTests, Engine/tests, verify-interruptions.py |
| S08 | Frozen engine, real speech fixture, silence and offline browser page | Positive speech, no false silence detection, page title, browser closes | verify-engine.py, initial verifier failure |
| S09 | Wire search, refresh, invalid or empty feed, offline cache, save, restore, menu, caption | Selection survives refresh, exact chosen headline transferred | NewsStoreTests, WireBackupTests, FeedEnduranceTests |
| S10 | Voice library obstruction and retry, draft conflict, script save, reopen recovery | Distinct recovery copy and no overwrite of earlier work | probe.sh, LibrarySafetyTests, DraftAutosaveTests |
| S11 | Voice device denial, take interruption, generation cancel, transcribe, edit, export over previous WAV | Original preserved on damage, full audio decoded and synchronized | TakeRecoveryTests, GenerationLifecycleTests, VoiceExportIntegrityTests |
| S12 | Edit create/open, old schema, missing media, project switch during save, Retry Save, Save a Copy, trash | Correct project and revision restored without silent reset | AutosaveTests, RecoveryTests, ProjectTrashTests |
| S13 | Search media, append via plus/double click, trim, split, move, undo, redo, marker and inspector | Exact timeline order, duration, selection, persisted edits | TimelineTests, ArrangementTests, HistoryTests |
| S14 | Jump by seconds/timecode, invalid frame, end boundary, caption, mix and playback | Correct frame and accessible error, subtitles aligned with sound | probe.sh, SubtitleTests, PlaybackDeliveryTests |
| S15 | Export settings, cancel, low disk, existing destination, reimport output | Prior file survives failure, decode first to last frame, verify A/V and captions | ExportTests, verify-movies.sh, verify-timeline.sh |
| S16 | Open Stream, slate/display, scenes, mixer, schedule, local rehearsal, stop | Navigation never broadcasts, muted slate verified, correct source and audio | probe.sh, StreamShadowsTests, private receiver |
| S17 | Receiver loss, reconnect on/off, encoder stall, concurrent recording, quit and restore | Independent receiver continuity, accurate dropped-frame warning, recording playable | verify-encoder-rate.sh, competing-load, device |
| S18 | Concurrent jobs, repeated room switches, sustained capture, background and wake | Compare load, memory, sync, Edit return and orphan processes with matched baseline | measure.py, edit-return.sh, endurance-recording.sh, leftovers.py |
| S19 | Full Swift, engine, script and debug integration suites on same revision | Each required suite completed with no failures, skips enumerated and examined | swift test, unittest discovery in Engine/tests and scripts/tests, probe.sh, workflows.sh |

---

## Earlier board record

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

Added by the records officer on 22 December 2026 and updated on 23 December. Sections 1 to 8 describe the baseline and are unchanged. All runs are in `16-REGRESSION-REPORT.md`.

The results below are from the complete local check of e2528bf, on macOS 27.3. Later commits change only `.github/workflows/checks.yml`. "GitHub" means its Mac with macOS 27.0.1.

| Feature | Condition | Test | Result |
| --- | --- | --- | --- |
| Release-mode build with tests | The app and all its tests are built in release mode | `swift build -c release`, then the release-mode tests below | Passed |
| Script tests | GitHub's own variable is set, as on its runner | `scripts/tests` with `GITHUB_ACTIONS=true` | Passed: 74 tests. The step also passed on GitHub in each run that reached its end |
| Source count | Production source | `scripts/measure.py` | Passed |
| App information file | The file is well formed | `plutil -lint Info.plist` | Passed |
| Capture, long recording | The recording tool compiles in release mode. Nothing is recorded | `scripts/endurance-recording.sh` with `MODE=build` | Passed |
| Stream encoders | Both encoders keep their rate and picture order in release mode | `scripts/verify-encoder-rate.sh` | Passed: 2,706 and 2,862 kbit/s for a target of 3,000 |
| Edit timeline | Clicks and drags, two made-up movies | `scripts/verify-timeline.sh` | Passed |
| Edit timeline | The same, with the viewer for 25 seconds | `scripts/verify-timeline.sh` with `CS_VIEWER_SECONDS=25` | Passed |
| Edit timeline | The same, with captions too | `scripts/verify-timeline.sh` with `CS_TIMELINE_CAPTIONS=1` | Passed |
| Edit timeline | The same, with captions and rapid viewer changes | `scripts/verify-timeline.sh` with `CS_VIEWER_RAPID=1` | Passed |
| Edit soak | 20 seconds of editing in release mode. The log must hold at least two full rows | `sustainedEditing` (gated) | Passed |
| Quit | Eight pairs of quit request and answer | `scripts/verify-quit.sh` | Passed |
| Handoffs | Capture, Voice, Stream, Import and Wire hand work to Edit in a new project, and again after a relaunch | `scripts/workflows.sh`, which runs `workspaceHandoffs` | Passed |
| Release package | Built in release mode and checked. It is never opened, because it carries the shipped identity | `scripts/build.sh` with `CONFIGURATION=release` | Passed the check with a test signature. A real signature was not tried |
| The owner's folders | Before and after a run: every new settings name, the launch jobs, the installed apps' settings files, and the data folders of Shadow Studio and ShadowCode | The board's comparison of names, sizes and times | Passed: nothing of the installed apps changed |
| Import's page in a small window | Seven arrangements, in the app's design | `ImportLayoutTests`, through `scripts/test-interface.sh import` | Passed on GitHub at 27c3c80, bcfc1a0, 9c7859a and da980fc, and on this Mac |
| Import's page in a small window | macOS 27's design, which the app does not use | The same page in the plain test runner | Passed on macOS 27.3. **Fails on 27.0.1** (SS-114). These tests no longer run in that design |
| Import's columns | Dragged wide at the smallest window size | `ImportLayoutTests` (`widestColumns`, `resized`) and the rooms visit | Passed |
| Import's columns | Inspector widened, hidden, window shrunk, inspector shown | MISSING; QA-S11 repro | Reproduced defect, open (SS-125) |
| Every room on macOS 27.0.1 | The packaged test app, at two window sizes | The rooms visit, `scripts/probe.sh` | Passed on GitHub at 27c3c80, bcfc1a0, 9c7859a and da980fc |
| Find in Timeline by keyboard | Type a search, press the arrow and Return | `InterfaceTests` (momentSearchKeyboardCommit) | Failed once on GitHub, at bcfc1a0, because the test did not wait (SS-126). At 9c7859a it passed three times on this Mac, and again in the check of e2528bf |
| StudioKit's tests | The whole group of 29 | `Tests/StudioKitTests/` | Passed on this Mac and in four runs on GitHub. **Hung once on GitHub**, at 9c7859a. The cause is unknown (SS-127) |
| All GitHub steps in one run | mac job and rooms job | `.github/workflows/checks.yml` | See `16-REGRESSION-REPORT.md`, section 15. No run up to 9c7859a passed in every step |

The two bitrate tests, `testHardwareGameplayLowMotionBitrateStaysConstant` and `testSoftwareGameplayLowMotionBitrateStaysConstant`, passed by themselves in debug mode at 96ec9c0, 5fb5ffe, 0ac90d2, cc615d0 and e2528bf. The encoder row above runs them in release mode.

The five launches in section 1 ("Launch and quit") ran on the owner's real settings (SS-103). They have been removed from the board's script.

## Gated tests and what they leave open

The two signed-update tests are the only tests that replace an installed copy, and neither ran. The disk-image tests cover a real full disk and a volume that detaches during export. The Stream stress tests cover rapid toggling, stalled destinations and simulated sleep. The Voice fuzz test covers damaged audio files, and the Edit crash test covers forced termination. The benchmarks leave speed regressions unguarded in the ordinary suite.

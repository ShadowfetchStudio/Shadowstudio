# Shadow Studio · 25 December 2026 · corrections

**15 newly confirmed** (P0 0, P1 3, P2 7, P3 5). Corrections implemented for 15. Independent verification supports 14 completed corrections within the scope in [record 13](13-DEFECT-REGISTER.md). One additional implementation change passed locally while the associated hosted crash remains open. Reader lifetime and the hosted crash count once. New open P0 0, P1 1 (SS25-03), P2 0, P3 0. No P4 proposal counted as a defect.

The packaged checker can now evaluate actual speech and silence and the engine budgets disk space for decoding. The installer protects the old tool during oversized transfers. A regression test demonstrated premature reader release and passed after the fix. The precise relationship to the hosted signal 11 remains unproven.

| ID | Source commit | Independent verifier | Verification method and result |
|---|---|---|---|
| SS25-01 | `8801e2c` | Rebecca Lawson, Alexander Hayes | ss-verifybase failed. ss-verify1 · one speech region in 97.2 s, silence negative, local browser passed. Locally verified. |
| SS25-02 | `8801e2c` | Nathan Brooks, Alexander Hayes | ss-engine2 and ss-sre-probe · before and after model initialization, reserve callback and invalid duration. Locally verified. |
| SS25-03 | `2ab387f` | Rebecca Lawson | ss-samples-before2 failed, ss-samples passed. Reader lifetime repaired. Hosted signal 11 requires a candidate rerun. Open P1. Lifetime correction verified, hosted crash unresolved. |
| SS25-04 | `8801e2c, caae47c` | Victoria Sterling | ss-scripts4 · reject empty or non-executable engine. CTO also checked malformed metadata. Locally verified. |
| SS25-05 | `c4deb0e` | Alexander Hayes | Hayes thread sanitizer and ss-suite1 · six installer cases, repeated stop after transfer. Locally verified. |
| SS25-06 | `cd13fc7` | Charlotte Bennett, Sophia Mitchell | ss-scripts4, Stream tests and help. Website and manual setup named. No automatic install claimed. Locally verified. |
| SS25-07 | `cd13fc7` | Evelyn Morgan | Source comparison and TN3137. Documentation corrected. No credential migration or new protection guarantee. Locally verified. |
| SS25-08 | `cd13fc7` | Isabella Laurent | Wire and Import before and after renders plus empty and filtered source cases. Locally verified. |
| SS25-09 | `c4deb0e` | Alexander Hayes, Marcus Chen | Declared and chunked limits. Old tool survives oversized transfer. See Hayes transfer evidence. Locally verified. |
| SS25-10 | `cd13fc7` | Amelia Foster | WireRoomTests and AlertsView control bindings. Live rotor pending. Locally verified. |
| SS25-11 | `cd13fc7` | Amelia Foster | Clip InterfaceTests and help bindings for offline and online clips. Locally verified. |
| SS25-12 | `cd13fc7` | Sophia Mitchell | WireRoomTests and Help topic trace. Locally verified. |
| SS25-13 | `cd13fc7` | Evelyn Morgan, Sophia Mitchell | ss-ciso-check and ShellTests · warning persisted in saved report. Locally verified. |
| SS25-14 | `c4deb0e` | Alexander Hayes | Baseline missing-file error after publish. ss-suite1 and sanitized fixture passed. Earlier exact system error not deterministic. Locally verified for exclusive staging and cleanup only. Monitor for recurrence. |
| SS25-15 | `caae47c` | Victoria Sterling, Rebecca Lawson | ss-scripts4 and independent malformed-record fixtures. Both bad metadata and independent notice gaps reported. Locally verified. |

## Focused changes

- 2ab387f Retain the asset reader until a cancelled sample read returns
- 8801e2c Budget speech decoding and test the real frozen Import engine with PCM
- c4deb0e Cap installer transfers and make staging and test teardown single-owner
- cd13fc7 Clarify media setup, empty states, accessibility targets and diagnostic privacy
- caae47c Keep license errors visible and reject unusable engine package metadata

Details, symptoms and reproduction steps appear in [the register](13-DEFECT-REGISTER.md).

---

## Earlier board record

# Shadow Studio · Correction log

Baseline 7e8ded5. The first corrections end at 41acb81. The second round ends at a2acaab. The reviewers checked both at e4dfff0, in Round 3. The corrections made after that check end at 22352c6. The isolation corrections end at 0ac90d2, which the reviewers checked in Round 4. The last corrections end at a46d52a. The records were written on `review/ss-shell`. Compiled from the engineers' records, the reviewers' records, the coordinator's record and the git history. Where a note and a commit disagree, the commit counts. The records officer judged nothing new and ran nothing.

**Result:** The register holds 127 defects in 128 entries. SS-023 and SS-088 are one fault and count once. 106 are verified by running. 14 more are verified by running, with a part checked by reading. One, SS-071, was checked by reading only. **SS-025 is open. It is both a confirmed P2 and an owner's decision.** Its notices are verified. SS-114 is verified for the app's present design only. SS-125 has one path open. SS-127, a test that hung once on GitHub, is open and its cause is unknown. SS-113 is housekeeping of the review and is not finished. SS-062 is partly done, by design. The evidence and limits of each result are in the register.

Sections 1 to 6 describe the first corrections, as recorded at 41acb81. Section 7 describes Round 2. Section 8 describes Round 3, as recorded at 7ed82a3. Section 9 describes what came after that, as recorded at 22352c6. Section 10 describes the isolation corrections and everything after them. The Status lines of sections 2, 9 and 10 are current. The later section counts where they differ.

**Distribution gate:** open. SS-025 is a confirmed open P2, and it needs a licence decision by the owner with a qualified person. The app must not be given to anyone else before that.

**How to read evidence.** *Executed*, *measured* and *traced* have the same meaning as in `13-DEFECT-REGISTER.md`. "Before" means the old code. All before and after results come from the person who made the correction. "None recorded" means the engineer's record names no risk or side effect. It does not mean there is none.

**Why it is the smallest complete fix.** The engineers' records give the cause and the change, but seldom argue size. These lines are the records officer's reading of those records.

## 1. Shared pieces

Commit 50efe4a added three parts to `Sources/StudioKit/`. Several corrections use them.

- `StudioInk`: shared text colours. Stream already used these values, and they did not change.
- `StudioAnnouncer`: speaks one result through VoiceOver.
- `IdleSleepAssertion`: keeps the Mac awake for one job and always releases it.

Tests: sharedInksReadOnEveryRoomBackground, announcerPostsEachResultOnceAndSkipsEmptyText and IdleSleepAssertionTests. Remaining risk: the colour test uses fixed background colours, not drawn pixels. Materials such as `.bar` are not covered.

## 2. Corrections

### SS-001 · P1 · Wire notifications can never be enabled or delivered

- **Status:** Verified by running (Round 2, QA).
- **What changed:** Wire now compares the app with one production identity, in one place. Every room's notice shows. Only Wire's notices open Wire.
- **Why it is the smallest complete fix:** The wrong identity caused every failure, so one comparison is corrected. A test profile still cannot notify.
- **Commits:** 48c1fa5
- **Files:** `Sources/WireShadows/LocalNotifications.swift`, `Sources/WireShadows/Paths.swift`, `Tests/WireShadowsTests/WireNoticeTests.swift`
- **Regression test:** WireNoticeTests: onlyTheShippedAppMayNotify, aFollowedStoryUpdateReachesNotificationCenter, everyRoomsNoticeShowsAndOnlyWiresOpensWire.
- **Before:** Executed: the three named tests failed on the old logic.
- **After:** Executed: they pass, with a stand-in for Notification Center.
- **Remaining risk:** No real notice was posted. Wire's notice handler is installed when Wire opens, so a click that launches the app does not go to the story until then.
- **Side effects:** The same handler had hidden Import's and Stream's notices while the app was in front. Those now show.

### SS-002 · P1 · Backup and maintenance guides point at another app's library

- **Status:** Verified by running (Round 2, QA).
- **What changed:** The guides name `/Applications/Shadow Studio.app` and the `Shadowstudio/Wire` library. `maintenance.py` now accepts the libraries the current app makes. Pruning refuses a path that does not end in `Shadowstudio/Wire`.
- **Why it is the smallest complete fix:** Only the guides and the script they call changed. The script had to change because it refused every current library.
- **Commits:** 5e67574
- **Files:** `Resources/AGENT_HANDOFF.md`, `Resources/API_CONTRACT.md`, `Resources/APPLICATION_RECOVERY.md`, `Resources/CONSUMER_RECOVERY.md`, `Resources/DATA_RIGHTS.md`, `Resources/HISTORY_RETENTION.md`, `Resources/OPERATIONS.md`, `Resources/RESEARCH_LIBRARY.md`, `Resources/RESEARCH_RECOVERY.md`, `Resources/SAVED_SEARCH_ALERTS.md`, `Resources/SOURCE_HEALTH.md`, `Resources/maintenance.py`, `scripts/tests/__init__.py`, `scripts/tests/test_guides.py`, `scripts/tests/wire_library.py`
- **Regression test:** scripts/tests/test_guides.py.
- **Before:** Executed: 7 of 7 guide tests failed.
- **After:** Executed: they pass. Every documented command runs in sh and zsh beside a decoy WireShadows library.
- **Remaining risk:** Commands typed in Terminal still need Python 3.10 or later. The preferences export covers all rooms, and the guides say so.
- **Side effects:** `maintenance.py` had refused every library the current app makes. That fault was not in the register.

### SS-003 · P1 · Photo details can replace a story's headline and summary

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** A story's fields must share the item's own prefix. `content:encoded` and `dc:date` still count.
- **Why it is the smallest complete fix:** The parser dropped prefixes. Keeping them removes the cause without a new parser.
- **Commits:** 5ccde0c
- **Files:** `Sources/WireShadows/RSSClient.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`
- **Regression test:** WireFeedTests: photoDetailsNeverReplaceTheStory, aStoryWithOnlyAPhotoTitleIsNotAStory, atomFeedsWorkWithAndWithoutAPrefix, aStoredStoryKeepsItsOwnWordsAndDate.
- **Before:** Executed: the four named tests failed.
- **After:** Executed: they pass.
- **Remaining risk:** An RSS item whose only date is `atom:updated` becomes undated.
- **Side effects:** None recorded.

### SS-004 · P1 · A restored Import backup cannot be used

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** The engine starts with a damaged library and says so. A bar offers "Restore Backup…". The backup is checked and copied first. It is swapped in at the next engine start, under a lock. The old library goes to "Replaced Library <time>". "Save a Separate Copy…" keeps the old behaviour.
- **Why it is the smallest complete fix:** Both causes had to change: Restore needed an open library, and a restored copy was never the one the app opened. The swap reuses the existing backup check.
- **Commits:** 215e003, 8ec7026
- **Files:** `Engine/videoshadows/background.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/cli.py`, `Engine/videoshadows/maintenance.py`, `Sources/VideoShadowsCore/Models.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Engine/tests/test_restore.py`, `Tests/VideoShadowsCoreTests/EngineClientTests.swift`, `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`, `Tests/VideoShadowsUITests/LibraryRestoreTests.swift`
- **Regression test:** Engine/tests/test_restore.py; LibraryRestoreTests; damagedLibraryStillAllowsRestore; aDamagedLibraryCanBeReplacedByAnEmptyOne.
- **Before:** Executed: 6 failures and 7 errors in 11 Python tests. The Swift test failed the same way.
- **After:** Executed: pass, through the real engine process. Screens viewed in light and dark.
- **Remaining risk:** The app cannot know if a backup exists elsewhere. An empty library has default settings. The message shown after a switch was not captured.
- **Side effects:** One addition: "Start with an Empty Library…". See Decisions. Its Swift test was written with the code, so it has no failing run.

### SS-005 · P2 · The live audio mixer never removes a backlog

- **Status:** Verified by running (Round 2, Reliability).
- **What changed:** Each source trims its own backlog. After 8 seconds at 40 ms or more, it plays 1.04% faster until the delay is just under 40 ms. If the sound is below -48 dBFS it skips a block with a crossfade. Late packets are no longer padded as if they were lost.
- **Why it is the smallest complete fix:** One new file holds the trim. The padding fix is needed because drift with late packets filled the buffer even with a trim. The chosen microphone delay is not touched.
- **Commits:** 911af3d, 75e568f
- **Files:** `Sources/StreamShadows/Services/AudioMixer.swift`, `Sources/StreamShadows/Services/BacklogTrim.swift`, `Tests/StreamShadowsTests/AudioBacklogTests.swift`
- **Regression test:** AudioBacklogTests.
- **Before:** Measured on the real mixer with a simulated clock: 220 ms delay after one 200 ms late delivery (limit 110) and 220 ms worst delay with a fast clock.
- **After:** Measured the same way: 95 ms at 20 seconds, and 85 ms worst delay. The full table is below.
- **Remaining risk:** Sources with longer or rarer hiccups get more silence than before. A source with regular hiccups keeps its delay on purpose. Packets without capture times follow the old rule. Nobody has listened to the speed change.
- **Side effects:** More silence in some cases, as the table shows. The second cause, padding, was not in the register.

Measured on the real mixer with a simulated clock. "Partial" is copied from the engineer's record.

| Run | Limit | Before | After |
|---|---|---:|---:|
| One 200 ms late, delay after 15 s and 20 s | 110 ms at 20 s | 220 and 220 ms | 147 and 95 ms |
| Clock +50 ppm, 60 min, worst delay | 110 ms | 220 ms | 85 ms |
| Clock -50 ppm, 60 min, silent blocks | 9 | 9 | 9 |
| 120 ms late every 3 s, 10 min, silent blocks | 5 | 5 | 5 |
| 120 ms late every 15 s, silent blocks | 15 | 5 | 8, 1 partial |
| 120 ms late every 40 s, silent blocks | 15 | 5 | 8, 1 partial |
| Chosen 200 ms microphone delay kept | Yes | Yes | Yes |

Runs beyond the accepted test, microphone only. The first three got worse.

| Run | Before | After |
|---|---|---|
| 120 ms late every 70 to 120 s, 10 min | 5 silent | 11 silent, 2 partial |
| 200 ms late every 90 s, 10 min | 9 silent | 23 silent, 2 partial |
| 300 ms late every 90 s, 10 min | 14 silent | 38 silent, 2 partial |
| +50 ppm and 120 ms late every 3 s, 60 min | 5,833 silent, 525 ms | 5 silent, 185 ms |
| One 400 ms late, delay 20 s later | 420 ms | 295 ms, and 80 ms by the end of the run |

### SS-006 · P1 · On a light Mac, Wire stays dark with an unreadable inspector, and the probe passes

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** The shell replaces "no preference" with the Mac's current appearance and follows live changes. Wire always asks for an explicit light or dark, also in its sheets and settings. The probe now samples the drawn rail, trailing column and text.
- **Why it is the smallest complete fix:** One explicit value removes the cause. The probe had to change because it passed while the fault was visible.
- **Commits:** 96f84af, b44814d
- **Files:** `Sources/Shadowstudio/StudioProbe.swift`, `Sources/Shadowstudio/StudioSurface.swift`, `Sources/Shadowstudio/Workspace.swift`, `Sources/WireShadows/App.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/LaunchView.swift`, `Sources/WireShadows/MacAppearance.swift`, `Sources/WireShadows/SettingsView.swift`, `Tests/ShadowstudioTests/RoomAppearanceTests.swift`, `Tests/WireShadowsTests/WireAppearanceTests.swift`
- **Regression test:** RoomAppearanceTests; wireIsFullyLightOnALightMacAfterADarkRoom; packaged probe (8 appearance checks).
- **Before:** Executed in a visible window (debug build, isolated home, light Mac): Wire stayed dark for 5 seconds, and Capture and Import showed near-white text on light grey. RoomAppearanceTests gave 7 issues. Measured in Wire: reader luminance 0.019, sidebar text 1.03:1.
- **After:** Executed: the same visible drive shows Wire, Capture and Import light. Tests pass. Measured: reader 0.97, sidebar text 6.32:1.
- **Remaining risk:** Voice and Stream were checked only in the probe. The app was on screen but not frontmost. Wire's open inspector was not checked while the Mac changes between light and dark. The probe's text limit is 3:1.
- **Side effects:** Capture and Import had the same fault, which the register had not recorded.

### SS-007 · P2 · Wire and Voice overwrite each other's appearance setting

- **Status:** Verified by running (Round 2, QA).
- **What changed:** Wire stores its choice under `wireAppearance`. It reads an old lowercase value until it saves its own. It never writes the old key.
- **Why it is the smallest complete fix:** Only one of the two rooms has to move. Voice needed no change.
- **Commits:** 440cec7
- **Files:** `Resources/migrate.py`, `Sources/WireShadows/SettingsStore.swift`, `Tests/WireShadowsTests/NewsStoreTests.swift`
- **Regression test:** wireAndVoiceKeepTheirOwnAppearance, anEarlierWireChoiceIsKept, anApplicationBackupKeepsWiresAppearance.
- **Before:** Executed: the tests failed.
- **After:** Executed: they pass.
- **Remaining risk:** A Wire choice that Voice had already overwritten cannot be recovered. Wire then follows the Mac.
- **Side effects:** The incorrect comment in `Sources/StudioKit/RoomAppearance.swift` was corrected in 50efe4a.

### SS-008 · P2 · Menu shortcuts take text-editing keys while a caption is being typed

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** While an editable text view has focus, it gets the text-editing keys before the menu does. Other keys are untouched.
- **Why it is the smallest complete fix:** One key monitor covers every text field. No menu shortcut had to change.
- **Commits:** 8a1f851
- **Files:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/TypingKeys.swift`, `Tests/ClipShadowsTests/HostedWindow.swift`, `Tests/ClipShadowsTests/TypingKeyTests.swift`
- **Regression test:** TypingKeyTests.
- **Before:** Executed: all 22 checked keys failed in the caption, number and search fields.
- **After:** Executed: they pass.
- **Remaining risk:** The tests use a stand-in menu in a background process. Not tried by hand in the packaged app.
- **Side effects:** None recorded.

### SS-009 · P2 · Problem messages in orange are too faint in light mode

- **Status:** Verified by running (Round 2, UX).
- **What changed:** Problem text uses the shared inks. Orange stays on symbols and washes. The same change covers red and green text.
- **Why it is the smallest complete fix:** Only the colour of words changed. Edit needed nothing: a source search found orange only on symbols there.
- **Commits:** 9479514, 96ed94d, 3535978
- **Files:** `Sources/VideoShadowsUI/Components.swift`, `Sources/VideoShadowsUI/DiscoverView.swift`, `Sources/VideoShadowsUI/InspectorView.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Sources/WireShadows/BackupView.swift`, `Sources/WireShadows/CoverageView.swift`, `Sources/WireShadows/EditorialBriefView.swift`, `Sources/WireShadows/FeedEditorView.swift`, `Sources/WireShadows/FeedListView.swift`, `Sources/WireShadows/GroupRepairView.swift`, `Sources/WireShadows/LaunchView.swift`, `Sources/WireShadows/LibraryView.swift`, `Sources/WireShadows/OperatorControlsView.swift`, `Sources/WireShadows/SettingsView.swift`, `Sources/WireShadows/SourceManagerView.swift`, `Sources/WireShadows/StoryReaderView.swift`, `Tests/VideoShadowsUITests/ImportTextTests.swift`, `Tests/WireShadowsTests/WireContrastTests.swift`
- **Regression test:** vividColoursAreOnlyForSymbolsAndWashes (Wire); problemWordsUseReadableInks (Import); sharedInksReadOnEveryRoomBackground (StudioKit).
- **Before:** Executed (source scan tests): 10 orange text lines in Wire, then 7 red or green ones, and 5 lines in Import. Measured in Wire: red 3.57 and 3.02:1, green 2.22 and 1.88:1.
- **After:** Executed: none left. Measured: at least 4.5:1 on every Wire background.
- **Remaining risk:** Contrast is checked against fixed background colours, not drawn pixels. Materials such as `.bar` are not covered.
- **Side effects:** Red error text and green "Backup verified" titles were also corrected. `EditorialBriefView` had the same fault and was not in the register's list.

### SS-010 · P2 · Finished and failed jobs are not announced in four rooms

- **Status:** Verified by running (Rounds 3 and 4, Accessibility), with two parts of Stream and the engine setup buttons checked by reading.
- **Round 2:** Changed again. See section 7.
- **Round 3:** Changed again. See section 8.
- **What changed:** Voice, Import, Capture and Edit speak one announcement when a job ends. They never speak progress. Capture's preview no longer closes itself while VoiceOver is on.
- **Why it is the smallest complete fix:** All four rooms use one shared announcer from 50efe4a. Each room adds only the point where a job ends.
- **Commits:** b4c0238, 8af2385, f4ed5a1, 3cc0beb
- **Files:** `Sources/ClipShadows/EditorExport.swift`, `Sources/ClipShadows/EditorImport.swift`, `Sources/ClipShadows/EditorSmartTools.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/ProjectTrash.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/SnapShadows/Features/Preview/QuickPreview.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/ImportAnnouncements.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/ClipShadowsTests/JobResultTests.swift`, `Tests/SnapShadowsTests/AccessTests.swift`, `Tests/VideoShadowsUITests/ImportJobTests.swift`, `Tests/VoiceShadowsTests/AnnouncementTests.swift`
- **Regression test:** AnnouncementTests (Voice); ImportJobTests (Import); testEveryFinishedAndFailedCaptureIsAnnouncedOnce (Capture); JobResultTests (Edit).
- **Before:** Executed: nothing was announced, and the tests failed.
- **After:** Executed: they pass, with a recording stand-in.
- **Remaining risk:** Not heard with VoiceOver. Voice's recovery and cancellation announcements have no test. Checking many damaged files in Import speaks once for each file.
- **Side effects:** A package that fails to open may be read twice. See SS-029.

### SS-011 · P2 · Opening Edit freezes the app for about half a second

- **Status:** Verified by running (Round 2, Reliability). Round 2 addition (speed check): Verified by running (Round 3, Performance).
- **Round 2:** Changed again. See section 7.
- **What changed:** The sliders no longer pass a step to macOS, which drew one tick mark for each step. The value is still rounded as before. Arrow keys and VoiceOver move exactly one step.
- **Why it is the smallest complete fix:** The tick marks were the cost, so only they were removed. The step behaviour is kept in the app's own code.
- **Commits:** fefcf36, 6bd6589
- **Files:** `Sources/ClipShadows/InspectorPane.swift`, `Tests/ClipShadowsTests/AdjustmentTests.swift`
- **Regression test:** AdjustmentTests, including slidersHaveNoTickMarks.
- **Before:** Executed: slidersHaveNoTickMarks failed. Measured: first visit 573 to 874 ms, return visit 561 to 879 ms, repeated-visit medians 546 and 571 ms.
- **After:** Executed: tests pass at design versions 15.0 and 27.0. Measured: first visit 119 to 213 ms, return visit 106 to 255 ms, medians 107, 113 and 128 ms.
- **Remaining risk:** The timing used a debug build with a load average of 8 to 25. The "after" build holds all of this branch's Edit fixes. One "before" loop did not finish and has no figure. Timing is not an automatic test. The arrow keys need one hand check with Keyboard Navigation on.
- **Side effects:** The first version had two faults, found and fixed in 6bd6589. See Mistakes.

### SS-012 · P2 · A Voice take is lost from the app if Studio stops mid-recording

- **Status:** Verified by running (Round 2, Principal Engineer). Round 2 addition (kept passage): Verified by running (Round 3, Reliability).
- **Round 2:** Changed again. See section 7.
- **What changed:** When the library opens, takes that are not in the list are copied. The copy's sizes are completed, it is decoded, and it is listed as "Recovered Take" with a date. The original is only read. A file lock marks a take still being recorded.
- **Why it is the smallest complete fix:** It repairs a copy at the next launch, so the recording path gains only the lock.
- **Commits:** d8f8fa9, 7d4303e
- **Files:** `Sources/VoiceShadows/InputCapture.swift`, `Sources/VoiceShadows/Models.swift`, `Sources/VoiceShadows/TakeRecovery.swift`, `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `docs/Guide.md`, `Tests/VoiceShadowsTests/TakeRecoveryTests.swift`, `scripts/tests/test_documents.py`
- **Regression test:** TakeRecoveryTests (5); test_voice_recovery_names_what_the_app_offers.
- **Before:** Executed: no voice was listed.
- **After:** Executed: tests pass. Also run by hand on QA's file from a killed recorder, on an exFAT image: 958,592 frames, source bytes unchanged.
- **Remaining risk:** The passage text is lost, so the transcript is empty. The original stays on disk with no way to remove it in the app. The lock was tested in one process, not two apps. No real microphone was used.
- **Side effects:** None recorded.

### SS-013 · P2 · Voice keeps no previous copy of its index

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** Each save first keeps the index it replaces as `library.json.previous`, if that one is valid and different. An unreadable or missing index offers "Open Previous Version". The unreadable file is kept as `library-unreadable.json`.
- **Why it is the smallest complete fix:** One earlier generation covers the failure. Nothing switches without a click.
- **Commits:** 226c196, 7d4303e
- **Files:** `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `docs/Guide.md`, `Tests/VoiceShadowsTests/LibraryIndexTests.swift`, `scripts/tests/test_documents.py`
- **Regression test:** LibraryIndexTests.
- **Before:** Executed: no previous copy existed.
- **After:** Executed: tests pass.
- **Remaining risk:** One generation only, and small changes use it up. If the older copy cannot be written, the save continues and nobody is told. The new button was not viewed. The tests of the offer have no failing run.
- **Side effects:** None recorded.

### SS-014 · P2 · Edit projects and their copied media cannot be deleted

- **Status:** Verified by running (Round 2, Reliability).
- **What changed:** Projects gains "Move to Trash…" with the size and a confirmation. It then offers to move media that no project uses. Settings shows the library size and "Move Unused Media to Trash…".
- **Why it is the smallest complete fix:** It moves to the Trash and never deletes. The open project is refused. No media moves if any project cannot be read. Original files are never touched.
- **Commits:** 722c972
- **Files:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/ProjectLibrary.swift`, `Sources/ClipShadows/ProjectTrash.swift`, `Sources/ClipShadows/TrashPrompts.swift`, `Sources/ClipShadows/WorkspaceSheets.swift`, `Tests/ClipShadowsTests/ProjectTrashTests.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Regression test:** ProjectTrashTests (6).
- **Before:** No such action existed, so there is no failing run.
- **After:** Executed: tests pass for shared files, put back, full disk, open project, late reuse, links and foreign names.
- **Remaining risk:** The tests use a stand-in Trash folder. Finder's Put Back was not tried. Files in the Trash have generated names. Media just removed from a project stays until its previous save moves on and the project is reopened.
- **Side effects:** None recorded.

### SS-015 · P2 · "Go Live" opens a room in Edit and starts a broadcast in Stream

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** The button in Edit now says "Open Stream" and has the standard style. The README and Guide match (cf096fc).
- **Why it is the smallest complete fix:** Only the wording and style changed. The review setting is unchanged.
- **Commits:** 69b0247
- **Files:** `Sources/Shadowstudio/StudioProbe.swift`, `Sources/Shadowstudio/StudioSurface.swift`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression test:** editOffersStreamWithoutSayingGoLive; packaged probe.
- **Before:** Executed: the test failed.
- **After:** Executed: it passes. The probe now fails if "Go Live" appears outside Stream.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-016 · P2 · No app-wide support report and no uninstall help

- **Status:** Report privacy: Verified by running (Round 2, CISO). The rest: Verified by running (Round 3, Support), with the removal steps partly checked by reading.
- **What changed:** Help > Save Support Report writes one text file for the whole app. Words outside a fixed list become [hidden]. Nothing is sent. Help > Remove Shadow Studio opens a Guide section with the real locations.
- **Why it is the smallest complete fix:** One small status file for each room feeds one report. Removal is explained and not automated, so it deletes nothing.
- **Commits:** 08252fc
- **Files:** `Sources/ClipShadows/SupportStatus.swift`, `Sources/Shadowstudio/StudioProbe.swift`, `Sources/Shadowstudio/SupportReport.swift`, `Sources/Shadowstudio/Workspace.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/StreamShadows/SupportStatus.swift`, `Sources/VoiceShadows/SupportStatus.swift`, `Sources/WireShadows/SupportStatus.swift`, `docs/Guide.md`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression test:** ShellTests: supportReportCoversEveryRoomAndHidesPrivateText, supportReportIsWrittenOnlyToTheChosenFile, supportLogIsBoundedAndSkipsRepeats, roomBannersReachTheReport.
- **Before:** New feature, so there is no failing run.
- **After:** Executed: tests pass.
- **Remaining risk:** The save panel was not driven. Hiding words removes some useful detail. The Guide link works only after the Guide is pushed. The removal steps were checked against the source, not carried out.
- **Side effects:** The Guide also gained Import library recovery.

### SS-017 · P2 · Valid feed dates are rejected or read as the year 26

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** Wire reads mail and web dates with an optional weekday, seconds and zone, and with two-digit years.
- **Why it is the smallest complete fix:** Only the date reader changed. Invalid dates still stay undated.
- **Commits:** 5ccde0c
- **Files:** `Sources/WireShadows/Models.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`
- **Regression test:** validDatesAreRead, shortYearsAndPlainDays, invalidDatesStayUndated.
- **Before:** Executed: 16 of 26 valid dates were dropped, and 26 was read as the year 26.
- **After:** Executed: tests pass.
- **Remaining risk:** The system parser still accepts an impossible day with a time, such as 2026-02-30T10:00:00Z.
- **Side effects:** None recorded.

### SS-018 · P2 · Ordinary subtitle files are refused or show markup

- **Status:** Verified by running (Round 2, Support).
- **What changed:** Edit reads automatic captions, tags, word times and entities. Empty cues are skipped and counted.
- **Why it is the smallest complete fix:** The existing reader was extended. Files that are not subtitles are still refused, with a reason.
- **Commits:** 86090bb
- **Files:** `Sources/ClipShadows/EditorSubtitles.swift`, `Sources/ClipShadows/SubtitleFile.swift`, `Tests/ClipShadowsTests/SubtitleTests.swift`
- **Regression test:** SubtitleTests.
- **Before:** Executed: 5 new tests failed with 11 issues.
- **After:** Executed: they pass.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-019 · P2 · Wire's parsing, notices and settings have almost no tests

- **Status:** Verified by running (Round 2, Reliability).
- **What changed:** Wire gained tests for the areas the reviewers named.
- **Why it is the smallest complete fix:** The tests follow the corrected faults. Existing Wire tests stay, with one settings key renamed.
- **Commits:** f665608, 48c1fa5, 5ccde0c, b44814d, b011533, 9479514
- **Files:** `Tests/WireShadowsTests/WireAppearanceTests.swift`, `Tests/WireShadowsTests/WireBackupTests.swift`, `Tests/WireShadowsTests/WireContrastTests.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`, `Tests/WireShadowsTests/WireNoticeTests.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`
- **Regression test:** Six new suites, 32 tests: feeds 10, notices 6, settings, names, dates, shortcuts and weather 8, backup 4, appearance 1, contrast 3.
- **Before:** Executed: 42 tests on the old logic gave 100 issues.
- **After:** Executed: 45 run, 44 passed, 1 opt-in test skipped.
- **Remaining risk:** The notice tests use a stand-in for Notification Center.
- **Side effects:** None recorded.

### SS-020 · P2 · An older Agent News Bot library is never found

- **Status:** Verified by running (Round 2, QA).
- **What changed:** Wire looks for the older library where Agent News Bot kept it.
- **Why it is the smallest complete fix:** One path changed. It had looked inside Wire's own support folder.
- **Commits:** 4976538
- **Files:** `Sources/WireShadows/Paths.swift`
- **Regression test:** theOlderLibraryIsFoundWhereAgentNewsBotKeptIt.
- **Before:** Executed: the test failed.
- **After:** Executed: it passes, with a made-up library.
- **Remaining risk:** Not tried with a real older library.
- **Side effects:** None recorded.

### SS-021 · P2 · Wire backup and import need a separate Python

- **Status:** Verified by running (Round 2, Reliability).
- **What changed:** The bundled engine gained `--wire-recovery`. It runs only the `migrate.py` shipped beside it. Wire tries it first and an installed Python second.
- **Why it is the smallest complete fix:** It reuses the Python already in the app and the existing migration script.
- **Commits:** b011533, 41acb81
- **Files:** `Engine/videoshadows/enginehost.py`, `Resources/RESEARCH_RECOVERY.md`, `Sources/WireShadows/BackupView.swift`, `Sources/WireShadows/GuideView.swift`, `Sources/WireShadows/MigrationCoordinator.swift`, `Sources/WireShadows/SettingsView.swift`, `docs/Guide.md`, `Tests/WireShadowsTests/WireBackupTests.swift`
- **Regression test:** WireBackupTests, including backupAndRestoreUseTheBundledEngine.
- **Before:** Executed: the test failed.
- **After:** Executed: with an engine built from the branch and no Python on the path, Wire made, verified and restored a backup.
- **Remaining risk:** It needs a rebuilt engine. The ordinary test run covers the command, not the packaged engine. The round 2 package has a rebuilt engine, but that run did not use its Wire command. Commands typed in Terminal still need Python 3.10 or later.
- **Side effects:** The engine's entry file changed, which the Import group owns.

### SS-022 · P2 · The app states a false network boundary, and its privacy document covers one room

- **Status:** Verified by running (Round 3, CISO).
- **Round 2:** Changed again. See section 7.
- **What changed:** `PRIVACY.md` replaces `WirePrivacy.md` and covers every room. Import's statement now speaks only for Import and names what it contacts.
- **Why it is the smallest complete fix:** The false sentence and the one-room document were the defect. No network behaviour changed.
- **Commits:** cf096fc, 3535978, 82ea51d
- **Files:** `README.md`, `Resources/PRIVACY.md`, `Resources/WirePrivacy.md`, `Sources/StudioKit/StudioSupport.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `docs/Guide.md`, `Tests/StudioKitTests/SupportTests.swift`, `Tests/VideoShadowsUITests/ImportTextTests.swift`, `scripts/tests/test_documents.py`
- **Regression test:** test_privacy_covers_every_room, test_import_does_not_speak_for_the_whole_app; supportLinksBelongToTheMergedApplication; thePrivacyStatementCoversImportOnly.
- **Before:** Executed: 2 failures and 3 errors in test_documents, for this defect and SS-039, SS-042 and SS-057 together. The Import statement test failed.
- **After:** Executed: they pass.
- **Remaining risk:** supportLinksBelongToTheMergedApplication has no recorded failing run.
- **Side effects:** Two groups wrote an Import sentence. 82ea51d leaves one.

### SS-023 · P2 · Import support reports keep addresses and credentials they promise to remove

- **Status:** Verified by running (Round 4, CISO and Performance).
- **Round 2:** Changed again. See section 7.
- **Round 3:** Reopened. See section 8.
- **After Round 3:** Corrected. See section 9.
- **What changed:** Addresses become the site name. Credential fields and lines are removed. The file is private to the user. The report is shown before it is saved.
- **Why it is the smallest complete fix:** It extends the existing removal step and adds one preview.
- **Commits:** 642fec9
- **Files:** `Engine/videoshadows/bridge.py`, `Engine/videoshadows/runtime.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Engine/tests/test_report.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression test:** Engine/tests/test_report.py; supportReportIsShownBeforeItIsSaved.
- **Before:** Executed: 17 private markers survived. Measured: file mode 0644.
- **After:** Executed: none survived. Measured: 0600. Screens viewed in light and dark.
- **Remaining risk:** Free text with no recognisable shape, such as a name in an error, can remain. The preview is the safeguard.
- **Side effects:** None recorded.

### SS-024 · P2 · Tested bundles are signed differently from shipped ones, and no committed check covers the result

- **Status:** Verified by running (Round 2, QA) for local signing. Checked by reading (Round 2, QA) for release signing.
- **What changed:** One committed script signs and checks every bundle. Test builds carry the release entitlements without the hardened runtime. Exceptions to library validation are refused.
- **Why it is the smallest complete fix:** It moves the existing rules into the repository. It adds no release step.
- **Commits:** 1e616a0, 659f4bb
- **Files:** `.github/workflows/checks.yml`, `README.md`, `Resources/Engine.entitlements`, `scripts/build.sh`, `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression test:** scripts/tests/test_bundle.py (10).
- **Before:** No failing run on the old code.
- **After:** Executed: tests pass, and a real debug bundle passed the check and the probe. Build 24 passed every signature, entitlement and stamp rule. It failed only for the missing notice index, an unused library and a missing package record.
- **Remaining risk:** The release branch was tested with recorded commands, never a real identity. The outside release tool does not use this script yet. The CI job has not run on GitHub.
- **Side effects:** Commits cf096fc to 659f4bb cannot build the app bundle. See Mistakes.

### SS-025 · P2 · x264, x265 and FFmpeg ship without notices

- **Status:** Open, a confirmed P2 and an owner's decision: the licence question for x264, x265 and FFmpeg. Notices: Verified by running (Round 2, CISO).
- **Round 2:** The missing licence texts are SS-067. See section 7.
- **What changed:** The app ships an entry and licence text for each compiled library and helper. The bundle check fails if one is missing.
- **Why it is the smallest complete fix:** The old collector read only Python details, so it gained a list of compiled libraries. No library was replaced, because that is a licence decision.
- **Commits:** f20266a, 1e616a0
- **Files:** `Engine/third_party.py`, `Licenses/Native/index.json`, `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression test:** test_engine_contents; test_a_missing_notice_text_fails.
- **Before:** No failing run on the old code. Build 24 fails the new check.
- **After:** Executed: tests pass. The round 2 package passed the check.
- **Remaining risk:** The licence decision is open. FFmpeg's libraries load x264 and x265, which use the GPL. The licence texts for SVT-AV1 and CTranslate2 are still missing. The check prints both but does not fail.
- **Side effects:** None recorded.

### SS-026 · P2 · The release engine is built from another project's environment

- **Status:** Verified by running (Round 2, Reliability). Round 2 addition (clean engine build): Verified by running (Round 3, CTO).
- **Round 2:** Changed again. See section 7.
- **What changed:** The build compares every package with the locks, leaves out modules that are not locked and records what it used.
- **Why it is the smallest complete fix:** It checks the existing environment and does not download a new one.
- **Commits:** f20266a
- **Files:** `Engine/build-tools-lock.txt`, `Engine/environment.py`, `Engine/packaging/engine.spec`, `scripts/build-engine.sh`, `scripts/tests/test_engine_environment.py`
- **Regression test:** test_engine_environment.
- **Before:** Written after the code, so no failing run. The first engine rebuild stopped on packages that were not locked.
- **After:** Executed: tests pass and the second rebuild succeeded.
- **Remaining risk:** The environment used was still the old VideoShadows one, in round 2 too. A clean one needs a download. The check compares versions, not file contents.
- **Side effects:** None recorded.

### SS-027 · P2 · The Import engine has no Python tests here

- **Status:** Verified by running (Round 2, QA).
- **What changed:** The original engine tests that still apply were ported. CI now runs them.
- **Why it is the smallest complete fix:** No new dependency. Tests for Qt, whisper.cpp speech and HLS were not ported.
- **Commits:** e00ccb2, 3d5af6c, 63aaf93
- **Files:** `.github/workflows/checks.yml`, `Engine/tests/support.py`, `Engine/tests/test_bridge.py`, `Engine/tests/test_cli.py`, `Engine/tests/test_discovery.py`, `Engine/tests/test_download.py`, `Engine/tests/test_library.py`, `Engine/tests/test_migration.py`, `Engine/tests/test_report.py`, `Engine/tests/test_storage.py`
- **Regression test:** Engine/tests/ (131 tests with those of other defects).
- **Before:** No Python tests existed here. The ported tests pass on the old code, so they have no failing run.
- **After:** Executed: 131 passed. Five deliberate faults were tried in a throwaway copy. Four were caught, and the fifth is caught after 3d5af6c.
- **Remaining risk:** Not run in hosted CI. Media and browser tests skip without notice if their tools are missing.
- **Side effects:** None recorded.

### SS-028 · P2 · The test runner draws a different control style from the shipped app

- **Status:** First correction: Checked by reading and by viewing pictures (Round 2, UX). Round 2 addition (two added suites): Verified by running (Round 3, CTO).
- **Round 2:** Changed again. See section 7.
- **What changed:** `scripts/test-interface.sh` runs the interface tests in copies of the test runners stamped with the app's design version, 15.0. The 28 reference images in `docs/images` were recorded again at 15.0.
- **Why it is the smallest complete fix:** It stamps copies of the runners and leaves the app's design version alone.
- **Commits:** aa91af0, 978df6d
- **Files:** `.github/workflows/checks.yml`, `README.md`, `Sources/StreamShadows/UI/Components/InspectorSidebar.swift`, `scripts/test-interface.sh`, `Tests/StreamShadowsTests/StudioSnapshotTests.swift`
- **Regression test:** scripts/test-interface.sh; StudioSnapshotTests.
- **Before:** Executed at 15.0 with the first runner: 51 image checks and two Edit timeline tests failed. All passed at 27.0.
- **After:** Executed: the whole script passes in round 2.
- **Remaining risk:** The image comparison does not guard the colour of buttons. The test window uses an undocumented AppKit method, in test code only.
- **Side effects:** It exposed two app faults. A Stream destination card opened from Quick Actions stayed below the edge, fixed in aa91af0. The other is SS-064. The snapshot test also makes macOS try to open the user's Contacts database. See Side effects.

### SS-029 · P2 · Opening a project package does not show Edit

- **Status:** Verified by running (Round 2, QA).
- **What changed:** Opening a project package selects Edit first and then opens it. Failures appear in an alert for the whole app.
- **Why it is the smallest complete fix:** The handler moved from the hidden Edit room to the shell. How a package is read did not change.
- **Commits:** 0094c2e
- **Files:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/Shadowstudio/StudioSurface.swift`, `Sources/Shadowstudio/Workspace.swift`, `Tests/ShadowstudioTests/PackageOpenTests.swift`
- **Regression test:** PackageOpenTests.
- **Before:** Executed: 9 issues.
- **After:** Executed: pass for valid and damaged packages from Edit, Wire and Stream, and with a busy editor.
- **Remaining risk:** Not opened from Finder itself, nor from Capture, Import or Voice. VoiceOver may read a failure twice.
- **Side effects:** None recorded.

### SS-030 · P2 · Small secondary text in Capture is too faint

- **Status:** Verified by running (Round 2, Performance).
- **What changed:** The small text in Capture uses the shared secondary ink.
- **Why it is the smallest complete fix:** Only text that measured too faint changed.
- **Commits:** f4ed5a1
- **Files:** `Sources/SnapShadows/Features/MenuBar/CapturePopover.swift`, `Tests/SnapShadowsTests/AccessTests.swift`
- **Regression test:** testSmallTextInCaptureIsReadable (drawn pixels).
- **Before:** Measured: 3.36 to 3.98:1 in light mode.
- **After:** Measured: at least 4.5:1.
- **Remaining risk:** Not checked with Increase Contrast on.
- **Side effects:** None recorded.

### SS-031 · P3 · The app is stamped with SDK 15.0 by accident

- **Status:** Verified by running (Round 2, Performance).
- **What changed:** Design version 15.0 is recorded and checked on every bundle.
- **Why it is the smallest complete fix:** The app was not moved to another version. The choice is now deliberate and guarded.
- **Commits:** 1e616a0
- **Files:** `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression test:** test_another_design_version_fails.
- **Before:** No failing run is recorded.
- **After:** Executed: the test passes.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-032 · P3 · Unreadable Stream scenes or profiles are silently replaced

- **Status:** Verified by running (Round 2, Principal Engineer). Round 2 addition (Guide text): Verified by running (Round 3, Principal Engineer).
- **Round 2:** Changed again. See section 7.
- **What changed:** Scenes and profiles are read one at a time. If one fails, the original data is kept once under `scenePresets.unreadable` or `profiles.unreadable`, and a banner says so.
- **Why it is the smallest complete fix:** The stored format is unchanged, and loading does not rewrite the list.
- **Commits:** 1cbde41
- **Files:** `Sources/StreamShadows/ViewModels/StreamViewModel.swift`, `Tests/StreamShadowsTests/UnreadableListTests.swift`
- **Regression test:** UnreadableListTests (4).
- **Before:** Executed: 17 failures in three tests.
- **After:** Executed: all four pass.
- **Remaining risk:** No button restores the copy. The notice goes after the next edit.
- **Side effects:** None recorded.

### SS-033 · P3 · The Import engine writes to a library from a newer version

- **Status:** Verified by running (Round 2, QA).
- **What changed:** Import refuses a library from a newer version before it writes anything.
- **Why it is the smallest complete fix:** One read-only check before opening.
- **Commits:** 3db3621
- **Files:** `Engine/videoshadows/storage.py`, `Engine/tests/__init__.py`, `Engine/tests/support.py`, `Engine/tests/test_storage.py`
- **Regression test:** Engine/tests/test_storage.py.
- **Before:** Executed: 3 of 10 tests failed.
- **After:** Executed: they pass.
- **Remaining risk:** Builds already shipped do not check.
- **Side effects:** None recorded.

### SS-034 · P3 · Voice drops data written by a newer version

- **Status:** Verified by running (Round 2, Reliability).
- **What changed:** Voice's index carries version 1. A higher or unknown version is refused on open and on save.
- **Why it is the smallest complete fix:** One version field. Older files without it still open.
- **Commits:** 226c196
- **Files:** `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/VoiceShadowsTests/LibraryIndexTests.swift`
- **Regression test:** aNewerIndexIsNeverChanged, savedIndexesCarryAVersion.
- **Before:** Executed: the newer file was rewritten.
- **After:** Executed: tests pass and the bytes are unchanged.
- **Remaining risk:** Builds already shipped do not check. Future builds must raise the version when they add data.
- **Side effects:** None recorded.

### SS-035 · P3 · CI actions and FFmpeg are not pinned

- **Status:** Verified by running (Round 2, QA).
- **What changed:** CI actions are pinned to exact commits: checkout v7.0.1 and setup-python v7.1.0. The FFmpeg version is written to the job summary.
- **Why it is the smallest complete fix:** It uses commits already recorded in the owner's other repositories.
- **Commits:** 659f4bb
- **Files:** `.github/workflows/checks.yml`, `scripts/tests/test_workflows.py`
- **Regression test:** scripts/tests/test_workflows.py.
- **Before:** Executed: 2 tests failed.
- **After:** Executed: they pass.
- **Remaining risk:** The pins were not checked against GitHub. These versions have not run in this workflow.
- **Side effects:** The actions moved up from v5 and v6.

### SS-036 · P3 · Replacing a voice clip on an exFAT drive fails with the wrong advice

- **Status:** Verified by running (Round 2, Reliability).
- **What changed:** When a drive cannot replace an export, Voice says to export with a new name.
- **Why it is the smallest complete fix:** Two error codes get their own message. Others are unchanged.
- **Commits:** b78eca3
- **Files:** `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/VoiceShadowsTests/VoiceExportIntegrityTests.swift`
- **Regression test:** unsupportedReplacementExplainsWhatToDo.
- **Before:** Executed: wrong advice for both codes.
- **After:** Executed: the test passes. Confirmed by hand on an exFAT image, with the original intact.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-037 · P3 · Import drops the HttpOnly flag from cookies

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** The HttpOnly flag is kept when cookies are converted for the inspection browser.
- **Why it is the smallest complete fix:** Only the conversion changed.
- **Commits:** 8f65313, bb2da09
- **Files:** `Engine/videoshadows/downloader.py`, `Engine/videoshadows/runtime.py`, `Engine/tests/test_network.py`
- **Regression test:** test_network.py CookieTests.
- **Before:** Executed: the flag was missing (KeyError).
- **After:** Executed: the tests pass.
- **Remaining risk:** yt-dlp does not report the flag for cookies it reads from a browser. Those pass without it.
- **Side effects:** None recorded.

### SS-038 · P3 · Downloads send the full page address to the media host

- **Status:** Verified by running (Round 2, QA).
- **What changed:** Media hosts receive only the page's origin. Nothing is sent from HTTPS to HTTP.
- **Why it is the smallest complete fix:** One value sent to media hosts is shortened. The stored page address is unchanged.
- **Commits:** bb2da09
- **Files:** `Engine/videoshadows/downloader.py`, `Engine/tests/test_network.py`
- **Regression test:** test_network.py, with loopback servers.
- **Before:** Executed: the full address arrived, also after redirects.
- **After:** Executed: only the origin arrives.
- **Remaining risk:** If yt-dlp follows an HTTPS to HTTP redirect itself, the origin may still be sent. Hosts that need the full address will refuse. Not tested on real sites.
- **Side effects:** None recorded.

### SS-039 · P3 · There is no private way to report a vulnerability

- **Status:** Verified by running (Round 4, CISO), with the page checked by reading.
- **Round 3:** Reopened. See section 8.
- **What changed:** `SECURITY.md` gives a private route for reports, and Help links to it.
- **Why it is the smallest complete fix:** One document and one menu item.
- **Commits:** cf096fc, 7ff7053
- **Files:** `SECURITY.md`, `Sources/Shadowstudio/Workspace.swift`, `Sources/StudioKit/StudioSupport.swift`, `Tests/StudioKitTests/SupportTests.swift`, `scripts/tests/test_documents.py`
- **Regression test:** test_security_reports_have_a_private_route; supportLinksBelongToTheMergedApplication.
- **Before:** Executed: see SS-022 for the shared failing run.
- **After:** Executed: the tests pass.
- **Remaining risk:** It is not known whether private reports are switched on in GitHub. The Help item was compiled, not clicked.
- **Side effects:** The first text promised a reply within seven days. 7ff7053 removed it.

### SS-040 · P3 · Removed Import history cannot be erased

- **Status:** Verified by running (Round 2, Reliability). Round 2 addition (failure messages): Verified by running (Round 3, Reliability).
- **Round 2:** Changed again. See section 7.
- **What changed:** The Queue menu gains "Erase Removed Items…" with a confirmation. It erases records, transcripts, excerpts and partial files.
- **Why it is the smallest complete fix:** Remove still hides an item, as before. Erasing is a separate, confirmed step.
- **Commits:** 3cec9b0
- **Files:** `Engine/videoshadows/bridge.py`, `Engine/videoshadows/maintenance.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Engine/tests/test_erase.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression test:** Engine/tests/test_erase.py; removedItemsCanBeErased.
- **Before:** Executed: the engine did not know the command.
- **After:** Executed: no trace remains in the database files. Screens viewed in light and dark.
- **Remaining risk:** Earlier backups and downloaded files are kept, and the message says so.
- **Side effects:** None recorded.

### SS-041 · P3 · Voice packages are installed without hash checks

- **Status:** Verified by running (Round 3, CTO).
- **Round 2:** Corrected then. See section 7.
- **What changed:** Nothing. The code is untouched.
- **Why it is the smallest complete fix:** Not applicable.
- **Commits:** None
- **Files:** None
- **Regression test:** None.
- **Before:** 17 of the pinned packages, including mlx, mlx-audio, transformers and huggingface-hub, have no entry in this Mac's package cache. Hash checking needs all of them.
- **After:** None.
- **Remaining risk:** The defect remains. It needs one approved download step: `uv pip compile --generate-hashes` against PyPI. The Guide makes no claim that packages are checked.
- **Side effects:** None recorded.

### SS-042 · P3 · Two links in the bundled privacy document are broken

- **Status:** Verified by running (Round 2, QA).
- **What changed:** The new `PRIVACY.md` links to the guides beside it in the app.
- **Why it is the smallest complete fix:** Sibling links replace links to a folder the app does not have. No file is copied twice.
- **Commits:** cf096fc
- **Files:** `Resources/PRIVACY.md`, `Resources/WirePrivacy.md`, `scripts/tests/test_documents.py`
- **Regression test:** test_bundled_links_open_beside_the_document.
- **Before:** Executed: see SS-022 for the shared failing run.
- **After:** Executed: the tests pass.
- **Remaining risk:** None recorded.
- **Side effects:** Fixed together with SS-022, as the register asked.

### SS-043 · P3 · Go to Timecode rejects a comma decimal

- **Status:** Verified by running (Round 2, Support).
- **What changed:** Seconds use the region's decimal separator. A period always works.
- **Why it is the smallest complete fix:** Only the timecode reader changed.
- **Commits:** 58e1a3a
- **Files:** `Sources/ClipShadows/Models.swift`, `Tests/ClipShadowsTests/TimelineTests.swift`
- **Regression test:** timecodeFollowsTheRegion.
- **Before:** Executed: 13 issues.
- **After:** Executed: the test passes.
- **Remaining risk:** None recorded.
- **Side effects:** Leading minutes may now pass 60, as in 90:00.

### SS-044 · P3 · Dated file names use the region's calendar and digits

- **Status:** Verified by running (Round 2, Reliability).
- **What changed:** Recording names and research folder names use one fixed date format.
- **Why it is the smallest complete fix:** One setting in each of two date formats.
- **Commits:** 8110f37, c6f49d3
- **Files:** `Sources/StreamShadows/Services/LocalRecorder.swift`, `Sources/WireShadows/ResearchPackage.swift`, `Tests/StreamShadowsTests/StreamShadowsTests.swift`
- **Regression test:** testRecordingNamesDoNotFollowTheRegion (Stream); datedFolderNamesAreTheSameEverywhere (Wire).
- **Before:** Executed: the Stream test failed, and 4 of 5 regions failed in Wire. A small separate program gave the year 2569 under a Thai region.
- **After:** Executed: tests pass. The same program gave 2026 in every region.
- **Remaining risk:** The Stream test checks the format, because a running process cannot change its region.
- **Side effects:** None recorded.

### SS-045 · P3 · Weather cuts off decimals and always uses American units

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** Weather values are rounded. Temperature, wind and rain use the region's units.
- **Why it is the smallest complete fix:** The provider converts the units, so the app adds no conversion.
- **Commits:** 368c22b
- **Files:** `Sources/WireShadows/WeatherClient.swift`
- **Regression test:** weatherRoundsAndUsesTheRegionsUnits.
- **Before:** Executed: the test failed.
- **After:** Executed: it passes.
- **Remaining risk:** The live service was not called.
- **Side effects:** The first check in a Celsius region makes one new weather story.

### SS-046 · P3 · Settings in Capture opens a window with one button

- **Status:** Verified by running (Round 2, QA).
- **What changed:** Settings opens Capture's own window in one step. Only one of the two settings windows stays open.
- **Why it is the smallest complete fix:** The existing window is opened directly.
- **Commits:** 69b0247
- **Files:** `Sources/Shadowstudio/StudioSurface.swift`, `Sources/Shadowstudio/Workspace.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression test:** captureSettingsOpenDirectly, sharedSettingsWindowClosesWhenTheRoomBecomesCapture.
- **Before:** Executed: the tests failed.
- **After:** Executed: they pass. Also checked in the real app scene.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-047 · P3 · The inspector shortcut differs between rooms

- **Status:** Verified by running (Round 2, Support) for Edit. Checked by reading (Round 2, Support) for the other rooms.
- **What changed:** Option-Command-I shows and hides the inspector in Edit and Wire too. The old shortcuts still work.
- **Why it is the smallest complete fix:** Import, Voice and Stream already used it, so only two rooms changed.
- **Commits:** c0ccabb, d1bff68
- **Files:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/WorkspaceSheets.swift`, `Sources/WireShadows/App.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/GuideView.swift`, `Sources/WireShadows/StoryInspector.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Regression test:** inspectorShortcutMatchesTheOtherRooms, aHiddenEditorLeavesTheInspectorKeyToOtherRooms (Edit); everyListedShortcutHasACommand (Wire).
- **Before:** Executed: the Edit test failed. Four shortcuts listed in Wire had no command.
- **After:** Executed: they pass.
- **Remaining risk:** No automatic check covers every room. The Wire menu shortcut was not pressed in the running app.
- **Side effects:** A probe check across rooms was written and removed. It failed in rooms that have the shortcut.

### SS-048 · P3 · Old product names and versions appear to customers

- **Status:** Verified by running (Round 4, QA and Product).
- **Round 2:** Changed again. See section 7.
- **Round 3:** Reopened. See section 8.
- **After Round 3:** Corrected. See section 9.
- **What changed:** Text a customer sees uses Shadow Studio and the room names. New downloads default to `Downloads/Shadow Studio`.
- **Why it is the smallest complete fix:** Identifiers, data folders and file types keep their names, so existing data is still found.
- **Commits:** dbf3f27, 444efe9, eeb832a, f4ed5a1, 3ed3416, 982cb7d, 63aaf93
- **Files:** `Engine/videoshadows/bridge.py`, `Resources/runtime/engine.py`, `Resources/runtime/setup.sh`, `Sources/ClipShadows/ProjectPackage.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/StreamShadows/UI/Components/UplinkDiagnostics.swift`, `Sources/StreamShadows/ViewModels/StudioWorkspace.swift`, `Sources/VideoShadows/VideoShadowsApp.swift`, `Sources/VideoShadowsCore/EngineClient.swift`, `Sources/VideoShadowsCore/Models.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Sources/VoiceShadows/EngineWorker.swift`, `Sources/VoiceShadows/SpeechView.swift`, `Sources/VoiceShadows/StudioSession.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Sources/WireShadows/FeedList.swift`, `Sources/WireShadows/FeedListView.swift`, `Sources/WireShadows/HermesClient.swift`, `Sources/WireShadows/ReadingDigest.swift`, `Engine/tests/test_names.py`, `Tests/VideoShadowsUITests/ProductNameTests.swift`
- **Regression test:** ProductNameTests (scans every room); test_names.py; oldProductNamesAreNotShown (one in Wire, one in Edit).
- **Before:** Executed: 14 old names and the old folder in Import's Swift text, 3 Python failures, 2 messages in Edit, and the Wire test failed.
- **After:** Executed: pass. The scan now covers all rooms with no exceptions left pending.
- **Remaining risk:** Capture's About text has no test of its own. Some file prefixes keep the old name on purpose.
- **Side effects:** Feeds now see "ShadowStudio/<version>" as the client name. Saved folder choices do not change.

### SS-049 · P3 · A 35 MB library ships that nothing uses

- **Status:** Verified by running (Round 2, CTO).
- **What changed:** The unused speech library copy is left out of the engine.
- **Why it is the smallest complete fix:** One file pattern is excluded before signing.
- **Commits:** f20266a
- **Files:** `Engine/packaging/engine.spec`, `scripts/verify-engine.py`
- **Regression test:** scripts/verify-engine.py.
- **Before:** Measured: engine 572 MB. Build 24's engine fails the check, which names the library.
- **After:** Measured: 535 MB. Executed: speech detection in the packaged engine finds one spoken part and none in silence.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-050 · P3 · Import does not prevent idle sleep during downloads

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** Each download task holds the Mac awake and releases it when it ends.
- **Why it is the smallest complete fix:** One shared helper tied to the engine's own start and end events covers every kind of start.
- **Commits:** 8af2385
- **Files:** `Sources/VideoShadowsUI/AppModel.swift`, `Tests/VideoShadowsUITests/ImportJobTests.swift`
- **Regression test:** ImportJobTests (two kinds of job, seven endings each).
- **Before:** Executed: 0 requests to stay awake.
- **After:** Executed: 1 begin and 1 end for each task.
- **Remaining risk:** Real sleep was not tested. The separate background task holds nothing.
- **Side effects:** None recorded.

### SS-051 · P3 · Edit export allows idle sleep

- **Status:** Verified by running (Round 2, Reliability).
- **What changed:** Exports hold the Mac awake and release it.
- **Why it is the smallest complete fix:** It uses the same shared helper.
- **Commits:** 3cc0beb
- **Files:** `Sources/ClipShadows/EditorExport.swift`, `Tests/ClipShadowsTests/JobResultTests.swift`
- **Regression test:** exportsSpeakOnceAndLetTheMacSleepAgain.
- **Before:** Executed: the test failed.
- **After:** Executed: begin and end counts match for success, failure and cancel.
- **Remaining risk:** No real sleep test is recorded.
- **Side effects:** None recorded.

### SS-052 · P3 · Edit's stall check counts time asleep

- **Status:** Verified by running (Round 2, Performance).
- **What changed:** The stall clock pauses while the Mac sleeps.
- **Why it is the smallest complete fix:** The clock changed. The two-minute limit did not.
- **Commits:** a1ff0f1
- **Files:** `Sources/ClipShadows/SampleReads.swift`, `Tests/ClipShadowsTests/PoolTests.swift`
- **Regression test:** theStallClockPausesDuringSleep, timeAsleepIsNotAStall.
- **Before:** Executed: theStallClockPausesDuringSleep failed in an earlier form and was then rewritten. timeAsleepIsNotAStall was not seen failing.
- **After:** Executed: they pass.
- **Remaining risk:** No real sleep was run.
- **Side effects:** None recorded.

### SS-053 · P3 · ⌘⌫ does nothing in the capture preview

- **Status:** Verified by running (Round 2, UX).
- **What changed:** Command-Delete works in the capture preview. It gives way to a text field and ignores key repeat.
- **Why it is the smallest complete fix:** One key command in the preview window.
- **Commits:** f4ed5a1
- **Files:** `Sources/SnapShadows/Features/Preview/PreviewWindow.swift`, `Tests/SnapShadowsTests/AccessTests.swift`
- **Regression test:** testCommandDeleteAsksBeforeMovingThePreviewToTheTrash.
- **Before:** Executed: the test failed.
- **After:** Executed: it passes.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-054 · P3 · The capture card closes before a VoiceOver user can reach it

- **Status:** Verified by running (Round 2, Support).
- **What changed:** The capture card no longer closes by itself while VoiceOver is on.
- **Why it is the smallest complete fix:** One more reason to pause the existing timer. Timing without VoiceOver is unchanged.
- **Commits:** f4ed5a1
- **Files:** `Sources/SnapShadows/Features/Preview/QuickPreview.swift`, `Tests/SnapShadowsTests/AccessTests.swift`
- **Regression test:** testCaptureCardWaitsForVoiceOver.
- **Before:** Executed: the test failed.
- **After:** Executed: it passes.
- **Remaining risk:** Not tried with real VoiceOver.
- **Side effects:** None recorded.

### SS-055 · P3 · Moving a capture region does not speak its position

- **Status:** Verified by running (Round 2, QA).
- **What changed:** The capture region now speaks its size and its position.
- **Why it is the smallest complete fix:** One spoken value changed.
- **Commits:** ebf9739
- **Files:** `Sources/SnapShadows/Features/Selection/SelectionOverlay.swift`, `Tests/SnapShadowsTests/SelectionOverlayTests.swift`
- **Regression test:** testMovingTheRegionSpeaksItsNewPositionAndKeepsItsSize.
- **Before:** Executed: the test failed.
- **After:** Executed: it passes.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-056 · P3 · Three Wire text colours are just below the contrast limit

- **Status:** Verified by running (Round 2, UX).
- **What changed:** Wire's success, warning and danger colours use the shared inks. So do the words in the empty inspector.
- **Why it is the smallest complete fix:** The colours are changed once, in the theme.
- **Commits:** 9be320f
- **Files:** `Sources/WireShadows/StoryInspector.swift`, `Sources/WireShadows/Theme.swift`
- **Regression test:** statusColoursReadOnEveryWireBackground, theInspectorPlaceholderReads.
- **Before:** Measured: worst values 3.72 (success), 4.09 (danger) and 4.39 (warning). Placeholder 3.10:1.
- **After:** Measured: all at least 4.5:1. Placeholder 6.4 and 7.0:1.
- **Remaining risk:** The large placeholder symbol and the words on other empty pages keep the system grey.
- **Side effects:** None recorded.

### SS-057 · P3 · The setup guide leaves out large downloads and tools

- **Status:** Verified by running (Round 2, QA).
- **What changed:** The Guide has one table of tools and downloads for each task, with sizes, and steps to set up Voice.
- **Why it is the smallest complete fix:** Documentation only.
- **Commits:** cf096fc, 63aaf93, 41acb81
- **Files:** `docs/Guide.md`, `scripts/tests/test_documents.py`
- **Regression test:** test_documents, including test_guide_lists_the_tools_that_settings_ask_for.
- **Before:** Executed: see SS-022 for the shared failing run.
- **After:** Executed on the group's branch: pass. In the round 2 run the named test failed, because 63aaf93 had removed the Python row. 41acb81 put a corrected row back.
- **Remaining risk:** No rerun of the script tests after 41acb81 was found.
- **Side effects:** See Mistakes for the removed row.

### SS-058 · P3 · The voice setup script uses the old app's folder and name

- **Status:** Verified by running (Round 2, Reliability).
- **What changed:** The setup script installs into `Shadowstudio/Voice/Runtime`, where Studio looks. Its messages name Shadow Studio.
- **Why it is the smallest complete fix:** One default folder and the closing messages.
- **Commits:** eeb832a
- **Files:** `Resources/runtime/engine.py`, `Resources/runtime/setup.sh`, `Tests/VoiceShadowsTests/SetupScriptTests.swift`
- **Regression test:** bundledSetupScriptUsesStudiosRuntimeFolder.
- **Before:** Executed: the old folder was used.
- **After:** Executed: the test passes. It stops before any download.
- **Remaining risk:** The full setup was not run.
- **Side effects:** None recorded.

### SS-059 · P3 · Wire's Help shortcut does nothing

- **Status:** Verified by running (Round 2, QA).
- **What changed:** Wire Help has a working Command-slash. The guide no longer lists Command-N, which Wire never had.
- **Why it is the smallest complete fix:** It adds the missing command and removes the false row.
- **Commits:** d1bff68, f665608
- **Files:** `Sources/WireShadows/App.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/GuideView.swift`, `Sources/WireShadows/StoryInspector.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`
- **Regression test:** everyListedShortcutHasACommand.
- **Before:** Executed: 4 listed shortcuts had no command.
- **After:** Executed: the test passes. It reads the source and the guide.
- **Remaining risk:** The menu shortcut was not pressed in the running app.
- **Side effects:** None recorded.

### SS-060 · P3 · "Wire Help" opens an empty window before Wire is opened

- **Status:** Verified by running (Round 2, Product).
- **What changed:** Wire Help has its content before Wire opens.
- **Why it is the smallest complete fix:** The guide became fixed content that does not need the room.
- **Commits:** 69b0247
- **Files:** `Sources/Shadowstudio/Workspace.swift`, `Sources/WireShadows/App.swift`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression test:** wireHelpHasContentBeforeWireOpens.
- **Before:** Executed: the window was empty.
- **After:** Executed: the test passes. Also seen in the real app on a fresh launch.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-061 · P3 · Some Edit errors give no next step

- **Status:** Verified by running (Round 3, Product and QA).
- **Round 2:** Changed again. See section 7.
- **What changed:** Every listed Edit message now gives a next step.
- **Why it is the smallest complete fix:** Only wording changed.
- **Commits:** f5e84cb, a4b39de
- **Files:** `Sources/ClipShadows/AudioAnalysis.swift`, `Sources/ClipShadows/CompositionBuilder.swift`, `Sources/ClipShadows/EditorImport.swift`, `Sources/ClipShadows/EditorSmartTools.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/HardwareExporter.swift`, `Sources/ClipShadows/ImportBatch.swift`, `Sources/ClipShadows/Models.swift`, `Sources/ClipShadows/ProjectLibrary.swift`, `Sources/ClipShadows/ProjectPackage.swift`, `Sources/ClipShadows/SampleProject.swift`, `Sources/ClipShadows/SmartAutoTools.swift`, `Sources/ClipShadows/StagingLedger.swift`, `Sources/ClipShadows/VideoCompositor.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Regression test:** WordingTests: everyErrorSaysWhatToDo, damagedProjectsAndPackagesNameTheRightRecovery.
- **Before:** Executed (source check): 57 issues.
- **After:** Executed: it passes.
- **Remaining risk:** The message for an unknown export failure keeps its original text on purpose. No advice would fit every cause.
- **Side effects:** None recorded.

### SS-062 · P3 · The Import engine keeps unused Qt and Linux code

- **Status:** Partly done, by design. Completed part: Checked by reading (Round 2, Principal Engineer).
- **What changed:** The unused Qt audio setup and the PySide6 check were removed.
- **Why it is the smallest complete fix:** Only code with no caller was removed.
- **Commits:** b666a67
- **Files:** `Engine/videoshadows/runtime.py`, `Engine/tests/test_report.py`
- **Regression test:** DiagnosticsTests.
- **Before:** Traced: neither had a caller. No failing run is recorded.
- **After:** Executed: the tests pass.
- **Remaining risk:** The Linux data folder and the Windows branches stay. They are used if the engine runs there, so they are not proven dead.
- **Side effects:** None recorded.

### SS-063 · P4 · The resampling test checks unused code

- **Status:** Verified by running (Round 2, CTO).
- **What changed:** The test now drives `StereoStreamResampler`, which the mixer uses. `resampleStereo` was deleted.
- **Why it is the smallest complete fix:** The test moved first, then the unused function went.
- **Commits:** bb6bed8
- **Files:** `Sources/StreamShadows/Services/AudioMixer.swift`, `Tests/StreamShadowsTests/StreamShadowsTests.swift`
- **Regression test:** testAudioResampling44100To48000.
- **Before:** The defect was missing coverage, so there is no failing run.
- **After:** Executed: the test passes.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-064 · P2 · Edit timeline does not scroll back to the playhead at the app's design version

- **Status:** Verified by running (Round 2, Performance).
- **What changed:** A repeated scroll request now differs by the smallest possible amount, so macOS always acts on it.
- **Why it is the smallest complete fix:** One value changes. The timeline's scrolling design does not.
- **Commits:** 2159f65
- **Files:** `Sources/ClipShadows/TimelineView.swift`, `Tests/ClipShadowsTests/InterfaceTests.swift`
- **Regression test:** goingToTheEndAfterAResizeRevealsThePlayhead; also repeatingTimecodeAfterPanningRevealsTheSameFrame and zoomedTimelineFollowsLongJumps.
- **Before:** Executed: the three tests failed at design version 15.0. The new one passed at 27.0. A small separate program showed the same difference.
- **After:** Executed: InterfaceTests and StudioTests, 37 tests, pass at 15.0 and 27.0.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.

### SS-065 · P2 · Import preview images are cut off at 4,000 characters

- **Status:** Verified by running (Round 2, Principal Engineer).
- **What changed:** The preview image is no longer cut at 4,000 characters. It has its own 2 MB limit.
- **Why it is the smallest complete fix:** Only the image is exempt. Errors, titles and logs keep the limit.
- **Commits:** 9090bc1, 4c3c138
- **Files:** `Engine/videoshadows/bridge.py`, `Engine/tests/test_preview.py`, `Tests/VideoShadowsUITests/ImportPreviewTests.swift`, `Tests/VideoShadowsUITests/LibraryRestoreTests.swift`
- **Regression test:** Engine/tests/test_preview.py; aPreviewArrivesWholeAndDecodes.
- **Before:** Executed: 3,000 of 300,000 bytes arrived, and the last pixel was wrong.
- **After:** Executed: the whole image arrives and decodes.
- **Remaining risk:** Tested with PNG and synthetic data only. A larger image gives no preview, as before.
- **Side effects:** The server's type text is now limited to 100 characters.

## 3. Decisions made during correction

- **SS-004:** "Start with an Empty Library…" was added for a damaged library with no backup. It appears only when the library is damaged, and it asks first. The damaged library is kept.
- **SS-005:** The mixer waits 8 seconds before it trims. Performance had suggested 10 seconds or more. The shorter wait lets it recover within 20 seconds at an unobtrusive speed. A longer wait after each new dropout protects sources with repeated hiccups.
- **SS-006:** The severity went from P2 to P1 after a visible window showed the fault. The register had set that condition.
- **SS-007:** Wire moves to its own key. Voice keeps the old one.
- **SS-009:** Edit's part was found not to be a defect. Orange appears there only on symbols.
- **SS-016:** Removal is explained in the Guide. The app does not remove itself or delete anything.
- **SS-025:** The notices were corrected. The x264 and x265 licence decision was left to a qualified person.
- **SS-027:** Tests for Qt, whisper.cpp speech and HLS were not ported.
- **SS-028:** The build engineer first recorded this as not done, because tests failed at the app's design version. The Stream engineer finished it after those failures were explained. The 28 reference images now show design version 15.0.
- **SS-031:** The app stays at design version 15.0.
- **SS-037 and SS-038:** Two limits of yt-dlp were accepted. They are listed under each defect.
- **SS-039:** The promise of a reply within seven days was removed, because it needed the owner's agreement.
- **SS-041:** Left undone, because it needs a download that nobody has approved.
- **SS-047:** Option-Command-I is the shared inspector shortcut. The old shortcuts still work.
- **SS-048:** Identifiers, data folders, file types and some file prefixes keep the old names, so that existing data is still found.
- **SS-061:** The message for an unknown export failure keeps its text.
- **SS-062:** The Linux data folder and the Windows branches stay, because they are not proven unused.

## 4. Mistakes

- **A temporary file was emptied.** A mistyped command in the Voice work emptied a temporary file outside the project. The file existed before the session. Its earlier contents are unknown and cannot be restored. The empty file was left in place. No program had it open when the engineer checked.
- **Test preference files were left behind.** The coordinator reports that some test preference files were left in the user's Preferences folder. The engineers' records do not mention them. They belong to the test builds and test runner: `BoundedHistory-…`, `cs-choices-…`, `swiftpm-testing-helper`, `studio.shadowfetch.shadowstudio.test` and `ai.shadowfetch.wireshadows.test.…`. They do not affect the installed app.
- **The Python row was removed from the Guide.** The merge commit 63aaf93 removed it, although Wire's Terminal commands still need Python. A script test caught this in round 2. 41acb81 put a corrected row back.
- **The first version of SS-011 had two faults.** A held arrow key stopped after one step. At design version 15.0 an arrow key moved 5% of the range. Both were fixed in 6bd6589.
- **Some commits cannot build the app bundle.** From cf096fc to 659f4bb, `scripts/build.sh` still copied `WirePrivacy.md`, which was gone. 1e616a0 fixed it. This matters when searching history for a fault.
- **One probe run started without the isolation settings.** The app still ran in the probe's own temporary home.

## 5. Side effects of the work

- The Wire engineer left temporary pictures, saved copies and helper scripts in the session's temporary folder. A safety check refused their removal. An engine build of about 570 MB is also there and is marked safe to delete.
- The snapshot test makes macOS try to open the user's Contacts database, even with an isolated home. macOS refused every time. The test did this before the corrections too. The cause was not found.
- The 28 images in `docs/images` were replaced.
- The Wire work changed one file that the Import group owns, `Engine/videoshadows/enginehost.py`. The Edit work changed two shell files for SS-029. Each change is in the engineer's record.
- New faults found while correcting: SS-064, SS-065, the audio padding in SS-005, the refused libraries in SS-002 and the Stream destination card in SS-028.

## 6. Merges

The seven branches were merged as 6bd1490 (Voice), 31fce20 (Import), 8e09334 (Build), 635e4f5 (Shell), 7b9d3ad and 938a819 (Wire), 95fb598 (Stream) and 5093205 (Edit). 63aaf93 finished the merge. It added the engine tests to CI, updated the changelog and the Guide, and corrected the last old names. 41acb81 corrected the Guide and `Resources/RESEARCH_RECOVERY.md` on Python.

## 7. Second round of corrections

Range: 41acb81 to a2acaab. Source: the Round 2 section of each engineer's record.

**The numbers in this section are the engineers' own claims.** The reviewers checked these corrections in Round 3, at e4dfff0. Their results are in 8.1 and in the register. A full test run of e4dfff0 is in `16-REGRESSION-REPORT.md`. It holds the same code as a2acaab.

R2-1 to R2-4 have no defect number. Section 8 of the register lists them.

### 7.1 One row for each correction

| Defect | Cause | Change | Files | Regression test | Commit | Engineer's claim: before | Engineer's claim: after |
|---|---|---|---|---|---|---|---|
| SS-010 · Edit | Only job endings were spoken. Other code set the banner directly. | Every problem shown is spoken once. A failed save speaks once, and again only after a save has worked. Problems at launch are spoken when Edit appears. | `Sources/ClipShadows/`: ClipArrangement.swift, ClipShadowsApp.swift, EditorExport.swift, EditorPackage.swift, EditorPlayback.swift, EditorSmartTools.swift, EditorStore.swift, ExportReceipt.swift, Moments.swift, WorkspaceSheets.swift; `Tests/ClipShadowsTests/`: JobResultTests.swift | aFailedSaveSpeaksOnceUntilASaveWorks, otherProblemsSpeakOnce, noProblemIsShownWithoutBeingSpoken, aProblemAtLaunchIsSpokenWhenEditAppears | 45cae52 | The tests failed | Tests pass |
| SS-010 · Voice | Failures set the banner without speaking. | A failed save is spoken once, until saving works or the reason changes. Refused actions, missing files, playback, microphone and draft problems are spoken. | `Sources/VoiceShadows/`: StudioLifecycle.swift, StudioSession.swift, VoiceEditor.swift, VoiceShadowsApp.swift, WorkspaceStore.swift; `Tests/VoiceShadowsTests/`: AnnouncementTests.swift | aFailedSaveIsSpokenOnceUntilSavingWorksAgain, refusedActionsAreSpoken | 25c8a7e | The tests failed | Tests pass |
| SS-010 · Stream | Refused starts, status messages and Library errors were silent. | Each is spoken once. Messages already covered by an alert are not repeated. | `Sources/StreamShadows/UI/Components/`: LibraryView.swift; `Sources/StreamShadows/ViewModels/`: PublishingSession.swift, RecordingSession.swift, StreamViewModel.swift; `Tests/StreamShadowsTests/`: StudioExperienceTests.swift | testRefusalsAndMessagesAreSpokenOnce | 91a9e50 | The test failed | It passes |
| SS-011 · Speed check (Performance deduction) | No build failed when room changes became slow. | The packaged probe times 21 returns to Edit. It fails if the median is over 300 ms twice in a row. | `README.md`; `scripts/`: edit-return.sh, probe.sh; `scripts/tests/`: test_edit_return.py | scripts/tests/test_edit_return.py (4) | c0d337b | The Round 1 app fails the check at 555 and 499 ms | The current app passes at 120 ms |
| SS-012 · Lost passage (Reliability deduction) | The passage was not stored with the recording. | The passage is attached to the recording file. A recovered take gets it as a transcript that asks to be checked. | `Sources/VoiceShadows/`: AudioServices.swift, TakeRecovery.swift, VoiceEditor.swift, VoiceShadowsApp.swift, WorkspaceStore.swift; `docs/`: Guide.md; `Tests/VoiceShadowsTests/`: TakeRecoveryTests.swift | aRecoveredTakeKeepsThePassage | 4e43d16 | The test failed | It passes |
| SS-022 | The privacy document did not say that watched sources and the background queue can run while the app is closed. | The Import row now says so. | `Resources/`: PRIVACY.md; `scripts/tests/`: test_documents.py | test_privacy_says_import_can_run_while_closed | e65422f | The test failed | It passes |
| SS-023 | The pattern listed characters that end an address. Those characters are legal in one. | An address now runs to the next space, or to its own closing quotation mark. Escaped, encoded and scheme-less addresses are covered. So are queries without an address, and names and passwords in one. | `Engine/videoshadows/`: bridge.py, discovery.py, downloader.py, models.py, runtime.py; `Engine/tests/`: test_report.py | Engine/tests/test_report.py, including test_no_character_in_an_address_ends_it_early and test_a_real_inspection_does_not_reach_the_report_or_the_log | 749a9f5 | 2,260 failures | Pass. A separate random check of 150,000 lines found no leak. It is not in the suite |
| SS-026 · Clean environment (CTO deduction) | The engine had been built only from the retired project's environment. | The engine was built once from a clean environment made from both hash-checked locks. No code changed. | None | scripts/verify-engine.py | None | Not applicable | Every compiled library is byte-identical to the earlier engine. Size 535 MB, 1,666 files. The check passes |
| SS-028 · Test gap (Accessibility) | The script did not run two Edit suites at design version 15.0. | It now runs AdjustmentTests (5) and TypingKeyTests (4). | `scripts/`: test-interface.sh | scripts/test-interface.sh | c1d9342 | Not run at 15.0 | All 9 pass at 15.0 |
| SS-032 · Guide (Reliability deduction) | The Guide did not explain Stream's message about scenes it cannot read. | The Guide says where the original data is kept and how to save it for support. | `docs/`: Guide.md; `scripts/tests/`: test_documents.py | test_stream_message_about_unreadable_scenes_is_explained | e65422f | The test failed | It passes |
| SS-040 · False message (Reliability deduction) | Every failure while erasing was reported as a busy library. | A full disk, a disk fault and a busy library have separate messages. A failure before the deletion says that nothing was erased. | `Engine/videoshadows/`: storage.py; `Engine/tests/`: test_erase.py | test_what_stopped_an_erase_is_named | eedeb7b | Wrong message, or a raw database error | It passes, with injected errors at four steps |
| SS-041 | The voice packages had exact versions but no hashes. The hashes were not on this Mac. | After an approved download, setup installs only wheels that match recorded hashes. `requirements.in` holds the 50 readable pins. The Guide says that setup checks each package. | `Resources/runtime/`: requirements.in, requirements.txt, setup.sh; `docs/`: Guide.md; `Tests/VoiceShadowsTests/`: SetupScriptTests.swift | everyVoicePackageIsPinnedWithAHash, setupInstallsOnlyHashedWheels | 08aeaba, 1252982 | The tests failed | Tests pass, with a stand-in installer. The real installer refused a package without a hash |
| SS-048 · UX-S11 | New recordings and replays, and two Library texts, still used the old name. The name scan missed prefixes and allowed one of them. | New files are named `Shadow Studio <date>` and `Shadow Studio Replay <date>`. The Replays filter accepts old and new names. The scan now sees file name prefixes. | `CHANGELOG.md`; `Sources/StreamShadows/Services/`: LocalRecorder.swift, RecordingLibrary.swift; `Sources/StreamShadows/UI/Components/`: LibraryView.swift; `Tests/StreamShadowsTests/`: StreamShadowsTests.swift, Studio3Tests.swift; `Tests/VideoShadowsUITests/`: ProductNameTests.swift | ProductNameTests; new cases in StreamShadowsTests and Studio3Tests | 2a60929 | The scan reported the recorder and both Library texts | It passes |
| SS-061 | System errors reached people without advice. The old test accepted any two sentences. | Every export, import, save, open and preview failure keeps the system's detail and adds a step that fits the cause. | `Sources/ClipShadows/`: EditorExport.swift, EditorImport.swift, EditorPlayback.swift, EditorSmartTools.swift, EditorStore.swift, HardwareExporter.swift, ProjectLibrary.swift, ProjectSave.swift; `Tests/ClipShadowsTests/`: ReliabilityTests.swift, WordingTests.swift | failuresAreExplainedInPlainWords, everyErrorSaysWhatToDo, systemErrorsKeepTheirDetailAndGainANextStep, failedSavesAndOpensSayHowToGoOn, diskAndPreviewProblemsNameTheRightStep | 7238319, 878eda7 | The tests failed. failedSavesAndOpensSayHowToGoOn gave 9 issues. diskAndPreviewProblemsNameTheRightStep was not seen failing | Tests pass in the 27.0 runner. The last commit was not repeated at 15.0 |
| SS-066 · CTO-S8 | The build and the check compared package versions, not the engine's own source. | The engine records a digest of its source, locks, packaging and notices. The build replaces an outdated engine. It stops if one was chosen by hand. The bundle check compares the digest. | `scripts/`: build-engine.sh, build.sh, bundle.py; `scripts/tests/`: test_bundle.py, test_engine_environment.py, test_engine_reuse.py | scripts/tests/test_engine_reuse.py (3); test_an_engine_built_from_other_source_fails | 9ad3948 | The tests failed | Tests pass |
| SS-067 · SEC2-S1 | Two index entries had no text, and the check only printed them. | Both licence texts and the SVT-AV1 patent text were added. The check fails for a test build and a release when any component has no text. | `Engine/`: third_party.py; `Licenses/Native/`: CTranslate2.txt, SVT-AV1-patents.txt, SVT-AV1.txt, index.json; `scripts/`: bundle.py; `scripts/tests/`: test_bundle.py | test_a_component_without_any_text_fails, test_every_listed_component_has_a_text | 9ad3948 | The first test failed. The second has no recorded failing run | Tests pass |
| SS-068 · PSE-S4 | Every database error became "damaged". Backups were saved in a mode that needs files beside them. | Only a failed content check says damaged. Other causes have their own messages. New backups are one self-contained file. Older ones open from read-only media. | `Engine/videoshadows/`: maintenance.py, storage.py; `Engine/tests/`: test_restore.py | Engine/tests/test_restore.py, including test_a_good_backup_is_not_called_damaged and test_a_backup_on_read_only_media_can_be_restored | 39bc301 | "Damaged" in every case | Tests pass, with injected errors. Also checked by hand on a disk image mounted read-only |
| SS-069 · PSE-S5 | SS-003 stopped every element with another prefix, dates included. | `updated` and `published` in the Atom namespace give a date and nothing else. The item's own date wins. | `Sources/WireShadows/`: RSSClient.swift; `Tests/WireShadowsTests/`: WireFeedTests.swift | anAtomDateDatesTheStoryAndNothingElse (7 cases) | 96e588c | 7 issues | It passes. The SS-003 tests still pass |
| SS-070 · PSE-S6 | Only the newest waiting copy was used and the others stayed. "Newest" could also be wrong within one second or after a clock change. | A later restore always sorts last. When the switch finishes, older waiting copies move into the Replaced Library folder. | `Engine/videoshadows/`: maintenance.py, storage.py; `Engine/tests/`: test_restore.py | test_the_latest_restore_wins_after_an_interruption, test_an_older_restore_does_not_return_when_the_latest_is_unreadable | 39bc301 | The older backup came back | Pass, and every copy still exists |
| SS-071 · QA-S8 | The test compared two forms of one path. | Paths are compared in full. Any failure after mounting ejects the image. | `Tests/ClipShadowsTests/`: DiskImage.swift, ExportTests.swift | aMountMustBelongToTheExpectedImage | 9e8b230 | Not seen failing | It passes on sample data |
| SS-072 · UX-S8 · Wire | Empty pages and captions used the system grey. | One empty-page view uses the shared ink. Then every caption, form value and selectable row in Wire was changed too. | `Sources/WireShadows/`: AlertsView.swift, BackupView.swift, ContentView.swift, CoverageView.swift, EditorialBriefView.swift, EmptyPage.swift, FeedEditorView.swift, FeedListView.swift, GroupRepairView.swift, GuideView.swift, HandoffView.swift, LibraryView.swift, MacAppearance.swift, NotificationPreferences.swift, OperatorControlsView.swift, ReaderListView.swift, ReadingDigest.swift, SettingsView.swift, SetupView.swift, SourceManagerView.swift, StoryInspector.swift, Theme.swift; `Tests/WireShadowsTests/`: WireContrastTests.swift | everyEmptyPageUsesTheReadableOne, theInspectorPlaceholderReads, formValuesAndWashesRead | 96e8c51, eea7749 | The scan failed on four files, then 43 issues for captions. Form values measured 3.25:1 | Tests pass, at least 4.5:1 |
| SS-072 · UX-S8 · Import | Empty pages, hints and status text used the system grey. | They use the shared ink. | `Sources/VideoShadowsUI/`: Components.swift, DiscoverView.swift, InspectorView.swift, JobTables.swift, PlayerView.swift, SettingsView.swift, TranscriptsView.swift; `Tests/VideoShadowsUITests/`: AppModelAndRenderingTests.swift, ImportTextTests.swift | emptyPageWordsAreReadable, emptyPagesUseTheReadableGray | acf8b68 | Below 4.5:1 in light mode | At least 4.5:1, measured on drawn pixels |
| SS-073 · UX-S9 | The symbol followed the engine only. | The symbol and its spoken label show a warning when the library is unavailable. | `Sources/VideoShadowsUI/`: Components.swift; `Tests/VideoShadowsUITests/`: AppModelAndRenderingTests.swift | theEngineSymbolFollowsALibraryProblem, recoveryAndPrivacyScreensRender | acf8b68 | "Running" | Tests pass |
| SS-074 · UX-S10 | The system red was used for words. | "Clipped" and the recording timer use the shared danger ink. | `Sources/VoiceShadows/`: RecordingView.swift; `Tests/VoiceShadowsTests/`: VoiceTextTests.swift | voiceWordsUseReadableInks | 3232bcd | The test failed | It passes. About 6.8:1 on white, by calculation |
| SS-075 · PERF-S3 | The caption limit used a clock that counts sleep. | The limit counts only time awake, with the clock from SS-052. | `Sources/ClipShadows/`: SampleReads.swift, SmartAutoTools.swift; `Tests/ClipShadowsTests/`: PoolTests.swift | timeAsleepDoesNotEndCaptions | 254f96b | The test failed | It passes, with a simulated clock |
| SS-076 · PERF-S4 | Words in several rooms used the system grey. | Words in every room use the shared ink. Selected rows switch to the main text colour. One scan now covers every source folder. | `Sources/ClipShadows/`: ClipShadowsApp.swift, InspectorPane.swift, LibraryPane.swift, MomentSheets.swift, ViewerPane.swift, WorkspaceSheets.swift; `Sources/Shadowstudio/`: StudioSurface.swift, Workspace.swift; `Sources/SnapShadows/Features/MenuBar/`: CapturePopover.swift; `Sources/SnapShadows/Features/Preview/`: Crop.swift, PreviewWindow.swift, QuickPreview.swift; `Sources/SnapShadows/Features/Settings/`: SettingsView.swift; `Sources/StreamShadows/UI/Components/`: AudioMixerPanel.swift, LibraryView.swift, QuickActionsPanel.swift, SceneEditor.swift, StudioTools.swift, UplinkDiagnostics.swift; `Sources/StreamShadows/UI/`: ContentView.swift, SettingsView.swift; `Sources/StudioKit/`: ReadableText.swift; `Sources/VideoShadowsUI/`: Components.swift, DiscoverView.swift, InspectorView.swift, JobTables.swift, PlayerView.swift, SettingsView.swift, TranscriptsView.swift; `Sources/VoiceShadows/`: RecordingView.swift, SpeechView.swift, StudioSettings.swift, VoiceEditor.swift, VoiceShadowsApp.swift; `Sources/WireShadows/`: SettingsView.swift, Theme.swift; `Tests/StudioKitTests/`: ReadableTextTests.swift; `Tests/VideoShadowsUITests/`: ImportTextTests.swift; `Tests/WireShadowsTests/`: WireContrastTests.swift | ReadableTextTests (StudioKit) | 44b1d46 | About 130 issues | Tests pass, with drawn contrast in light and dark |
| SS-077 · SRE-S6 | The save did not compare the library with the version it had read. | A save stops if another copy changed the library. The banner offers Keep This Version and Open Other Version. The version not chosen is kept beside the library. | `Sources/VoiceShadows/`: VoiceShadowsApp.swift, WorkspaceStore.swift; `docs/`: Guide.md; `Tests/VoiceShadowsTests/`: LibraryIndexTests.swift | aSecondCopyCannotOverwriteTheFirst, onlyChoosingAnotherVoiceIsNotAConflict | 25c8a7e | The tests failed | Tests pass |
| SS-078 · A11Y-S7 | The menu saw the plain arrow keys before the slider. | With Keyboard Navigation on, a focused slider gets plain Left and Right. Otherwise the playhead moves as before. | `Sources/ClipShadows/`: TypingKeys.swift; `Tests/ClipShadowsTests/`: AdjustmentTests.swift, TypingKeyTests.swift | plainArrowsReachAFocusedSlider, sideArrowsPassTheTimelineMenu | 49c476f | The first test failed. The second was added after the fix | Pass, with a real slider at 15.0 |
| SS-079 · CPO-S8 | Maintenance notes had grown above the description. | The README opens with what the app is. The older notes moved to "Good to know". | `README.md`; `scripts/tests/`: test_documents.py | test_the_readme_says_what_the_app_is_first | e65422f | The test failed | It passes |
| SS-080 · CX2-S1 | Files went to the Trash under a code. | A project goes to the Trash as "Birthday <id>.json". After Put Back, the library restores its own file name. The confirmation says what to look for. | `Sources/ClipShadows/`: ProjectLibrary.swift, ProjectTrash.swift, TrashPrompts.swift; `Tests/ClipShadowsTests/`: ProjectTrashTests.swift | trashedProjectsCarryTheirNames, theOldestProjectAndConflictsAreSafe | 34c8cf7 | The tests failed | Tests pass |
| SS-081 · CX2-S2 | The steps covered only the usual folders. | The Guide says to remove the whole `Shadowstudio` folder. It names both hidden Wire folders and the three kinds of Terminal backup folder. | `docs/`: Guide.md; `scripts/tests/`: test_documents.py | test_removal_names_every_private_leftover | e65422f | The test failed | It passes |
| SS-082 · CX2-S3 | The row listed only the rooms changed by SS-047. | The row lists all five rooms that have the shortcut. | `docs/`: Guide.md; `scripts/tests/`: test_documents.py | test_inspector_shortcut_lists_every_room_that_has_one | e65422f | The test failed | It passes |
| SS-083 · CX2-S4 | A cue ended only at a blank line. | A second time line starts a new cue. Wrong times are refused and named. | `Sources/ClipShadows/`: SubtitleFile.swift; `Tests/ClipShadowsTests/`: SubtitleTests.swift | aMissingEmptyLineStillStartsANewCue | d8c3072 | The test failed | It passes |
| SS-084 · coordinator | Packaging copied two files that record where they were made. The app program also held a debug map. | The `.links` file is left out. The build settings ship with a neutral path. The debug map is removed. The check searches every shipped file, including packed code, for the builder's folders. | `Engine/`: environment.py; `Engine/packaging/`: engine.spec; `README.md`; `scripts/`: build.sh, bundle.py, verify-engine.py; `scripts/tests/`: test_bundle.py | test_a_path_from_the_builders_mac_fails, test_a_builders_path_inside_compressed_code_fails, test_other_paths_are_not_mistaken_for_the_builders, test_only_a_test_builds_own_program_may_name_its_source | d724690 | The new check failed the earlier test build, and build 24. The tests were written with the code | A rebuilt test app passes |
| R2-1 · Security concern U-7 | Import added every media link that a page listed. | A page or playlist at a public address cannot add media on this Mac or a local network. The message names the device and tells the customer how to add a trusted link. | `Engine/videoshadows/`: discovery.py; `Engine/tests/`: test_discovery.py | test_a_public_page_cannot_add_links_to_the_local_network, test_a_public_playlist_cannot_add_links_to_the_local_network | 73d6436 | The links were queued | They are refused, and the others are kept |
| R2-2 · Found by the Import engineer | Create Backup wrote straight to the chosen name. | The copy is made and checked under a hidden temporary name. It takes the chosen name only when complete. | `Engine/videoshadows/`: storage.py; `Engine/tests/`: test_storage.py; `Tests/VideoShadowsUITests/`: LibraryRestoreTests.swift | test_a_failed_backup_leaves_nothing_under_the_chosen_name, aBackupThatFailsPartWayIsReportedAndLeavesNoFile | f1d862d | A partial file stayed | No file stays |
| R2-3 · CTO deduction | Wire's databases had no format number and no check before opening. | Wire records format 1. It refuses a newer library or backup before it writes anything, and says to update the app. | `Resources/`: application_recovery.py, maintenance.py, migrate.py, recovery.py; `Sources/WireShadows/`: AgentBridge.swift, Freshness.swift, LaunchView.swift, LibraryVersion.swift, MigrationCoordinator.swift, SourceHealth.swift, StoryStore.swift; `Tests/WireShadowsTests/`: WireBackupTests.swift | aNewerLibraryIsRefusedAndLeftAsItWas, aVersionStillInTheLogCounts, aLibraryWithoutAVersionOpensAndGetsOne, backupAndImportRefuseANewerLibrary | fad97b3 | The tests failed | Tests pass |
| R2-4 · Support deduction | A backup with no library failed without saying so, and left a private copy of the preferences. | The app and both backup helpers say that there is no library and leave no folder. The Terminal steps check first. | `Resources/`: APPLICATION_RECOVERY.md, application_recovery.py, recovery.py; `Sources/WireShadows/`: MigrationCoordinator.swift; `Tests/WireShadowsTests/`: WireBackupTests.swift; `scripts/tests/`: test_guides.py | aBackupWithoutALibrarySaysSo, test_application_backup_without_a_library_says_so_and_leaves_nothing | fad97b3 | The tests failed | Tests pass |

### 7.2 Remaining risk and side effects

| Defect | Remaining risk | Side effects |
|---|---|---|
| SS-010 · Edit | Not heard with VoiceOver. A message posted while the app is still starting may be missed. | None recorded. |
| SS-010 · Voice | Not heard with VoiceOver. The drop, playback, microphone and draft-save announcements have no test. | None recorded. |
| SS-010 · Stream | Not heard with VoiceOver. The Library error and the new message order have no test. | A warning about a damaged take now follows "Recording saved." It came before it until now. |
| SS-011 · Speed check (Performance deduction) | A slowdown that stays under 300 ms is not caught. Hosted CI does not run the probe. Performance had suggested 150 ms. | None recorded. |
| SS-012 · Lost passage (Reliability deduction) | Takes from earlier versions still recover without a transcript. So do takes on drives that cannot hold attached details. | None recorded. |
| SS-022 | None recorded. | None recorded. |
| SS-023 | Words joined to an address without a space may be removed. A page title printed as plain words stays. | None recorded. |
| SS-026 · Clean environment (CTO deduction) | The separate release tool still falls back to the retired project's environment. | None recorded. |
| SS-028 · Test gap (Accessibility) | None recorded. | None recorded. |
| SS-032 · Guide (Reliability deduction) | The app still has no button to restore the copy. | None recorded. |
| SS-040 · False message (Reliability deduction) | No real full disk was used. | None recorded. |
| SS-041 | The engineer did not run a real install. The coordinator did: 50 packages were installed from their hashes and imported, and altered hashes were refused. The voice model was not downloaded. A package without a wheel for this Mac would stop setup. | None recorded. |
| SS-048 · UX-S11 | The old name stays in the data stream sent to FFmpeg and in error domains. Customers see neither. | None recorded. |
| SS-061 | Full and read-only disks were tested with made-up errors only. If the library cannot open at launch, work cannot be saved until a restart. The message says to export first. | None recorded. |
| SS-066 · CTO-S8 | Any change to `Engine` or `Licenses` now needs an engine rebuild, about one minute here. | None recorded. |
| SS-067 · SEC2-S1 | The check cannot see code built into a listed library. | None recorded. |
| SS-068 · PSE-S4 | If a backup has unsaved changes in a file beside it on read-only media, the message asks the customer to copy both. | None recorded. |
| SS-069 · PSE-S5 | None recorded. | None recorded. |
| SS-070 · PSE-S6 | A second restore that is not interrupted still removes the first waiting copy. That is the app's own duplicate, not the backup file. | None recorded. |
| SS-071 · QA-S8 | The full-disk tests were not run and no image was mounted. The correction is not proven on a real image. | None recorded. |
| SS-072 · UX-S8 · Wire | The sidebar's count badges are drawn by the system and were not changed. Selected rows were measured from colours, not pictures. | The shared form style also greyed button titles, so they looked turned off. 44b1d46 corrected that. |
| SS-072 · UX-S8 · Import | None recorded. | None recorded. |
| SS-073 · UX-S9 | None recorded. | None recorded. |
| SS-074 · UX-S10 | Not measured on screen. | None recorded. |
| SS-075 · PERF-S3 | No real sleep and no real transcription were run. | None recorded. |
| SS-076 · PERF-S4 | Not viewed: Edit and Import in light, Wire's token row, Quick Preview and rows with real data. Text field hints and sidebar counts are drawn by the system. | Rows with buttons keep the system style, because the ink made the buttons look turned off. |
| SS-077 · SRE-S6 | Two saves at the same instant can still collide. The two versions are not merged. The banner was not viewed. | None recorded. |
| SS-078 · A11Y-S7 | With a newer design version the menu would take the arrows again. | None recorded. |
| SS-079 · CPO-S8 | None recorded. | None recorded. |
| SS-080 · CX2-S1 | Finder's own Put Back was not tried. Media copies keep coded names. | None recorded. |
| SS-081 · CX2-S2 | None recorded. | None recorded. |
| SS-082 · CX2-S3 | None recorded. | None recorded. |
| SS-083 · CX2-S4 | None recorded. | None recorded. |
| SS-084 · coordinator | A test build still names 7 paths, and the check prints a note. No new release build was made. The check knows only the Mac it runs on, so run it where the app was built. | None recorded. |
| R2-1 · Security concern U-7 | Names are not looked up. A public name or link that leads to a private address is not caught. Neither is a preview image address. | None recorded. |
| R2-2 · Found by the Import engineer | If the engine is killed during the copy, a hidden `.partial` file can remain. On a drive without hard links there is a very short gap between the check for an existing file and the rename. A file created in that gap would be replaced. | None recorded. |
| R2-3 · CTO deduction | Released builds do not check. Whoever changes the format must raise the number in two files. The launch page for this case was not viewed. | None recorded. |
| R2-4 · Support deduction | None recorded. | None recorded. |

### 7.3 Test runs the engineers report

| Group | Reported result |
|---|---|
| Build | At d724690: 44 script tests and 131 engine tests pass. At 1252982: interface tests at 15.0, 101 run, 1 skipped, 0 failed |
| Import | 152 engine tests pass. Swift: 43 and 35 pass |
| Voice | 181 Voice, 15 StudioKit and 14 shell tests pass. The four commits were tested together |
| Wire | 54 run, 53 passed, 1 opt-in test skipped |
| Edit | 286 tests pass in the 27.0 runner. 284 passed at 15.0, before the last commit |
| Stream | The stream suite passes. No total is given in the record |
| Shell, on the merged rooms | 480 run and 23 skipped in one test system, 599 passed in the other, 0 failed. The packaged probe exits 0 |

### 7.4 Decisions

- **SS-041:** The owner approved the downloads. The coordinator made them. The hashes come from the package index for the same 50 pins.
- **SS-080:** Support advised against renaming a file in the Trash. The engineer renames it on the way there, and the library restores its own name after Put Back.
- **SS-011:** The speed limit is 300 ms, not the 150 ms that Performance suggested. The engineer says that 150 ms would fail a good app on a busy Mac.
- **SS-067:** A missing licence text now fails a test build too, not only a release.
- **SS-072 and SS-076:** Both grew from the listed lines to every caption in every room. One scan now guards them.
- **SS-012:** "Move Original to Trash…" was proposed and not built. The owner decides.

### 7.5 Mistakes and side effects

- The first form style for Wire (eea7749) greyed the titles of buttons and links in a row, so they looked turned off. 44b1d46 corrected it.
- Build 24 is already released with the private folder names described in SS-084. The correction reaches only new builds.
- Any change to `Engine` or `Licenses` now makes a build replace the engine first.
- The CISO traced the Contacts request in section 5 to the test runner. More than 100 logged launches of the app show no such request.

### 7.6 Where the records differ from the code or from each other

- **R2-2:** The Import record says that a backup never replaces an existing file, even one that appears during the copy. That holds on drives with hard links. On other drives, `Engine/videoshadows/storage.py` checks for the file and then renames, so a very short gap remains. It is listed as a known limit in 7.2.
- **SS-084:** The first description said that both files held the home folder path. The build record's new check found the home folder of build 24 only in the Python settings. In the local test build, `.links` names a build folder on another drive.
- **SS-084:** The build record first lists `.links` as "not fixed" and later as fixed. The code has the correction.
- **SS-041:** The Voice record says that no real install was run. That is true of the engineer. The coordinator ran one: 50 packages were installed from their hashes and imported, and altered hashes were refused. The voice model was not downloaded. That was the coordinator's run, not the engineer's and not a reviewer's. In Round 3 the CTO also installed all 50, offline from a local cache.
- **SS-011 and SS-078:** The first Edit record said that arrow keys move a slider exactly one step. With the menu present, Left and Right moved the playhead.
- **SS-042:** This log and the register had named the wrong test. The correct one is test_bundled_links_open_beside_the_document.
- **Command-K:** Recorded at P4. UX rated it P3, and Product and the Chief rated it P4. The board majority decides.

### 7.7 Merges

d897be2 (Stream and Build), b0f1961 (Voice), e9b360d (Wire), ad2554a (Import), 40c2931 (Edit) and 74d5ba8 (Shell). a2acaab joins them to the board's reports.

## 8. Third round

The reviewers checked e4dfff0. Corrections made after it are on `review/board-1` up to 7ed82a3, except where a row says otherwise.

**This section keeps the state that was recorded at 7ed82a3.** Section 9 replaces it for SS-023, SS-048, SS-085, SS-086, SS-088, SS-089, SS-090 and SS-093.

### 8.1 What the reviewers found at e4dfff0

"Read" means that the reviewer checked it by reading only. Limits are in the register.

| Item | Verified by running | Read | Reopened | State at 7ed82a3 |
|---|---|---|---|---|
| SS-010 | Accessibility | Accessibility, for two parts of Stream | None | Verified. A later change is pending |
| SS-011, speed check | Performance | None | None | Verified |
| SS-012, kept passage | Reliability | None | None | Verified |
| SS-016, beyond report privacy | Support | Support, for the removal steps | None | Verified, partly by reading |
| SS-022 | CISO; Product, for the text | None | None | Verified |
| SS-023 | Support, for the Round 2 cause | None | CISO, P3 | Being corrected |
| SS-026, clean engine build | CTO | None | None | Verified |
| SS-028, two added suites | CTO | CTO, for the run at 15.0 | None | Verified, partly by reading |
| SS-032, Guide text | Principal Engineer | Reliability | None | Verified |
| SS-039 | None | None | CISO, P3 | Corrected, pending |
| SS-040, failure messages | Reliability | None | None | Verified |
| SS-041 | CTO and CISO | None | None | Verified |
| SS-048 | UX and Product, for recordings and replays | None | QA, P3 | Being corrected |
| SS-061 | Product and QA | None | None | Verified |
| SS-066 | CTO | None | None | Verified |
| SS-067 | CTO and CISO | None | None | Verified |
| SS-068 | Principal Engineer | None | None | Verified |
| SS-069 | Principal Engineer | None | None | Verified |
| SS-070 | Principal Engineer | None | None | Verified |
| SS-071 | None | QA | None | Checked by reading only |
| SS-072 | UX | None | None | Verified |
| SS-073 | UX | None | None | Verified |
| SS-074 | UX | UX, for the timer | None | Verified, partly by reading |
| SS-075 | Performance, on a simulated clock | None | None | Verified |
| SS-076 | Accessibility, for six rooms | None | UX, for Quick Preview, P3 | Corrected, pending |
| SS-077 | Principal Engineer and Reliability | None | None | Verified |
| SS-078 | Accessibility | None | None | Verified |
| SS-079 | Product | None | None | Verified |
| SS-080 | Support | Support, for Put Back | None | Verified, partly by reading |
| SS-081 | CISO and Support | None | None | Verified |
| SS-082 | Support | None | None | Verified |
| SS-083 | QA and Support | None | None | Verified |
| SS-084 | CISO and CTO, for the test build | None | None | Verified for the test build |
| R2-1 | CISO | None | None | Verified |
| R2-2 | QA and Reliability | None | None | Verified |
| R2-3 | CTO | None | None | Verified |
| R2-4 | Support | None | None | Verified |

Reliability also ran Import's restore from end to end. Performance withdrew its Round 2 deduction for Stream's first visit. It had not recorded that Voice was set to Dark.

### 8.2 Corrections after e4dfff0

**All results in this table are the engineers' own claims.** No reviewer has checked them.

| Item | Cause | Change | Files | Regression test | Commit | Engineer's claim: before | Engineer's claim: after | State at 7ed82a3 |
|---|---|---|---|---|---|---|---|---|
| SS-010, SS-096 | Opening the library set the banner without an announcement. | The room speaks its opening news once, when it is on screen. Voice's other silent messages are spoken too: library unavailable, transcription cancelled, microphone replaced, unreadable audio, and engine results. A restored draft no longer replaces the missing-files message. | `Sources/VoiceShadows/DraftAutosave.swift`, `Sources/VoiceShadows/StudioLifecycle.swift`, `Sources/VoiceShadows/StudioSession.swift`, `Sources/VoiceShadows/StudioSettings.swift`, `Sources/VoiceShadows/VoiceEditor.swift`, `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/VoiceShadowsTests/OpeningNewsTests.swift` | OpeningNewsTests (5) | 6b6cac3 | All 5 failed, with 17 issues | They pass | Merged, pending |
| SS-023, SS-088 | An address was recognised only by its scheme, "www." or a query. | Names with a password, hosts with a path, port or query, and bare IP addresses are recognised without a scheme and cut to the host. Long backslash runs are fast. | `Engine/tests/test_report.py`, `Engine/videoshadows/runtime.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift` | 4 new tests in Engine/tests/test_report.py; aTypedAddressIsNotInTheReport | 1ffc02b | Site, name and path stayed | They pass. A random check of 120,000 lines found no leak | Being corrected. On `review/ss-import`, not merged |
| SS-039 | Help opened a private form that cannot take reports while private reporting is off. | Help opens `SECURITY.md`. The page starts with a warning against public details, then the route that works today. | `SECURITY.md`, `Sources/StudioKit/StudioSupport.swift`, `Tests/StudioKitTests/SupportTests.swift`, `docs/Guide.md`, `scripts/tests/test_documents.py` | SupportTests; scripts/tests/test_documents.py | 780e270 | Both failed | They pass | Merged, pending |
| SS-048 · scan, SS-091 | The scan read one line at a time and skipped text blocks. | Voice's sample says "Shadow Studio". The scan reads text blocks in every source folder. Three lines in Wire's agent skill were changed too. | `Resources/SKILL.md`, `Sources/VoiceShadows/Models.swift`, `Sources/WireShadows/Engine.swift`, `Tests/VideoShadowsUITests/ProductNameTests.swift` | ProductNameTests; theAgentSkillUsesCurrentNames | 27d870d | 4 finds | None | Merged, pending |
| SS-048 · folders | New downloads and clips used the old prefix. | New folders are named `Shadow Studio <id>`. Folders with either older prefix are still found. None is renamed. | `Engine/tests/test_download.py`, `Engine/tests/test_library.py`, `Engine/tests/test_names.py`, `Engine/videoshadows/library.py`, `Engine/videoshadows/media_tools.py`, `Engine/videoshadows/runtime.py`, `Tests/VideoShadowsUITests/Fixtures.swift` | Engine/tests/test_names.py; new cases in test_library.py and test_download.py | 8cc616d | Failed on the old name | They pass | Being corrected. On `review/ss-import`, not merged |
| SS-076 | A see-through surface takes its tone from what is behind it, so no fixed ink reads on it. | The Quick Preview card is solid. So are Capture's countdown, Edit's problem banner, Import's messages and all eight popovers. Stream's paused label has a dark surface. | `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/ViewerPane.swift`, `Sources/SnapShadows/Features/MenuBar/Countdown.swift`, `Sources/SnapShadows/Features/Preview/QuickPreview.swift`, `Sources/StreamShadows/UI/Components/AudioMixerPanel.swift`, `Sources/StreamShadows/UI/Components/StudioNotices.swift`, `Sources/StreamShadows/UI/ContentView.swift`, `Sources/StudioKit/ReadableText.swift`, `Sources/VideoShadowsUI/Components.swift`, `Sources/VoiceShadows/RecordingView.swift`, `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/ReaderListView.swift`, `Tests/SnapShadowsTests/AccessTests.swift`, `Tests/SnapShadowsTests/InterfaceTests.swift`, `Tests/StudioKitTests/ReadableTextTests.swift` | testFloatingPanelsReadOverAnyWindow, wordsSitOnSolidSurfaces | 4ef97ae | Failed, for example 1.87:1. The scan gave 11 issues | They pass. The detail line measures 8.36:1 or better over white and black | Merged, pending |
| SS-085 · app side | Wire took the installed app's name for its settings when a run named no Wire folder. | Only the shipped app may use its own settings. Every other process gets a test name. | `Sources/WireShadows/Paths.swift`, `Tests/WireShadowsTests/WireRoomTests.swift` | onlyTheShippedAppOpensItsOwnSettings | bd4e592 | 11 issues | It passes | Corrected in part, pending |
| SS-086 | The command needed removed items, but the first step had already deleted them. | The library remembers an unfinished erase. The command stays on until the erase finishes, also after a restart. | `Engine/tests/test_erase.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift` | Engine/tests/test_erase.py; anUnfinishedEraseCanBeFinishedLater | e37e783 | The command was off | They pass | Being corrected. On `review/ss-import`, not merged |
| SS-087 | The page named instructions and gave no way to open them. | The page has the Backup Instructions button. Return opens it. | `Sources/WireShadows/BackupView.swift`, `Sources/WireShadows/LaunchView.swift`, `Sources/WireShadows/SettingsView.swift`, `Tests/WireShadowsTests/WireRoomTests.swift` | theUnavailableLibraryPageOpensTheInstructions | 8d9c331 | Nothing opened | It passes | Merged, pending |
| SS-089 | One refused link ended the reading of the whole page. | The link is skipped, and the customer is told once for each site. | `Engine/tests/test_discovery.py`, `Engine/videoshadows/discovery.py` | 2 new tests in Engine/tests/test_discovery.py | 5506ecb | Nothing was found | The other links are found | Being corrected. On `review/ss-import`, not merged |
| SS-090, O-33 | Damage was recognised only while the library was being opened. | When the database reports damage in any action, Import closes the library and offers Restore a Backup or an empty library. The damaged file is kept. Other database errors are in plain words. | `Engine/tests/test_damage.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/cli.py`, `Engine/videoshadows/engine.py`, `Engine/videoshadows/media_tools.py`, `Engine/videoshadows/recovery.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Tests/VideoShadowsUITests/LibraryRestoreTests.swift` | Engine/tests/test_damage.py (11); damageFoundLaterIsNamedAndCanBeRepaired | eeed9f0 | 21 failures and 2 errors | They pass | Being corrected. On `review/ss-import`, not merged |
| SS-092 | The words were not updated with the default. | Words only. They now describe the default and the Unread filter correctly. | `Sources/WireShadows/SettingsView.swift`, `Tests/WireShadowsTests/WireAppearanceTests.swift`, `Tests/WireShadowsTests/WireRoomTests.swift` | theMarkingNoteMatchesTheDefault | 4961156 | It failed | It passes | Merged, pending |
| SS-093 | Nothing recorded that the queue was paused. | The pause is saved in the library and holds after a restart, in the app, the background queue and the command line. The button reads Resume Queue. The privacy document says what the background queue starts. | `Engine/tests/test_queue.py`, `Engine/videoshadows/background.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/cli.py`, `Engine/videoshadows/engine.py`, `Engine/videoshadows/storage.py`, `Resources/PRIVACY.md`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/Components.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Sources/VideoShadowsUI/JobTables.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Tests/VideoShadowsUITests/QueuePauseTests.swift`, `scripts/tests/test_documents.py`, `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift` | Engine/tests/test_queue.py (10); QueuePauseTests (5) | bf025b1, bd86835 | 8 of the 10 engine tests failed. The other 2 guard existing behaviour | They pass | Being corrected. On `review/ss-import`, not merged |
| SS-094 | The guide and the export text named another app. | Both name Import and Inspect. The stored fields stay. | `Resources/RESEARCH_LIBRARY.md`, `Sources/WireShadows/LibraryStore.swift`, `Tests/WireShadowsTests/WireRoomTests.swift` | wireSendsPeopleToImport | d32ed33 | It failed | It passes | Merged, pending |
| SS-095 | The whole list of prefixes was copied for every element that declared one. | A feed with more than 256 prefixes in force at once is refused. | `Sources/WireShadows/RSSClient.swift`, `Tests/WireShadowsTests/WireFeedTests.swift` | aFeedMadeOfPrefixesIsRefused | bbad59e | 3 issues | It passes | Merged, pending |
| SS-097 | A test is not the active app, so macOS drew the grey selection. | The test draws the coloured selection and checks that it is there. A second test proves that fixed ink fails on it. | `Tests/StudioKitTests/ReadableTextTests.swift` | rowDetailsReadWhenSelected, fixedInkIsTooFaintOnTheSelection | 2dbc918 | No failing run is recorded | They pass | Merged, pending |
| R3-1 | The API gave only the version of the agent contract. | It also gives the Studio version and build. The guides explain the difference. | `Resources/API_CONTRACT.md`, `Resources/SKILL.md`, `Sources/WireShadows/APIContract.swift`, `Tests/WireShadowsTests/WireRoomTests.swift` | theAPISaysWhichStudioBuildAnswered | 3c8a03a | It failed | It passes | Merged, pending |
| R3-2 | Wire was still built in Swift 5 mode. | Five lines in four files put Wire in Swift 6 mode. | `Package.swift`, `Sources/WireShadows/Coverage.swift`, `Sources/WireShadows/Models.swift`, `Sources/WireShadows/XText.swift` | The Wire and shell suites | 92ede41 | 29 compile errors on a trial copy | They pass | Merged, pending |
| R3-3 | The README did not mention the release project. | One paragraph names it and says what to change first. | `README.md`, `scripts/tests/test_documents.py` | test_a_maintainer_can_find_the_release_steps | 17207f9 | It failed | It passes | Merged, pending |
| SS-085 · test side | Tests opened rooms without private folders and left settings behind. | Not finished. | None yet | None yet | None | Not recorded | Not recorded | Being corrected on `review/ss-edit` |
| R3-4 · release tool | The tool did not check what it signed, and could use a retired environment. | It checks after signing, after export and after unpacking. It stops without Studio's own environment, or with a build number that is not above 24. | Outside this repository | 13 Studio tests in the tool | b104c6d, in the tool's own repository | 12 of the 13 failed | All 26 of its tests pass. A rehearsal with a test signature passed | Pending |

### 8.3 Remaining risk

| Item | Remaining risk, from the engineer's record |
|---|---|
| SS-010, SS-096 | Not heard with VoiceOver. The engine buttons have no test. The scan covers banners only. |
| SS-023, SS-088 | `data:` addresses, and addresses with unescaped spaces inside other text. |
| SS-039 | The page shows only after it is on the main branch on GitHub. The links were not opened. Only the owner can turn on private reporting. |
| SS-048 · scan, SS-091 | Installed skill files keep the old words until the customer updates them. A draft that still holds the old sample now counts as the customer's own text. |
| SS-048 · folders | A hidden folder for unfinished downloads keeps its old name on purpose. |
| SS-076 | macOS 15 was not run. The popovers were seen with a sample view. Edit's banner and Stream's label were not viewed. |
| SS-085 · app side | The test side is still being corrected. |
| SS-086 | None recorded. |
| SS-087 | The page was not viewed on screen. VoiceOver's reading was not tested. |
| SS-089 | None recorded. |
| SS-090, O-33 | Damage that no action touches is not found. |
| SS-092 | None recorded. |
| SS-093 | Pausing a Quick Download before it has found anything loses that address, as before. Watched sources are still checked while paused. |
| SS-094 | None recorded. |
| SS-095 | The Mac's own reader still takes about 2.5 seconds for one element with 100,000 prefixes. |
| SS-097 | On a sidebar selection, the test asks only that the detail reads no worse than the title. |
| R3-1 | The test checks the answer, not a call to a running listener. |
| R3-2 | Built only with Xcode 27.1, in debug. GitHub uses Xcode 27. |
| R3-3 | None recorded. |
| R3-4 · release tool | A real signature, Apple's answer and Gatekeeper were not tried. The tool has no remote copy. |

### 8.4 Test runs the engineers report

No full run of 7ed82a3 is on record.

| Group | Reported result |
|---|---|
| Build | 50 script tests pass. The rehearsal took 9.5 minutes |
| Voice | 186 Voice tests pass. 4 name tests and 8 Wire room tests passed before the last Voice commit |
| Wire | Before SS-085: 58 Wire and 14 shell tests, 1 skipped in each, no failures. With SS-085: 59 Wire and 12 shell tests, no failures. The room appearance test then passed alone |
| Shell | On its own branch: 481 XCTest run, 23 skipped, **1 failed**. 601 Swift Testing passed. The probe passed |
| Import | Not finished |
| Edit | Not finished |

**The one failure:** testSoftwareGameplayLowMotionBitrateStaysConstant decoded 124 of 150 pictures. The Mac was very busy. The test passed alone on the same build. It was not run on the starting commit. No encoder code was changed.

### 8.5 Decisions

- **SS-039:** Help opens the policy page, not the private form. Only the owner can turn on private reporting.
- **SS-076:** The whole card is solid. The engineer found that smaller than a solid strip. The glass look is gone from it.
- **SS-092:** The words changed and the default stayed. The comment beside the default and `Resources/RESEARCH_LIBRARY.md` both say that it is meant to be on.
- **SS-093:** A pause also holds items with a set time. They start when the customer resumes.
- **SS-095:** The limit is 256 prefixes in force at once. The Principal Engineer had suggested about 100.
- **Import's dark column:** not a defect. The white cards appear only in pictures drawn off screen.

### 8.6 Mistakes and side effects

- **The review replaced settings of the installed app (SS-085).** A test added for SS-006 (96f84af) opened Wire without a private folder. It saved a test library's settings over those of the installed app, because macOS keeps preferences for each user even with a private home folder. The earlier values cannot be recovered. By the coordinator's account, no Wire library exists on this Mac, and the installed app ignores saved Wire settings in that case.
- **A private home folder was not enough.** The test script gave each run one. That does not separate preferences.
- **SS-069 caused SS-095.** The correction for feed dates made a hostile feed slow.
- **The correction for SS-076 had made one line fainter.** The new ink did not suit Quick Preview's see-through card.
- **Shared test settings changed some Round 2 timings.** All test launches share one preferences file. One experiment left it on Light for a little over an hour. The Stream engineer reported it and set it back.

### 8.7 Where the records differ from the code or from each other

- **SS-023 and SS-088:** Support verified SS-023 and raised the remaining case as a new defect. The CISO reopened SS-023 for the same case. The coordinator asked for both, so one fault has two entries.
- **SS-048:** UX and Product verified it, and QA reopened it. They checked different names.
- **SS-076:** Accessibility verified it, and UX reopened it. Accessibility measured rooms, and UX also measured Quick Preview.
- **SS-022:** The CISO found no other untrue statement in the privacy document. Product found one phrase incomplete. It is part of SS-093.
- **SS-040 and SS-086:** Reliability found that each message was correct. Support found that its next step could not be followed.
- **SS-010:** Accessibility recorded one older gap in Voice. The Voice engineer then found several more silent messages.
- **SS-039:** Two reviewers had checked it by reading in Round 2. Both had said that they could not check GitHub. The coordinator later found that private reporting is off.
- **Import:** The engineer's record calls every item fixed. The branch is not merged and the coordinator reports it as unfinished. The register follows the coordinator.
- **Import, files:** The record for SS-086 leaves out `Sources/VideoShadowsUI/Commands.swift`. The record for SS-048 names test_erase.py, but 8cc616d does not change it.
- **SS-085:** It appears in a commit and in the coordinator's message. No engineer's record describes it.
- **SS-085, effect:** The coordinator's account covers Wire's settings only. In the code of 96f84af, Wire saved its appearance under the key that Voice also reads (traced). The installed app's Voice appearance may therefore have changed too. No record says that anyone has checked.

### 8.8 Merges

0d9492a (Build), 5529394 (Voice), ab620a4 (Wire) and 7ed82a3 (Shell). Import and Edit are not merged. Stream had no commit in this round.

## 9. After Round 3

Range: 7ed82a3 to 22352c6. Sources: the Round 3 sections of the Import and Edit engineers' records, the coordinator's record and the git history.

**Every result in this section is the claim of the person who made the correction.** When this section was written, no reviewer had checked any of them. Round 4 has since. A complete local check of 96ec9c0 passed. It is in `16-REGRESSION-REPORT.md`, section 11, and it verifies no defect by itself.

**Who must verify.** Nobody approves their own correction. The names below come from the plan for Round 4. The names of those who did check are in the register.

### 9.1 Import

The Import engineer made these six corrections and calls each of them fixed. They were merged in f9703a8.

#### SS-093 · P2 · Pause Queue in Import does not stay paused

- **Status:** Verified by running (Round 4, Principal Engineer, QA, Performance, Reliability, Accessibility and Product).
- **Cause:** Pause only stopped the running task. Nothing recorded that the queue was paused. The automatic start, every 5 seconds, and the background queue then began the next item.
- **What changed:** The library now saves the pause. While it is set, nothing takes a waiting item: not the app, a relaunch, the background queue or the command line. The background queue also stops its own running download within about a second. The stopped item goes back to waiting. After Resume, it continues from its partial file. The button reads Resume Queue. The window and the status bar say that the queue is paused and how many items wait. Stop also pauses a running queue. The privacy document and Background Settings now say that the background queue starts waiting and scheduled downloads, and that it starts nothing while the queue is paused.
- **Decision:** A pause also holds items with a set time. If that time passes, they start when the customer resumes, and the schedule sheet says so. An item that the customer chooses still downloads, alone.
- **Commits:** bf025b1, bd86835
- **Files:** `Engine/tests/test_queue.py`, `Engine/videoshadows/background.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/cli.py`, `Engine/videoshadows/engine.py`, `Engine/videoshadows/storage.py`, `Resources/PRIVACY.md`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/Components.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Sources/VideoShadowsUI/JobTables.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`, `Tests/VideoShadowsUITests/QueuePauseTests.swift`, `scripts/tests/test_documents.py`
- **Regression tests:** Engine/tests/test_queue.py (10) and QueuePauseTests (5). The rendering test also draws the paused queue, the schedule sheet and Background Settings.
- **Before:** Executed: 8 of the 10 engine tests failed. The other 2 guard existing behaviour.
- **After:** Executed: they pass.
- **Remaining risk:** Pausing a Quick Download before it has found anything loses that address, as before. Watched sources are still checked while the queue is paused. What they find waits.
- **Side effects:** None recorded.
- **Who must verify:** The Principal Engineer, QA, Performance, Reliability, Accessibility, Product and Support. The Import engineer may not verify it.

#### SS-023 with SS-088 · P2 · Import support reports keep addresses and credentials they promise to remove

- **Status:** Verified by running (Round 4, CISO and Performance). SS-088 is the same fault, reported twice. One correction covers both numbers.
- **Cause:** An address was recognised only by its scheme, "www." or a query.
- **What changed:** The cleaning now recognises addresses without a scheme: a name with a password, a host with a path, port or query, and IPv4, IPv6 and international hosts. Each is cut to its host. The app's activity lines pass through the same cleaning. Very long runs of backslashes are no longer slow (O-37).
- **Commits:** 1ffc02b
- **Files:** `Engine/tests/test_report.py`, `Engine/videoshadows/runtime.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression tests:** Four new tests in Engine/tests/test_report.py: test_a_typed_address_keeps_only_its_host_in_the_report, test_an_address_without_a_scheme_keeps_only_its_host_in_the_report, test_a_name_and_password_without_a_scheme_are_never_shown and test_ordinary_words_with_a_slash_or_a_sign_survive. Also aTypedAddressIsNotInTheReport in ImportPrivacyTests.
- **Before:** Executed: the site, the name and the path stayed in the report.
- **After:** Executed: the tests pass. A separate random check of 120,000 lines in three shapes found no leak.
- **Remaining risk:** Two shapes are not covered: `data:` addresses, and an address with unescaped spaces inside other text. The engineer says that the engine writes neither.
- **Side effects:** None recorded.
- **Who must verify:** The CISO and Performance. Support also checks SS-088. The Import engineer may not verify it.

#### SS-089 · P3 · One link with a name and password hides the rest of a page in Import

- **Status:** Verified by running (Round 4, CISO and Performance).
- **Cause:** One refused link raised an error that ended the reading of the whole page.
- **What changed:** The refused link is skipped. The log says "This page has a link with a name or password in it", names the host and says that the link was skipped. It does not show the name or the password.
- **Commits:** 5506ecb
- **Files:** `Engine/tests/test_discovery.py`, `Engine/videoshadows/discovery.py`
- **Regression tests:** test_a_link_with_a_password_does_not_hide_the_others and test_a_refused_playlist_entry_does_not_hide_the_others, in Engine/tests/test_discovery.py.
- **Before:** Executed: nothing was found on the page.
- **After:** Executed: the other links are found.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.
- **Who must verify:** The CISO and Performance. The Import engineer may not verify it.

#### SS-086 · P3 · After an incomplete erase, Import turns off the command it recommends

- **Status:** Verified by running (Round 4, UX, Reliability, Accessibility and Support).
- **Cause:** The command needed removed items, but the first step had already deleted them.
- **What changed:** The library saves an unfinished erase in the same step as the deletion. It clears that mark when the file is clean. Until then the command stays on, also after a relaunch, and asks "Finish erasing removed items?"
- **Commits:** e37e783
- **Files:** `Engine/tests/test_erase.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression tests:** Engine/tests/test_erase.py, and anUnfinishedEraseCanBeFinishedLater in ImportPrivacyTests, which includes a relaunch.
- **Before:** Executed: the command was off.
- **After:** Executed: the tests pass.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.
- **Who must verify:** UX, Reliability, Accessibility and Support. The Import engineer may not verify it.

#### SS-090 · P3 · Import never says that a library with damaged pages is damaged (with O-33)

- **Status:** Verified by running (Round 4, Reliability).
- **Cause:** Damage was recognised only while the library was being opened. Elsewhere it was treated as an ordinary failure, or the database's own text was shown.
- **What changed:** When the database reports damage in any request, task or background check, Import closes the library for that run. It shows the existing bar, which offers Restore a Backup and Start with an Empty Library. After that, nothing is written to the damaged file. A restore moves that file to Replaced Library. Other database errors are in plain words. A backup folder that is missing or read-only has its own message.
- **Decision:** No check was added at launch. Only a backup that failed its own check examines the library.
- **Commits:** eeed9f0
- **Files:** `Engine/tests/test_damage.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/cli.py`, `Engine/videoshadows/engine.py`, `Engine/videoshadows/media_tools.py`, `Engine/videoshadows/recovery.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Tests/VideoShadowsUITests/LibraryRestoreTests.swift`
- **Regression tests:** Engine/tests/test_damage.py (11), and damageFoundLaterIsNamedAndCanBeRepaired in LibraryRestoreTests. The second test also checks that the damaged file stays the same, byte for byte.
- **Before:** Executed: 21 failures and 2 errors in test_damage.py.
- **After:** Executed: the tests pass. With the reviewer's own damage script, Import also names the damage at 25%, 50% and 75%.
- **Remaining risk:** Damage that no action touches is not found.
- **Side effects:** None recorded.
- **Who must verify:** Reliability and Support. The Import engineer may not verify it.

#### SS-048 · P3 · Old product names and versions appear to customers (the folder names)

- **Status:** Verified by running (Round 4, QA and Product).
- **Cause:** New downloads and clips used the old prefix.
- **What changed:** New downloads and clips go into `Shadow Studio <id>`. Folders with the older prefixes, `VideoShadows-` and `VideoBot-`, are still found, reused, clipped and moved, and Erase still keeps them. None is renamed. The hidden folder for unfinished downloads keeps its old name, so that half-finished downloads continue after the update. The other part of this correction, the name scan, was merged earlier (27d870d, section 8.2).
- **Commits:** 8cc616d
- **Files:** `Engine/tests/test_download.py`, `Engine/tests/test_library.py`, `Engine/tests/test_names.py`, `Engine/videoshadows/library.py`, `Engine/videoshadows/media_tools.py`, `Engine/videoshadows/runtime.py`, `Tests/VideoShadowsUITests/Fixtures.swift`
- **Regression tests:** test_new_files_and_folders_use_the_current_name and test_folders_from_every_earlier_version_are_found, in Engine/tests/test_names.py. There are also new cases in test_library.py and test_download.py.
- **Before:** Executed: the tests failed on the old name.
- **After:** Executed: they pass.
- **Remaining risk:** The doubled ending in `harbor.mp4.mp4` (O-38) was not assigned, and it is still there.
- **Side effects:** None recorded.
- **Who must verify:** QA and Product. The Import engineer may not verify it.

### 9.2 Tests

The Edit engineer made this correction.

#### SS-085 · P2 · A test run could replace the installed app's Wire settings (the test side)

- **Status:** Verified by running (Round 4, CTO, Principal Engineer, CISO, QA and Reliability). The app side (bd4e592) is in section 8.2. Both sides are merged.
- **Cause:** RoomAppearanceTests and ShellTests never named folders of their own. They were safe only when another suite ran first in the same process. Tests also left settings files behind, because macOS writes such a file a few seconds late. Deleting it at once brings back an empty file.
- **What changed:** Each test process now has one folder for its files and its settings. The folder is removed when the process ends, also after a failed test. If a process is killed, the next run in the same place removes its folder. One shared helper names test folders for Edit, Wire, Voice and Import. It stops the process if Wire's settings name is not a test name. A guard test reads all test files and names each line that goes around the helper.
- **Commits:** 0d230bb, merged as 96ec9c0
- **Files:** `Package.swift` and 25 test files. The register lists them under SS-085. No product code changed.
- **Regression tests:** TestCleanupTests and TestRoomsTests. The register names each test.
- **Before:** Executed: the guard test failed with 18 issues on the old files. One run of the old tests left 18 settings files with test names and one folder.
- **After:** Executed: with the four old files put back, the guard test named exactly those four. RoomAppearanceTests passed alone, and the installed app's settings file kept its time. Measured: after a full run, 61 new names had appeared in the two folders that the engineer compares, and none of them came from Studio.
- **A broken rule, reported by the engineer:** Tests may run only through the board's test script. For the "before" run, this engineer used a copy of that script and pointed it at the real temporary folder. The engineer reported this itself. All its later runs used the board's script.
- **What was left, and what was removed:** That run left 18 settings files with test names and a folder of 89 MB. The engineer deleted both, and also the copy of the script. Older leftovers from the runs of all branches stay, as the engineer had been asked: about 620 settings files and 7 folders.
- **What cannot be known:** The engineer's own full run in Round 1 may have been one of the runs that wrote to the owner's settings. The engineer cannot tell.
- **Failures on the way:** The test of the guard itself, theCheckFindsWhatUsedToBeLeftBehind, failed once, because the guard missed one way of writing a folder name. That was corrected, and samples were added. The first version of the guard took 112 seconds. It now takes 3.
- **Remaining risk:** The guard test reads text, so a room that is opened through a new kind of helper needs a new pattern. It does not cover Capture or Stream (SS-106). A fault soak that is given no folder of its own loses its log when it ends. Each run of the packaged probe still leaves two settings files (SS-105).
- **Side effects:** The isolation audit names one, for the correction of SS-085 as a whole. In a test copy, one Wire command reads a made-up settings name (SS-108).
- **Who must verify:** The CTO, the Principal Engineer, the CISO, QA and Reliability. The Edit engineer may not verify the test side, and the Wire engineer may not verify the app side.

### 9.3 Scripts

The coordinator made this correction, after GitHub's first run on this branch had failed.

#### SS-098 · P3 · Two bundle path tests fail on GitHub's runner

- **Status:** Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (Round 4, CTO).
- **Cause:** On GitHub, `scripts/bundle.py` leaves out the runner's shared home folder (d724690, the correction of SS-084). Two tests did not expect that.
- **What changed:** The two tests now clear the variable that marks GitHub's runner. A new test covers the runner's own case. `scripts/bundle.py` did not change.
- **Commits:** 22352c6. The coordinator made it directly on `review/board-1`.
- **Files:** `scripts/tests/test_bundle.py`
- **Regression tests:** test_a_hosted_runner_leaves_out_only_its_shared_home_and_says_so.
- **Before:** Executed (GitHub, 96ec9c0): 2 of the 50 script tests failed.
- **After:** Executed (coordinator): all 51 script tests pass, with and without `GITHUB_ACTIONS=true`. Executed (GitHub, 22352c6): the step that had failed passed.
- **Remaining risk:** None recorded.
- **Side effects:** None recorded.
- **Who must verify:** Somebody other than the coordinator, who may not approve this correction. The plan for Round 4 names nobody yet.

### 9.4 Test runs the engineers report

| Group | Reported result |
|---|---|
| Import | At bd86835, all 181 engine tests passed in 176 s, and 86 Swift tests of Import passed. At 567f8c9, which includes the app side of SS-085, the same 86 and 13 Wire room tests passed. 21 document and guide tests passed. RoomAppearanceTests was in none of these runs. The packaged app was not run |
| Edit, for the test side of SS-085 | One full run on the engineer's own branch, before Import's corrections were merged: 481 XCTest tests, 23 of them skipped, and 654 Swift Testing tests. No failures. Not run: `scripts/workflows.sh`, the fault soak, the full-disk tests, design version 15.0 and the macOS 15 compiler |

### 9.5 Mistakes and side effects

- **A rule was broken in the "before" run for SS-085.** The entry in 9.2 has the details.
- **The review's own work caused three of the new defects.** Two tests did not expect what d724690 does on GitHub (SS-098). A test from f4ed5a1 does not compile in release mode (SS-099). The correction of SS-085 has a side effect in test copies (SS-108).
- **A new Import test failed twice before its final form.** It expected an unchanged file, but the app writes its default presets at first start. The engine itself had changed nothing.
- **The board's own check had two faults.** They are in `16-REGRESSION-REPORT.md`, section 13.

### 9.6 Where the records differ from each other or from earlier sections

- **Import:** Section 8.7 says that the branch was not merged and that the coordinator reported it as unfinished. It was merged in f9703a8.
- **SS-023 and SS-088:** Section 8.7 calls them one fault with two entries. Both numbers stay. The totals now count the fault once, under SS-023.
- **SS-085, the records:** Section 8.7 says that no engineer's record describes this defect. The Edit engineer's record now describes the test side. The app side is still described only by its commit and the coordinator.
- **SS-085, the effect:** Section 8.7 says, from the code alone, that the installed app's Voice appearance may have changed too. The coordinator's record now says that the same test wrote a lowercase key named `appearance`, with the value `system`, into the installed app's settings. The Light or Dark choice of Voice may therefore have been reset. Nobody has been able to check that without reading the owner's settings. The old values cannot be recovered.

### 9.7 Merges

f9703a8 (Import) and 96ec9c0 (Edit, tests only). 22352c6 is a direct commit. On the engineers' own branches, 7b49850 and 887d1aa brought newer code to Edit, and 567f8c9 brought the app side of SS-085 to Import.

### 9.8 Still open when this section was written

**Later:** SS-099 to SS-112 are corrected and verified. See section 10.

SS-099 to SS-113 are open. Two engineers are correcting SS-099 to SS-112 in separate working copies. SS-113 is about copies that the review left behind, and the coordinator removes them. Nothing of that is merged, and this log does not describe it. The defects are in the register.

## 10. The isolation corrections, Round 4 and after it

Range: 22352c6 to a46d52a. Sources: the records of the build engineer and the shell engineer, the coordinator's notes in them, the reviewers' records and the git history. The board's own document commits are 20b8a0e, a3427f4, 056694b and 254b202.

### 10.1 Isolation corrections, checked in Round 4 at 0ac90d2

The build engineer corrected SS-102 to SS-105, SS-107, SS-109 and SS-112. The shell engineer corrected SS-099 to SS-101, SS-106, SS-108, SS-110 and SS-111. The coordinator made 0ac90d2. For each one, the engineer's record says that the check failed on the old code or rule and passes on the new. Independent checkers repeated most of the failing runs.

| Defect | Commits | What changed | Regression tests | Status |
|---|---|---|---|---|
| SS-099 | d9dc875 | The test saves its picture through the real coordinator and store, with stand-ins that other tests already use. `AppDelegate` and `AppModel` accept a ready model and coordinator. The app starts them as before. | The corrected test in AccessTests. GitHub and the board's complete check now build the tests in release mode. | Verified by running (isolation check; Round 4, QA and CTO) |
| SS-100 | 9358ea8, 2800851, ccbb82a, 921b8c4 | One function in StudioKit names the folder: `Shadowstudio` for the exact shipped identifier, and `Shadowstudio Test` for every other copy. All rooms use it. A test copy also has its own downloads folder, ignores a library beside an older checkout, and does not install agent skills. Folders named by a variable still come first. An empty `VIDEOSHADOWS_HOME` now names no folder. That is the only change for the shipped app. | AppFolderTests, StudioCopyTests, DownloadFolderTests, SkillInstallerTests, KeychainNameTests. | Verified by running (Round 4, Principal Engineer, CISO and Product) |
| SS-101 | 19167f8 | A program without an identifier has its own Keychain name. The shipped app keeps its names. | testNoCopyUsesTheOlderAppsSavedKeys and testTheShippedAppKeepsItsThreeKeychainNames, in KeychainNameTests. | Verified by running (Round 4, CISO) |
| SS-102 | 9f183e8 | The README warns straight after the build steps. `scripts/build.sh` prints the same warning when the app has the shipped identifier. | test_a_copy_with_the_shipped_identity_comes_with_a_warning and test_the_readme_warns_before_it_explains_the_build, in `scripts/tests/test_build.py`. | Verified by running (isolation check; Round 4, CTO) |
| SS-103 | 0e6f5b3 | The check stops before it starts the app when the account already has settings for the shipped identifier, or when it cannot tell. It looks for the name of the file and never reads it. `--use-real-settings` goes on anyway. | `scripts/tests/test_smoke_preview.py`. | Verified by running (Round 4, CISO) |
| SS-104 | e18937d | The probe clears the test builds' settings when it starts. The code exists only in debug builds, after a check that admits only the test identifier. | test_the_probe_clears_only_the_test_builds_settings_and_does_it_first. | Verified by running (isolation check), and checked by reading (Round 4, Principal Engineer) |
| SS-105 | 2093fd4 | `scripts/leftovers.py` removes the two files of a run after the app has quit. It removes only those exact names, and keeps trying for 15 seconds, because macOS can bring a removed file back. | `scripts/tests/test_leftovers.py`. | Verified by running (isolation check), and checked by reading (Round 4, Reliability) |
| SS-106 | 11ed512, f8094ae, 0ac90d2 | Test rooms have their own captures and recordings folders. The scan of the test files covers Capture, Stream, shared settings and the Keychain. Capture's windows save no position in tests. Edit's job tests keep their export history in their own settings. | aTestRunSeesNoneOfThePersonsCaptures, testAWindowKeepsNoPositionDuringTests, theCheckFindsWhatUsedToBeLeftBehind. | Verified by running (Round 4, QA and CTO) |
| SS-107 | 6670db6 | Every browser in these tests finds the test's own server and nothing else, by name or by number. | test_pages_in_these_tests_reach_no_other_address. | Verified by running (isolation check; Round 4, QA) |
| SS-108 | c914345, e1e2e80 | The settings name follows the library that was found. | theOlderAppsNameFollowsItsLibrary and aNamedFolderBesideTheRealLibraryGetsItsRealName. | Verified by running (Round 4, Support) |
| SS-109 | e61c6ed | The test sets one value that only it uses, and asks macOS for that value. | testEphemeralUserDefaultsStoresTypedValuesWithoutTouchingPreferencesDirectory. | Verified by running (Round 4, QA) |
| SS-110 | 7fed94e | The engine changes or reads the launch jobs only when the app says that it is the shipped one. In a test copy the switch is off, and the text says why. | test_a_test_copy_never_manages_the_launch_jobs, test_the_shipped_app_can_turn_its_launch_jobs_off_from_any_folder and BackgroundQueueTests. | Verified by running (Round 4, CISO and Reliability) |
| SS-111 | 9358ea8 | A copy that is not the shipped app uses its own test folder, unless `VOICESHADOWS_ROOT` names one. | aTestCopyIgnoresTheLibrariesOfACheckout. | Verified by running (Round 4, Reliability and Product) |
| SS-112 | 1b9c3f6 | `scripts/build.sh` sets the rank of each document type to None in a test build. The bundle check refuses a test build without it. A release keeps its rank. | test_only_the_shipped_app_offers_to_open_projects and test_the_bundle_check_knows_both_kinds. | Verified by running (isolation check; Round 4, CTO) |

**What customers notice:** nothing. An isolation checker compared old and new rules for the shipped identifier in 9,625 combinations. The one difference was an empty `VIDEOSHADOWS_HOME`, which now means the normal library.

**Limits.** SS-102 is a warning and not a barrier. A test copy no longer finds an installed Voice engine, and must be told where it is. Libraries that test copies had already written to `Shadowstudio` are not moved. The scan of the test files matches text and can be avoided (O-52).

### 10.2 Corrections after Round 4

"Before" and "after" in this table come from the engineer or the coordinator. The reviewers' results are in the register.

| Defect | Commits | What changed | Before | After | Status |
|---|---|---|---|---|---|
| SS-114 | 55f9037, 5adfc8d, 2812744, c33d50c, 62ccb99, b4d6163, 27c3c80, bcfc1a0 | The page is drawn as Studio shows it, first at the smallest real size and then beside the room rail. GitHub visits every room in the packaged test app and says why a program crashed. The page tests now run only in the app's design, and the check fails if they are skipped there. | GitHub: the test program was stopped | GitHub, bcfc1a0: the rooms job passed | Verified for the app's present design, 15.0 (Round 4, QA and UX; final review, QA). Open for macOS 27's design |
| SS-115 | 55f9037 | The detail must read at least as well as macOS's own title. Rows that are not selected still need 4.5:1. | GitHub: failed for a list and a table | Passed on this Mac | Verified by running (Round 4, Accessibility; after Round 4, QA) |
| SS-116 | 9ab292f, 9bb0544, 204d25e | A failed part is passed over in one step. No length limit was added, and an old limit of 300 characters for a name and password is gone. A new title over 1,000 characters is cleaned and shortened. The second commit searches on from the end of each cleaned address. The third looks for the next space once. | 320 failures in the new tests; 3.2 s for 260,000 characters in the third part | 197 engine tests passed; 0.06 s | Verified by running (after Round 4, Performance, CISO and QA) |
| SS-117 | b89abb8 | The background watcher records that a pause was the reason, and the item goes back to waiting. | 2 failures | Passed | Verified by running (after Round 4, QA and Performance) |
| SS-118 | 2e0db42 | A new library problem is spoken once, also at the start. The action that finds it does not repeat it. | 4 tests failed | Passed | Verified by running (after Round 4, QA) |
| SS-119 | 7ba4603 | The title is the decoded name without its ending. The downloader makes it safe as a file name, as before. | 6 failures | Passed, with real downloads from a local server | Verified by running (after Round 4, QA and CISO) |
| SS-120 | 4d9edd4 | Chosen items start once each, also when they failed, were cancelled or are scheduled. Removed, completed and running items do not. | 3 failures | Passed | Verified by running (after Round 4, QA) |
| SS-121 | 0d91fb9 | Only the text changed. It says that Retry continues the download. | 1 test failed | Passed | Verified by running (after Round 4, QA) |
| SS-122 | 3885cc6 | The whole name must have the helper's form. | The test failed | Passed | Verified by running (after Round 4, QA) |
| SS-123 | 2812744, 2b0c00a | GitHub builds the engine with the release's self-contained Python. The version of uv is fixed, and no Git credentials are kept. The crash script waits for a finished report. | GitHub: the bundle check refused the package | GitHub: the rooms job packaged the test app | Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (after Round 4, QA) |
| SS-124 | 360cd2b, 5bb3111 | A chosen item starts outside the usual rules only if its state is what it was when it was chosen. An item that waits behind another chosen one also keeps a new time. | The tests failed | Passed | Verified by running (after Round 4, QA) |
| SS-125 | be9f63b | The widest size of the sidebar and the inspector now depends on the room that Import has. From 1312 points, they have all their range. | The page ended up to 192 points outside | Inside for the paths tested. One path is open | Partly verified by running (after Round 4, QA). Open for one path |
| SS-126 | 9c7859a | The keyboard test of Find in Timeline waits for the finished search, at most ten seconds, and checks the same results. GitHub now also builds and checks the bundle when a test has failed. | GitHub: 3 failures. Without the wait, the same 3 on this Mac | Passed three times on this Mac | Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (final review, QA and the Chief) |
| SS-127 | None. da980fc helps to find the cause | GitHub samples a test that is still running after 35 minutes. The job has 75 minutes, not 60. | GitHub: 28 minutes without output | No correction | Open, cause unknown |
| SS-128 | a46d52a | The result of the watcher's clean-up no longer counts. | The CISO and QA: the same lines failed | By the coordinator's record, they pass | Verified by running (final decision, the Chief) |
| O-76, O-77 (no SS number) | e08f952, e2528bf | The Guide lists the known issues. The Guide, the save panel, Import's settings and the release notes no longer promise more than the reports remove. | The texts said that details are left out | They say what Studio recognizes, and ask the person to read the report | Closed by reading (final review, Support) |

### 10.3 SS-114: explanations that were wrong

- **First explanation:** the test drew the page 700 points wide, which Studio never does. The page was then drawn at a real size. It still failed on macOS 27.0.1.
- **Second explanation:** the test gave the page a fixed width, and Studio gives a flexible one. The commit 62ccb99 says so. A flexible width failed as well. QA had confirmed the first half only.
- **What the runs show:** the page fails in a program with macOS 27's interface design, and settles in the app's design, version 15.0. The run of 27c3c80 shows both on the same Mac and commit.
- **What follows:** the shipped app is not affected. By the coordinator's record, raising its version stamp would bring the fault to the app. The page tests must pass in the new design first. A comment beside `STAMP` in `scripts/bundle.py` now says so. The Chief and QA asked for it.
- **What QA found in the final review:** the cause is shown well enough to act on, and the skip is honest. Two limits remain. The stamped runner is also signed again and reduced to one processor type, so the design version is not the only difference. Why macOS 27.0.1 never settles is not known.

### 10.4 Corrections that needed more than one try

- **SS-106:** the first scan of the test files had a gap. f8094ae closed it, and 0ac90d2 moved Edit's job tests.
- **SS-108:** a folder directly in Application Support still gave the wrong name. e1e2e80 corrects it.
- **SS-116:** the first correction could show a name and password in a report (PERF-S6). The second closed that. One slow shape was left (SEC5-S1), and the third closed that.
- **SS-120 and SS-124:** the correction of SS-120 ignored a time set afterwards. The first correction of SS-124 missed one case.
- **SS-126:** a first version of the wait, never committed, also failed on this Mac. The list already showed two results before the search. The committed test starts with three.
- **SS-125:** by the coordinator's record, two attempts to correct the open path failed and were reverted. No commit holds them.

### 10.5 Mistakes and side effects

- The review's own work caused SS-115, SS-116, SS-117, SS-122, SS-124 and SS-128, and a part of SS-118.
- The README and a script named a build command that could not work, because the tests need testing switched on. 0ac90d2 corrects both. The CTO verified it.
- testFreeSpaceIsReadFreshForTheSameFolderURL failed once in a merged run and then passed three times (O-74). A Stream bitrate test failed once in a full run and passed three times alone.
- In the smallest window, Import's sidebar now stops at 217 points (O-59).

### 10.6 Test runs the engineers report

| Commit | Reported result |
|---|---|
| 2093fd4 (build) | Swift: 481 XCTest and 662 Swift Testing tests, none failed. 182 engine tests and 72 script tests passed |
| f8094ae (shell) | Swift: 484 XCTest and 679 Swift Testing tests, none failed. 183 engine tests and 51 script tests passed. A release build with all tests completed |
| 3885cc6 (build) | 127 Swift tests of Import and StudioKit, none failed. 194 engine tests and 72 script tests passed |
| 204d25e (coordinator) | 197 engine tests passed |

The complete checks of the merged commits are in `16-REGRESSION-REPORT.md`, section 14.

### 10.7 Merges

4b8537a, 5fb5ffe and c03fed1 brought the isolation corrections. c9a702a, ac8b8dc, 26f06a4 and 8126071 brought the work on SS-114. b1d8c31, 76ccc60 and 1dfe6b3 brought the corrections of Round 4. cc615d0 brought SS-125. b4d6163, 27c3c80, bcfc1a0 and 9c7859a are direct commits after it. 0477682 and 6d8003b hold records, and 6d8003b adds the comment beside `STAMP`. e08f952, e2528bf, da980fc and a46d52a are direct commits after them. e08f952 and e2528bf change text only.

# Shadow Studio · Correction log

Baseline 7e8ded5. Corrected head 41acb81 on `review/board-1`. Compiled from the seven engineers' records and the git history. The records officer judged nothing new and ran nothing.

**Result:** 63 of 65 defects are corrected and await independent verification. For SS-025 this covers the notices only. SS-062 is partly done, by design. SS-041 is not done. Nothing here is a verified result.

**Distribution gate:** open. SS-025 needs a licence decision by a qualified person. The app must not be given to anyone else before that.

**How to read evidence.** *Executed*, *measured* and *traced* have the same meaning as in `13-DEFECT-REGISTER.md`. "Before" means the old code. All before and after results come from the engineer who made the correction. "None recorded" means the engineer's record names no risk or side effect. It does not mean there is none.

**Why it is the smallest complete fix.** The engineers' records give the cause and the change, but seldom argue size. These lines are the records officer's reading of those records.

## 1. Shared pieces

Commit 50efe4a added three parts to `Sources/StudioKit/`. Several corrections use them.

- `StudioInk`: shared text colours. Stream already used these values, and they did not change.
- `StudioAnnouncer`: speaks one result through VoiceOver.
- `IdleSleepAssertion`: keeps the Mac awake for one job and always releases it.

Tests: sharedInksReadOnEveryRoomBackground, announcerPostsEachResultOnceAndSkipsEmptyText and IdleSleepAssertionTests. Remaining risk: the colour test uses fixed background colours, not drawn pixels. Materials such as `.bar` are not covered.

## 2. Corrections

### SS-001 · P1 · Wire notifications can never be enabled or delivered

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Notices corrected, awaiting independent verification. Licence decision open; the distribution gate stays.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Not done. It needs an approved download.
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

- **Status:** Corrected, awaiting independent verification.
- **What changed:** The new `PRIVACY.md` links to the guides beside it in the app.
- **Why it is the smallest complete fix:** Sibling links replace links to a folder the app does not have. No file is copied twice.
- **Commits:** cf096fc
- **Files:** `Resources/PRIVACY.md`, `Resources/WirePrivacy.md`, `scripts/tests/test_documents.py`
- **Regression test:** test_repository_links_open.
- **Before:** Executed: see SS-022 for the shared failing run.
- **After:** Executed: the tests pass.
- **Remaining risk:** None recorded.
- **Side effects:** Fixed together with SS-022, as the register asked.

### SS-043 · P3 · Go to Timecode rejects a comma decimal

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Partly done, by design. The completed part awaits independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

- **Status:** Corrected, awaiting independent verification.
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

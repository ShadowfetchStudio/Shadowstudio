# Shadow Studio · 25 December 2026 · UX · Isabella Laurent

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

# 05 · Isabella Laurent · Shadow Studio UX/UI · Round 2

**90 → 94/100. VERIFICATION INCOMPLETE.** Same 20-point criteria. Hierarchy and typography 19 → 19, navigation 19 → 19, responsive layout 18 → 18 (Wire still has three parallel messages), onboarding and recovery 16 → 19 for actionable first-use guidance and manual tool setup, feedback 18 → 19 for the accurate tool pair and selection states. No timing or user retention inference.

**Independent evidence.** I compared scratch/crucible-r32/shadowstudio/probe/probe.8N5RIc with scratch/board25/ss/cs/probe.bbmTKu and inspected the changed sources in projects/shadowstudio-board25. I reviewed saved probe and test output without launching the app or rerunning tests.

- **SS25-08 / SS-UX-1 visually verified for the reported zero-result states.** Wire-light-compact and Wire now show descriptive Story Reader and Story Inspector panes with zero stories, preserving Refresh and Search Library. WireShadows/ContentView.swift:25–39 and StoryInspector.swift:120–132 retain selection prompts if stories exist. Import-dark-compact and Import-welcome now explain paste and Inspect with zero results. VideoShadowsUI/InspectorView.swift:11–40 checks filtered candidates and distinguishes checking, failure and filtering. The new inspector repeats the center instruction but no longer directs users to a nonexistent result. Error, filter and selection transitions are source-reviewed only in this pass.
- **Probe context.** scratch/board25/logs/ss-probe records all six shortcuts, inspector cycling, no unnamed or clipped audited compact controls, and a playhead advancing to 0.628 s. The compact and edit bitmaps still show a black preview with populated tracks. Playhead movement does not establish that video and captions were visible.

**Challenge to Product.** SS25-06 was correctly scoped to a misleading setup promise. A separate installer implementation does not substantiate the action behind this button. StreamShadows/UI/Components/InspectorSidebar.swift:684–703 and StreamViewModel.swift:1319–1329 now describe a browser handoff, Browse and recheck. Guide.md:9–12,186 and README.md:75 agree. scratch/board25/logs/ss-sre-ui-final:4–5 records the stubbed opener, failure and executable recheck test passing. The Import welcome render explicitly identifies both FFmpeg and ffprobe. Stream-light-compact shows Sources, not Output, and the captured Mac has both tools. These verify revised behavior and the installed case only. A clean Mac's missing-tool layout, partial install and actual browser-to-recording journey remain unobserved. No evidence supports requiring an automated downloader or quantifying lost customers.

**Release advice.** Hold for a composited playback and caption check, missing-tool rehearsal, keyboard and VoiceOver traversal, and live transitions. Retain the original package and full-suite gates independently of this visual judgment.

## Independent intake

# 05 · Isabella Laurent · Shadow Studio · Initial UX/UI review

1. **Executive summary.** A consistent labeled rail connects six visually distinct tools. Voice keeps its script and recorder prominent. Wire and Import ask users to make selections before any results exist.
2. **Initial score.** 90/100. Hierarchy and typography 19/20 (clear reading area and distinct timeline tracks), navigation 19/20 (room selection survives visual changes), responsive layout 18/20 (compact Stream retains both controls and preview, Wire crowds three messages together), onboarding and recovery 16/20 (actionable Capture guidance competes with conflicting empty-state patterns elsewhere), feedback 18/20 (visible preflight, audio status and recovery, redundant prompts). Domain judgment. Coverage follows separately.
3. **Areas inspected.** Mac main 6d3c8c9, six rooms, navigation rail, inspector, permissions, preflight and first use. Paths below start at Sources.
4. **Evidence.** Visually inspected existing synthetic renders in scratch/crucible-r32/shadowstudio/probe/probe.8N5RIc. Wire.png and Wire-light-compact.png show the same three competing messages. Import-welcome.png and Import-dark-compact.png show the empty inspector alongside link entry. Voice-light-compact, Capture-light-compact, Stream-light-compact, empty, edit and compact PNGs show recording, recovery, mixer, sample entry and timeline placement. These are prior probe outputs. No claim of fresh build equivalence.
5. **Confirmed deficiencies.** SS-UX-1 · P3 · Premature selection prompts. Open Wire Today offline with zero stories and show the inspector. The list correctly offers Refresh and Search Library, yet the reader says “Select a story” and the inspector independently asks for one. WireShadows/ReaderListView.swift:328–337, ContentView.swift:25–47 and StoryInspector.swift:120–130. In Import Discover with no links inspected the inspector says “Select a result” alongside the paste action. VideoShadowsUI/InspectorView.swift:11–16. Both use absence of selection without checking available results. A beginner sees an impossible instruction alongside the valid first step. The valid controls remain available.
6. **Potential concerns.** The Edit preview is black in two timeline captures. Shadowstudio/StudioProbe.swift:358–371 uses cached display drawing, so live frame output needs a separate check. Capture's “Zero KB” comes from a debug fixture in SnapShadows/Core/Capture/CaptureCoordinator.swift:39–43. Neither is established as a production defect.
7. **Recommended corrections.** Keep empty inspector messages descriptive until results exist, preserve explicit inspector visibility, and point to selection only once a selectable item exists. Leave list recovery and onboarding actions in place.
8. **Required tests.** With synthetic offline data, render zero results, loading, source failure, filtered empty, one unselected result and selected result. Check text and inspector persistence across room switches at both sizes and appearances. Confirm live video and caption rendering independently of bitmap snapshots.
9. **Unverified areas.** Active focus, live media, animation timing, accessibility traversal, error transitions, permission dialogs and user completion times. No broadcast, external import or real recording attempted.
10. **Initial release recommendation.** VERIFICATION INCOMPLETE. Hold pending active-window review and workflow checks. The copy issue alone is minor. Independent retest remains open.

---

## Earlier board record

# UX and UI review: Shadow Studio

Reviewer 05, Isabella Laurent, Senior UX/UI Design Director. Round 1.

## 1. Executive summary

Six former apps now share one window, and individually the rooms are well composed. Edit has the density and order of a professional editor. Stream puts status, picture, scenes and sound in the right order. Voice is the most elegant screen in either product.

The joins still show. Light and dark handling between rooms is broken in two confirmed ways: on a light Mac, Wire can stay dark with an unreadable inspector, and Wire and Voice overwrite each other's appearance choice. Settings, shortcuts and names also change from room to room.

**Initial score: 76/100. Recommendation: reject for release until UX-S1 and UX-S2 are corrected and verified.**

Would a customer immediately recognise a thoughtfully designed premium application? In dark mode, room by room, yes. On a light Mac moving between rooms, no.

## 2. Scoring criteria and initial score

These criteria are locked for later rounds. Work removed by the owner's scope change carries no weight here, so no redistribution was needed.

| Criterion | Weight | Score | Reason |
| --- | ---: | ---: | --- |
| First impression and brand | 15 | 13 | Confident rail, clear identity, useful first screen. Old product names dilute it (UX-S7). |
| Hierarchy, composition and spacing | 20 | 18 | Strong in Edit, Stream and Voice. Capture is sparse at full width. |
| Typography, colour and contrast | 15 | 11 | Mostly good in both modes. Unreadable inspector in UX-S1; faint small text in Capture (UX-S3). |
| Consistency and platform conventions | 15 | 8 | Shared appearance key, scattered settings, differing shortcuts and labels. |
| Feedback and states | 15 | 13 | Every room has a helpful empty state, and recovery is visible in Capture. |
| Navigation and safe interaction | 15 | 12 | The rail is excellent. "Go Live" means two things; Settings has a dead-end window. |
| Responsive layout, light and dark | 5 | 1 | Compact layouts hold with nothing clipped. Room switching breaks light mode. |
| **Total** | **100** | **76** | |

## 3. Areas inspected

All six rooms, the rail, toolbars, Settings, inspectors, empty and populated Edit states, at 1410 by 820 and 1120 by 702. I also read the appearance, shortcut and wording code across the room modules, the README and the guide.

## 4. Evidence collected

- Viewed all 17 baseline images: `empty`, `edit`, `compact`, `Capture`, `Capture-light-compact`, `Import-welcome`, `Import`, `Import-dark-compact`, `Stream`, `Stream-light-compact`, `Voice`, `Voice-light-compact`, `Wire`, `Wire-light-compact`, and three fixture copies of the Edit window.
- Ran the packaged room probe twice more in isolated folders. Both passed and both reproduced UX-S1.
- Ran the isolated test build with a small observer that switched rooms through the Workspace menu shortcuts and photographed the window at 0.5, 2 and 8 seconds.
- Ran a small standalone program that reproduces the settings storage pattern for UX-S2.
- Measured contrast from image pixels.
- Not counted as defects: the black video preview, empty toolbar strip and grey prominent buttons (offscreen rendering), and "Zero KB" in Capture (the test fixture supplies zero).
- Baseline: the room probe passed with no unnamed, missing or clipped controls.

## 5. Confirmed deficiencies

| ID | Severity | Category | Location | Defect |
| --- | --- | --- | --- | --- |
| UX-S1 | P2 | Light and dark | WireShadows/ContentView.swift:78; ClipShadowsApp.swift:173 | On a light Mac, Wire stays dark after a dark room and its inspector is unreadable |
| UX-S2 | P2 | Settings | WireShadows/SettingsStore.swift:162, 198; VoiceShadowsApp.swift:72 | Wire and Voice share one stored key in different formats and reset each other's appearance |
| UX-S3 | P3 | Contrast | CapturePopover.swift:181, 394 | Small light-mode text in Capture measures 3.8:1 |
| UX-S4 | P3 | Settings | Shadowstudio/Workspace.swift:356 | Settings in Capture opens a window holding one button that opens another window |
| UX-S5 | P3 | Wording | Shadowstudio/StudioSurface.swift:100-102 | "Go Live" in Edit only changes room; in Stream the same words start a broadcast |
| UX-S6 | P3 | Shortcuts | ClipShadows/EditorCommands.swift:60; WireShadows/ContentView.swift:228 | The inspector has three different shortcuts |
| UX-S7 | P3 | Brand | VideoShadowsCore/EngineClient.swift:15 and others | Customers see the old product names |

### UX-S1: Wire stays dark on a light Mac
- **Evidence:** `Wire-light-compact`. The rail, sidebar, list and reader are dark while the inspector is light grey with near-white text, measured at 1.11:1. Three of three probe runs gave the same picture. In the timed run, switching from Edit with default settings, the window reported the light appearance yet Wire was still drawn dark after 8 seconds.
- **Repro:** use a light Mac and default settings (Edit is dark, Wire follows the system). Open Edit, choose Wire, show the inspector.
- **Expected:** Wire is fully light, as the guide says a System room should be.
- **Actual:** the content keeps the dark scheme while the window turns light.
- **Impact:** "No Story Selected" and its explanation vanish, and the window looks broken on the default path. Import showed a similar mix for a moment and then corrected itself.
- **Root cause:** each room sets a window-wide colour preference, and "System" is expressed as no preference. Going from dark to no preference updates the window but not reliably the content.
- **Correction:** hold one resolved appearance in the shell and always pass an explicit light or dark value, taken from the Mac when the choice is System.
- **Regression test:** the probe only compares the window's appearance name, so it passes today. Have it also compare the content's colour scheme, and sample pixels in the rail and inspector.
- **Limit of evidence:** these are offscreen renders. The dark rail background is chosen from the content's own colour scheme, so the mismatch is state, not a drawing artifact.

### UX-S2: Wire and Voice overwrite each other's appearance
- **Evidence:** in the released configuration Wire asks for a settings store named after the app itself (Paths.swift:11, the same identifier as Info.plist). macOS refuses that and Wire falls back to the standard store (SettingsStore.swift:13), which is where Voice keeps the same key, `appearance`. Wire writes "dark"; Voice writes "Dark". Neither reads the other's form. A program using the same calls printed: Voice chooses Dark, Wire reads System; Wire saves, Voice reads System.
- **Repro:** set Voice to Dark, then open Wire. Wire saves its settings when it starts (Engine.swift:171). Return to Voice.
- **Expected:** each room keeps its own preference, as the README states.
- **Actual:** Voice returns to System. In reverse, choosing in Voice makes Wire read System at its next launch.
- **Impact:** a setting that silently does not stick.
- **Root cause:** one key name in one store. A comment in RoomAppearance.swift claims the two forms prevent this; they cause it. Tests give Wire a separate store, which hides the fault.
- **Correction:** give Wire its own key, such as `wireAppearance`, and migrate the lowercase value. A single app-wide setting would also resolve it.
- **Regression test:** run both rooms against one shared store and assert that saving either leaves the other unchanged.

### UX-S3: faint small text in Capture
- **Evidence:** `Capture-light-compact`: the permission explanation at 3.77:1; "Check the files before using them", the capture details and the shortcuts at 3.80:1. Equivalent text measures 7.19 in Edit, 7.81 in Voice and 8.55 in Stream.
- **Repro:** open Capture on a light Mac. **Expected:** 4.5:1. **Actual:** below it.
- **Impact:** instructions about permission and recovery are the faintest words on the page.
- **Root cause:** the system secondary style on a grey window. Edit already has a darker readout colour because, in its own comment, small text needs more contrast.
- **Correction:** move that colour to the shared kit and use it here.
- **Regression test:** extend the existing readout contrast test to Capture.

### UX-S4: a Settings window with one button
- **Evidence:** Workspace.swift:346-359 and the rail gear at StudioSurface.swift:37. Traced in code; I did not photograph this window.
- **Repro:** in Capture, click the rail gear. **Expected:** Capture settings. **Actual:** a small window with "Capture Settings…", which opens a second window.
- **Impact:** an extra step and a window that looks unfinished. Settings for other rooms cannot be reached without leaving; the README documents that Settings follow the room.
- **Root cause:** Capture kept its own settings window.
- **Correction:** open Capture settings directly from the gear and Command-comma. Better: one Settings window with a section per room.
- **Regression test:** assert the settings command in Capture shows the real panel first.

### UX-S5: "Go Live" does not go live
- **Evidence:** StudioSurface.swift:100-102 only selects the Stream room. In Stream, the button with the same words starts broadcasting immediately when setup is complete and review is off (SessionSafety.swift:31, SettingsView.swift:120).
- **Repro:** compare the two buttons. **Expected:** one label, one consequence. **Actual:** the first press is harmless and the second is public.
- **Impact:** it teaches users that a red "Go Live" is safe. It also competes with Export, a second prominent button. The README documents that a separate action starts the stream.
- **Root cause:** a navigation control styled as a command.
- **Correction:** label it "Stream Setup" with a standard button style.
- **Regression test:** assert no control outside Stream is titled "Go Live".

### UX-S6: the inspector shortcut depends on the room
- **Evidence:** Option-Command-I in Import, Stream and Voice (Commands.swift:74, StreamShadowsApp.swift:81, VoiceShadowsApp.swift:159); Option-Command-2 in Edit; Control-Command-I in Wire.
- **Repro:** press Option-Command-I in each room. **Expected:** the inspector toggles. **Actual:** it does so in three of five rooms.
- **Impact:** muscle memory fails. Command-K also varies: Quick Actions in Stream, Mark All as Read in Wire and Crop in a capture preview.
- **Root cause:** inherited shortcuts. **Correction:** use Option-Command-I everywhere, and move Mark All as Read off Command-K.
- **Regression test:** assert each room's inspector command has the same key.

### UX-S7: old product names in customer text
- **Evidence:** "The VideoShadows engine stopped unexpectedly" (EngineClient.swift:15, 16, 280, 533); "Open the WireShadows guide" (WireShadows/ContentView.swift:174); GuideView.swift:35, 75, 138; WireShadows/SettingsView.swift:174, 321; VoiceShadows/SpeechView.swift:472; backup names in VideoShadowsUI/SettingsView.swift:338-368; the default Downloads folder "VideoShadows", visible in `Import`.
- **Expected:** Shadow Studio and room names. **Actual:** names of apps the customer may never have owned.
- **Impact:** an error naming an unknown product is confusing when the user is already in trouble.
- **Root cause:** text carried over in the merge. **Correction:** replace display text only; keep identifiers, and keep the existing folder for current users.
- **Regression test:** scan displayed text for the old names, allowing import and migration wording.

## 6. Concerns needing verification

- Confirm UX-S1 in a visible window on a light Mac, with every pair of a dark room followed by a System room.

## 7. Preferences and P4 enhancements

- Five separate appearance settings are documented, but one app-wide setting with an optional dark Edit would suit one app better. By default a light Mac changes from dark to light as you move between rooms.
- Wire calls the setting "Theme"; the other rooms say "Appearance".
- Purple marks the rail and links while selections in Edit and Stream use the Mac's accent, blue in `edit` and `Stream`. Following the Mac is defensible; two accents in one view is less refined.
- `Wire` shows three empty panels side by side. One message would be calmer.
- Capture leaves most of a wide window blank with one item. A grid would use it better.

## 8. Required tests

1. The tests for UX-S1 and UX-S2, using the released storage configuration.
2. Probe pictures of every room in light and dark, checked for mixed appearance.
3. Pictures of each room's Settings and of populated Wire, Import and Voice libraries. Today only Edit is shown with content.

## 9. Unverified areas

Motion, hover, real toolbars, Settings windows as drawn, and populated Wire, Import and Voice views.

Out of scope: the owner's excluded list, including real microphones and cameras, live broadcasts, spoken VoiceOver review and first-time human users.

## 10. Initial release recommendation

**Reject for this round.** The score is 76 against a minimum of 95. The rooms are good. Fixing appearance once, in the shell, removes the two most serious faults; the rest is unifying work.

## Round 2

**Score: 94/100, one point below the minimum. Recommendation: conditional. Correct UX-S8 and it passes in my area.**

Checked at 41acb81, using the pictures and full results from 63aaf93. The later commit changes guides only. I viewed all the new room, dialog and Stream reference pictures. I also ran 39 selected tests and repeated my Round 1 room-switching check in the newly packaged app.

### Score

| Criterion | Weight | Round 1 | Round 2 | Reason for the change |
| --- | ---: | ---: | ---: | --- |
| First impression and brand | 15 | 13 | 14 | Old names are gone from messages and folders. New recordings still use one (UX-S11). |
| Hierarchy, composition and spacing | 20 | 18 | 20 | See the note below. The new dialogs and the damaged-library banner are well ordered. |
| Typography, colour and contrast | 15 | 11 | 12 | UX-S1 and UX-S3 are fixed. Two contrast faults remain (UX-S8, UX-S10). |
| Consistency and platform conventions | 15 | 8 | 14 | Appearance settings no longer collide, and the inspector shortcut is shared. |
| Feedback and states | 15 | 13 | 14 | Results are announced, and recovery screens are honest. One status contradicts itself (UX-S9). |
| Navigation and safe interaction | 15 | 12 | 15 | "Open Stream" is clear, Capture settings open directly, and destructive steps explain themselves. |
| Responsive layout, light and dark | 5 | 1 | 5 | Wire is fully light after Edit in `Wire-light-compact` and in my own run. |
| **Total** | **100** | **76** | **94** | |

**Note on hierarchy.** The two points I withheld in Round 1 were for Capture looking sparse at full width. I had listed that as an enhancement, and Round 2 does not allow deductions for those. This rise is a scoring correction, not a product improvement.

### Remaining deductions

| ID | Severity | Points | Deficiency |
| --- | --- | ---: | --- |
| UX-S8 | P3 | 2 | Faint instructions on empty pages in Import and Wire |
| UX-S9 | P3 | 1 | Green "running" dot beside "Library unavailable" |
| UX-S10 | P3 | 1 | Voice's "Clipped" warning is too faint in light mode |
| UX-S11 | P3 | 1 | New Stream recordings carry the old product name |
| UX-S6 | P3 | 1 | Command-K means Quick Actions, Mark All as Read or Crop, depending on where you are |

### New defects

**UX-S8: faint instructions on empty pages.**
- **Evidence:** on a light Mac, "Choose a headline to read its excerpt…" and "No recent stories" in Wire measure 3.94 and 3.95:1. "Find Something to Download", its explanation, the address hint and "Saving to…" in Import measure about the same (`import-damaged-light` and my packaged-app run).
- **Expected:** 4.5:1. **Actual:** below it. The fault was present in Round 1, and I missed it.
- **Impact:** the words telling a new customer what to do first are among the faintest on the page. It costs two points because it covers the first screen of two rooms.
- **Cause:** the Mac's standard secondary grey, used by its empty-page view and in Import's own text (`VideoShadowsUI/DiscoverView.swift:34, 116`; `WireShadows/ContentView.swift:34`; `WireShadows/ReaderListView.swift:306-346`).
- **Correction:** use `StudioInk.secondary` for these words, as Wire's inspector now does.
- **Regression test:** extend Wire's placeholder contrast test to these pages.

**UX-S9: the status contradicts itself.**
- **Evidence:** `import-damaged-light` and `import-damaged-dark` show a green dot beside "Library unavailable". Its spoken label is "Engine running" (`VideoShadowsUI/Components.swift:205-216`, `AppModel.swift:1035-1046`).
- **Repro:** open Import with a damaged library. **Expected:** a warning symbol. **Actual:** green.
- **Impact:** a quick glance says all is well when the library cannot be used.
- **Correction:** show the warning symbol whenever there is a library problem.
- **Regression test:** assert that the indicator and its label follow the library problem.

**UX-S10: "Clipped" is too faint.**
- **Evidence:** `VoiceShadows/RecordingView.swift:265` draws this small warning in the Mac's red. That red measures 3.57:1 on white. I calculated this and did not photograph the state.
- **Expected:** 4.5:1. **Impact:** the message that a take is spoiled is hard to read in light mode.
- **Correction:** use `StudioInk.danger`. **Regression test:** extend the coloured-word scan to Voice.

**UX-S11: recordings carry an old product name.**
- **Evidence:** `StreamShadows/Services/LocalRecorder.swift:205` names every new recording "StreamShadows_" plus the date. The Library help and rename text also quote "Replay_StreamShadows_" (`LibraryView.swift:65, 203`). The name scan does not flag the first and deliberately allows the second.
- **Impact:** customers see and share files named after an app they may never have owned.
- **Correction:** give new files a Shadow Studio name and keep recognising the old replay prefix.
- **Regression test:** assert the new name, and that old replays still appear under Replays.

### Enhancements, no points

- Wire still says "Theme" where other rooms say "Appearance".
- Import still invites a download while its library is unavailable.
- Preview the app-wide support report before saving, as Import does.

### Limits

- Pictures are drawn offscreen. Hover, motion and real toolbars were not seen.
- Settings windows were seen only in part. I have no picture of the capture Trash question.
- Populated Wire and Voice libraries were not pictured.

Out of scope: the owner's excluded list.

### Recommendation

**Conditional.** Nothing here is a P1 or P2, and none of my five assigned defects is reopened. Correcting UX-S8 alone brings this area to 96. All five remaining items are small text, colour or shortcut changes.

## Round 3

Checked at e4dfff0. Same criteria and weights. **Score: 97 of 100** (Round 1: 76, Round 2: 94).

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Reason |
| --- | ---: | ---: | ---: | ---: | --- |
| First impression and brand | 15 | 13 | 14 | 14 | Recordings carry the right name. Voice's sample script does not (UX-S12). |
| Hierarchy, composition and spacing | 20 | 18 | 20 | 20 | Edit and Import in light mode, with real content, are clear and nothing is cut off. |
| Typography, colour and contrast | 15 | 11 | 12 | 14 | Empty pages and "Clipped" are readable. Quick Preview's detail line is not (SS-076). |
| Consistency and platform conventions | 15 | 8 | 14 | 15 | Command-K is now recorded at P4, so it costs nothing. |
| Feedback and states | 15 | 13 | 14 | 14 | Import's status symbol is right, and Voice's conflict banner is clear. One Wire setting describes itself wrongly (UX-S13). |
| Navigation and safe interaction | 15 | 12 | 15 | 15 | No new fault found. |
| Responsive layout, light and dark | 5 | 1 | 5 | 5 | The banner holds at 820 points. All six rooms are correct in light mode. |
| **Total** | **100** | **76** | **94** | **97** | |

The Command-K point is a change of rating, not a product change. Without it the score would be 96.

### Round 2 defects

UX-S8, UX-S9, UX-S10 and UX-S11 are corrected and verified. SS-076 is corrected in every room I looked at, but reopened for Quick Preview.

### Remaining deductions

| ID | Severity | Points | Deficiency |
| --- | --- | ---: | --- |
| SS-076 | P3 | 1 | Quick Preview's detail line can almost disappear |
| UX-S12 | P3 | 1 | Voice's sample script uses an old product name |
| UX-S13 | P3 | 1 | Wire's Reading settings state the wrong default |

**SS-076, reopened: Quick Preview.**
- **Evidence:** the preview card is see-through, so its colour follows the window behind it. Its small detail line now uses one fixed grey. Over a white window on a dark Mac it measures 1.41:1. It was 2.29 before the change. Over a black window on a light Mac it measures 1.75:1, from 4.03.
- **Repro:** use a dark Mac with a white web page open, then take a capture. **Expected:** 4.5:1. **Actual:** the size, "Copied" and "Temporary file" are very hard to read.
- **Impact:** this line tells customers whether the capture was copied or is only temporary.
- **Cause:** `SnapShadows/Features/Preview/QuickPreview.swift:215`, on the background at line 325.
- **Correction:** put the text on a solid strip, or make the card solid.
- **Regression test:** draw the card over white and black, in light and dark, and measure it.

### New defects

**UX-S12: the sample script names an old app.**
- **Evidence:** in Voice, Create Speech, "Use Sample" inserts "Testing VoiceShadows enunciation across crisp consonants…". I pressed the button in a test window and photographed the result.
- **Expected:** Shadow Studio, or no product name. **Actual:** the old name is shown, and would be spoken in the clip.
- **Impact:** for a new customer this may be the first sentence the product speaks. The text was there in Round 1, and I missed it.
- **Cause:** `VoiceShadows/Models.swift:66`. The name scan reads quoted text on one line, so it skips text blocks that run over several lines.
- **Correction:** reword the sentence. It belongs with SS-048.
- **Regression test:** make the scan read multi-line text blocks.

**UX-S13: Wire describes its own default wrongly.**
- **Evidence:** with a new library, Wire's Reading settings show "Mark stories read when selected" switched on. The sentence below says "Marking is manual by default."
- **Repro:** start Wire with a new library and open Settings, Reading. **Expected:** the sentence matches the switch. **Actual:** it says the opposite.
- **Impact:** stories lose their unread mark after a short selection, while the app says that does not happen by default.
- **Cause:** `WireShadows/SettingsStore.swift:245` turns it on for new libraries. `WireShadows/SettingsView.swift:141` was not updated. It is older than this review.
- **Correction:** remove the first sentence and say what the switch does.
- **Regression test:** check the wording against the default for a new library.

### Preferences and P4, no points

- **Command-K:** I still see three meanings for one shortcut as P3. The board majority rates it P4, and I have scored it that way.
- Counts in the Wire and Voice sidebars are faint, at 2.2 to 2.4:1 in an inactive window. The Mac draws them.
- On Wire's "Update Shadow Studio" page, the explanation would be better above the Quit button.
- After the explanation in Voice's conflict banner is closed, the two choices remain without a visible reason.
- Wire still says "Theme" where other rooms say "Appearance".
- Import still invites a download while its library is unavailable.

### Limits

- My windows were real but inactive, so I did not take over the screen. Hover and motion were not seen.
- I used plain windows behind Quick Preview, not real apps.
- I have no picture of the capture Trash question.

Out of scope: the owner's excluded list.

### Recommendation

**Approve for this area.** The score is above the 95 minimum, and nothing here is P1 or P2. I recommend correcting the three P3 items before release, because each is a small change.

## Round 4

Checked at 0ac90d2. Same criteria and weights. **Score: 99 of 100** (Round 1: 76, Round 2: 94, Round 3: 97). It becomes 100 if GitHub's macOS 27.0.1 run of this version passes.

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Reason |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| First impression and brand | 15 | 13 | 14 | 14 | 15 | Voice's sample script uses the right name (SS-091). |
| Hierarchy, composition and spacing | 20 | 18 | 20 | 20 | 20 | The new pages and messages are clear, and nothing is cut off. |
| Typography, colour and contrast | 15 | 11 | 12 | 14 | 15 | Quick Preview is readable over any window (SS-076). |
| Consistency and platform conventions | 15 | 8 | 14 | 15 | 15 | All popovers share one background. |
| Feedback and states | 15 | 13 | 14 | 14 | 15 | Wire describes its default correctly (SS-092). A paused queue says so. |
| Navigation and safe interaction | 15 | 12 | 15 | 15 | 15 | Both recovery messages now lead to a working next step (SS-086, SS-087). |
| Responsive layout, light and dark | 5 | 1 | 5 | 5 | 4 | Import's layout failure on macOS 27.0.1 is not explained (SS-114). |
| **Total** | **100** | **76** | **94** | **97** | **99** | |

### Remaining deductions

| ID | Points | Reason | What would restore it |
| --- | ---: | --- | --- |
| SS-114 | 1 | macOS 27.0.1 stopped the test program while it drew Import's whole page. It happened at a width customers cannot reach, and it does not happen on 27.3. The cause is unknown, so I cannot rule it out for customers on 27.0.1. | A passing GitHub run of this version on macOS 27.0.1. |

### Results

| ID | Result | Evidence |
| --- | --- | --- |
| SS-076 | **VERIFIED** | I photographed the real Quick Preview card at the shipped design version (15.0), over white and over black, on a light and a dark Mac. It is now solid and looks the same over both. The detail line measures 7.05:1 in light and 6.85:1 in dark; it was 1.41:1 at worst. The file name measures 10.48:1 or better. All eight popovers use one shared solid background. I photographed that background with sample words: 5.48:1 or better. Import's messages are readable. `testFloatingPanelsReadOverAnyWindow` and `wordsSitOnSolidSurfaces` pass. |
| SS-086 | **VERIFIED** | After a simulated full disk, the message says the items were deleted, that traces may remain, why, and to choose Erase Removed Items again. That command now stays available, also after a relaunch, and its question becomes "Finish erasing removed items?". `anUnfinishedEraseCanBeFinishedLater` passes against the real engine. I photographed the error and success messages. |
| SS-087 | **VERIFIED** | "Library unavailable" now has a Backup Instructions button beside Quit, and Return opens it. The page for a newer library offers only Quit, which is right. I photographed both, light and dark. `theUnavailableLibraryPageOpensTheInstructions` passes. |
| SS-091 | **VERIFIED** | "Use Sample" now begins "Testing Shadow Studio enunciation". The name scan reads text that runs over several lines, and passes. My own search found no other old name used as the product's name. |
| SS-092 | **VERIFIED** | The sentence now says "On for new libraries". Its promise about the Unread filter matches the code. `theMarkingNoteMatchesTheDefault` and the Unread check pass. I read the new sentence but did not photograph it. |
| SS-114 | **VERIFIED, cause still unproven** | Studio's smallest window is 1120 points wide and leaves Import 1048. The failed test drew it at 700, which customers cannot reach. At 1048 the whole page settled in 16 passes; the page has 332 views. That held with the side column opening and closing. This Mac runs macOS 27.3. The failure happened on 27.0.1, and I have no result from there for this version. |

My test run passed: 15 XCTest tests, one of them skipped, and 49 Swift Testing tests. It left the owner's settings and folders unchanged. The skipped test needs an accessibility tree that this kind of test program does not provide.

### New defects

None.

### Preferences and P4, no points

- While the queue is paused, "Start due items automatically" stays ticked and nothing beside it mentions the pause. The status bar does say "Queue paused, 2 waiting".
- Stop also pauses the queue when only one Quick Download is running. The button's help and the status bar say so.
- The Round 3 list still stands, except that the explanation on Wire's update page now sits above the Quit button, as suggested.

### What I did not check

- Edit's problem banner, Capture's countdown and Stream's "Preview Paused" label were not photographed. The countdown is measured by a passing test.
- The popovers were photographed with sample words, not each room's own content.
- The question "Finish erasing removed items?" was checked by test, not seen.
- Hover, motion and active windows were not seen. macOS 15 and 27.0.1 were not run.
- The capture Trash question was not seen.

Out of scope: the owner's excluded list.

### Recommendation

**Approve for this area.** Every correction assigned to me holds, and I found no regression. Read GitHub's result for this version before release, because of SS-114.

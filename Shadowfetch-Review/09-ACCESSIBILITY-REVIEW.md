# Shadow Studio · 25 December 2026 · Accessibility · Amelia Foster

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

## Round 2 · Amelia Foster · Independent accessibility check

**91/100, up from 82.** On the original rubric, names and semantics 23/25 (+4 for contextual actions), keyboard and focus 18/20 (+2 for room shortcuts and timeline activation), legibility and scaling 17/20 (+1 for current compact renders), motion and non-color cues 14/15 (unchanged), feedback and recovery 19/20 (+2 for accurate media and empty-state guidance).

**Original Wire P2 and Edit P3 verified at code and behavior-helper level.** I ran the unmodified AlertSubscription, AlertMatch and activationHelp definitions in isolation with Swift. Three saved searches × three sequence numbers × two actions for one repeated headline produced 18 distinct names. All six enabled or paused cases included the search name and correct verb. Missing media help said relink without promising append. Online help said append. Separate source assertions checked all four label-to-action bindings and exactly one media tip using the same offline state as double-click. See Sources/WireShadows/AlertsView.swift:4–18,65–71,89–93 and Sources/ClipShadows/LibraryPane.swift:260–269,292–300. No app was launched for these checks.

**Runtime evidence reviewed.** scratch/board25/logs/ss-probe:8–22,37–70,94–108 shows timecode error guidance, caption, video and voice activation, six room shortcuts and six room audits with no missing names reported. Sources/Shadowstudio/StudioProbe.swift:51–87 accepts placeholders and checks clipping selectively. The probe does not establish unique rotor names throughout. Both ss-suite1:69–80 and ss-interface:246 record the Stream accessibility suite passing. No overall suite verdict inferred.

**Challenge to UX.** The current ss/cs/probe.bbmTKu/Wire-light-compact.png and Import-dark-compact.png resolve the impossible selection requests in the empty state. The descriptive panes remain visible. This does not verify navigation order or recovery after filtering. Voice-light-compact.png and Stream-light-compact.png show a readable script and spelled-out states. The black preview in edit.png still cannot prove a playback defect. Selecting an accessible caption proves neither timed rendering nor transcription accuracy.

**VERIFICATION INCOMPLETE.** Verify actual VoiceOver names, actions and focus through the five-second alert refresh, repeated titles, offline tooltip and relink, enlarged text, high contrast, reduced motion and keyboard-only completion in a live session.

## Independent intake

# 08 · Amelia Foster · Accessibility · Shadow Studio 6d3c8c9

1. **Summary.** Stream conveys state in words and Edit exposes caption controls. Wire repeats context-free actions and Edit gives misleading guidance for missing media.
2. **Initial judgment 82/100, weight 5%.** Fixed criteria for this and subsequent rounds are unambiguous control names and semantics 19/25, keyboard and focus continuity 16/20, legibility and scalable layout 16/20, motion and non-color cues 14/15, accessible task feedback and recovery 17/20. Repeated action names and incorrect help reduce confidence. Keyboard workflows and scaling lack end-to-end proof. Coverage is a separate gate.
3. **Inspected.** Mac Stream permission names, transport, meter and motion, Voice reading size, Edit media recovery, timeline, captions, slider semantics and Wire saved-search alerts.
4. **Evidence.** Viewed historical synthetic scratch/crucible-r32/shadowstudio/probe/probe.8N5RIc/{Stream-light-compact,Voice-light-compact,edit}.png. These show Offline and permission descriptions, a 26 pt script and labeled caption track. Current-build parity pending. scratch/board25/logs/ss-baseline:272–283 records five Stream tests passing. Tests/StreamShadowsTests/AccessibilityAndSettingsTests.swift:69–80,106–110 checks five AppKit names and formatted dB strings. It cannot verify spoken output. Under Sources/, StreamShadows/UI/Components/InspectorSidebar.swift:458–483 disambiguates permission actions. StreamShadows/UI/ContentView.swift:421 guards motion. ClipShadows/InspectorPane.swift:251–259,415–423 and TimelineView.swift:852–859 expose timed text fields, adjustable values and cue activation.
5. **Confirmed.** P2 · WireShadows/AlertsView.swift:52–64,73–86. With two enabled searches and two unread results, each row contributes the same Pause, Remove, Open current story and Mark seen names. Context exists only as separate sibling text. Users navigating directly among buttons cannot tell the target from the name alone. The removal confirmation names its target at 104–105. P3 · ClipShadows/LibraryPane.swift:259–270,293–297. Reopen media whose source is unavailable. Two help modifiers include an unconditional double-click to append instruction, but offline activation opens Relink. Confirmed code mismatch, displayed help precedence pending.
6. **Check further.** Assess rotor presentation within contained groups and focus after the five-second alert refresh. Check dense timeline navigation and compact enlarged-text labels.
7. **Correct.** Include saved search or story and search in each action’s accessible name, retaining its visible verb. Give media one state-aware tip matching Relink or Append.
8. **Tests required.** Compare action names and target mutations across two subscriptions and same-title matches. Exercise both media states and a successful relink. Verify VoiceOver, keyboard, focus restoration, caption edit/export and reading order. Repeat compact light/dark, increased contrast, enlarged text and Reduce Motion checks.
9. **Unverified.** Live speech, rotor and motor access, all-module keyboard completion, timed transcript accuracy, current-build visuals, quantitative contrast and capture/recording error announcements.
10. **VERIFICATION INCOMPLETE.** Hold release pending correction, independent retest and manual checks.

---

## Earlier board record

# 09 · Accessibility review · Shadow Studio

Reviewer 08, Amelia Foster, Accessibility Engineering Director. Round 1, review baseline. Paths are under `Sources/`.

## 1. Executive summary

This is above-average work for a media app. The packaged check found no unnamed controls in any of the six rooms. The mixer uses real sliders with spoken values. Clips, captions, the camera overlay and the trim range all have non-pointer routes. Stream announces its events. Capture, Import, Voice and Edit do not follow that example, and the editor's menu takes text-editing keys away from caption typing.

**Who would struggle, and what removes the barrier?**

| Customer | Barrier | What removes it |
|---|---|---|
| Blind creator using VoiceOver | No spoken result for a finished capture, download, saved take, generated speech or export. Several messages vanish after 2 to 8 seconds | Reuse Stream's announcement pattern (S1) |
| Keyboard-only editor, or anyone who types captions | ⌘⌫ deletes the caption or clip instead of text, and ⌘← moves the playhead instead of the cursor (S2) | Give focused text fields priority |
| Low-vision reader in light mode | Orange problem messages are 2.31:1 (S3) | Use the text-safe warning ink the project already has |
| Keyboard user in the capture preview | The documented ⌘⌫ does not respond (S4) | Fix the key |

Score: **78 / 100**. Recommendation: **conditional, not ready until S1 to S3 are closed**.

## 2. Scoring criteria (locked) and initial score

Scope note: spoken review by a person is out of scope by the owner's decision. It has no weight here. Its share of criterion 1 was reassigned to what the accessibility tree and source can show.

| # | Criterion | Weight | Score | Why |
|---|---|---:|---:|---|
| 1 | Names, roles and values in the accessibility tree | 20 | 18 | 0 unnamed controls in 6 rooms. Region position is not in the selector's value |
| 2 | Status changes and errors announced | 20 | 12 | Stream, Wire and timecode errors are good. Capture, Import, most of Voice and Edit results are silent |
| 3 | Keyboard completion and shortcut safety | 20 | 14 | Full editing routes exist. Caption typing loses standard keys |
| 4 | Contrast (4.5:1 text, 3:1 non-text) | 15 | 12 | Stream, timeline and most Wire inks pass. Orange text fails |
| 5 | Meaning without colour | 10 | 9 | Mute, meters, scenes and preflight use symbols, words and numbers |
| 6 | Reduce Motion, Reduce Transparency, Increase Contrast | 8 | 8 | Handled in the editor, Stream surfaces, meters and capture card |
| 7 | Text size and target size | 7 | 5 | Voice and Wire resize reading text. The room rail is fixed at 11 pt |
| | **Total** | **100** | **78** | |

## 3. Areas inspected

Room rail and host, timeline and its targets, viewer, inspector, media library, editor menu, Moments search, region selector, crop, capture card, capture popover, countdown, Stream preview, mixer, meters, scene editor, scene shelf, destinations, quick actions, alerts, Voice recording, editor, speech and clips, Import queue, library, player and messages, Wire theme, reader keys and library. Searched but not read in full: the rest of Wire, Import Discover and Inspector, Stream inspector and library, editor sheets.

## 4. Evidence collected

- Baseline images viewed: Edit, empty Edit, Import (three states), Wire (two), Stream, Voice and Capture in compact light. Pixels sampled.
- Baseline packaged-app log: every room reported `unnamed=0`, `missing=[]` and `clipped=[]`. Accessibility press selected a caption, a video clip and a voice clip. All six room shortcuts worked.
- Standalone fixtures, without launching the product: key events against the editor's menu key equivalents, the Delete-key button test, system colour ratios and project colour ratios.
- Existing tests filtered by Accessibility, InterfaceTests and Contrast: 21 tests in 2 suites passed.
- AppKit's own key-binding file, read to confirm the standard text actions.

| Project colour pair | Ratio |
|---|---:|
| Room rail, white on active purple | 6.60 |
| Clip and caption badges, white text | 6.81 to 8.01 |
| Caption clip, black text | 13.00 |
| Stream text inks, light | 5.80 to 6.76 |
| Stream text inks, dark | 6.58 to 8.74 |
| Wire text, warning and danger, light | 5.02 to 6.91 |
| Wire success, light on paper | 4.25 |
| Wire danger, dark on card | 4.09 |
| System orange on white | **2.31** |

## 5. Confirmed deficiencies

| ID | Severity | Category | Location | Summary |
|---|---|---|---|---|
| A11Y-S1 | P2 | Announcements | `SnapShadows/App/AppDelegate.swift:135`, `VideoShadowsUI/AppModel.swift:885`, `VoiceShadows/VoiceShadowsApp.swift:538`, `ClipShadows/TimelineTools.swift:142` | Results are shown but not announced, and many disappear |
| A11Y-S2 | P2 | Keyboard | `ClipShadows/EditorCommands.swift:88,89,105` | Menu shortcuts take text-editing keys from caption and number fields |
| A11Y-S3 | P2 | Contrast | several, listed below | Orange problem text at 2.31:1 |
| A11Y-S4 | P3 | Keyboard | `SnapShadows/Features/Preview/PreviewWindow.swift:316` | Documented ⌘⌫ Move to Trash does not respond |
| A11Y-S5 | P3 | Timing | `SnapShadows/Features/Preview/QuickPreview.swift:124` | Capture card closes after 8 seconds, with no pause for a VoiceOver cursor |
| A11Y-S6 | P3 | Values | `SnapShadows/Features/Selection/SelectionOverlay.swift:130` | Moving a region with arrow keys gives no position |

### A11Y-S1 · P2 · Silent results in four rooms
- **Evidence:** the only announcement calls are in Stream, Wire, the editor's filter and timecode fields, and Voice's microphone check. There are none in Import or the host. Capture posts only a selector value change.
- **Code trace:**
  - Capture success changes the menu bar item's label for 2 seconds (`StatusController.swift:158`) and shows a card.
  - Import `post` adds a message and removes non-errors after 6 seconds.
  - Voice sets a status or error banner for a saved take or import. No announcement follows.
  - Edit shows "Saved" or "Imported" text for 5 seconds.
- **Expected:** one short spoken result for each finished or failed job. **Actual:** nothing is posted.
- **Mitigation already present:** the latest capture stays in the popover, Import keeps a log and leaves errors on screen, and Edit keeps Show in Finder.
- **Impact:** long jobs have to be polled by hand.
- **Root cause:** each room built its own message surface, and only Stream included speech.
- **Correction:** move a small announcer into StudioKit and call it from those four message points. Skip progress ticks.
- **Regression test:** inject a recording announcer and assert one message per success and failure in each room.

### A11Y-S2 · P2 · Caption typing loses standard keys
- **Evidence:** executed. With a text editor focused and the same key equivalents in a menu, the menu took ⌘⌫ and ⌘←, and the editor did not claim them. AppKit defines these as delete to start of line and move to start of line. `deleteSelectedClip` removes the selected caption first (`EditorStore.swift:588`). No editor source checks for text focus.
- **Reproduction (trace):** select a caption, type in Caption text, press ⌘⌫ to clear the line. The menu item is enabled because a caption is selected.
- **Expected:** the text before the cursor is deleted. **Actual:** the whole caption is removed. In a clip's Photo duration field, the clip is removed and later clips move. ⌘← and ⌘→ move the playhead.
- **Mitigation already present:** the deletion can be undone.
- **Root cause:** timeline keys are global menu equivalents with no text-focus rule. Wire already has one (`ReaderKeys.isTyping`).
- **Correction:** when the first responder is an editable text view, forward the matching text action, or disable these commands while a field is focused.
- **Regression test:** focus Caption text, send ⌘⌫, ⌘← and ⌘→ through the packaged probe, and assert that the caption count and playhead are unchanged.

### A11Y-S3 · P2 · Orange problem text
- **Evidence:** 2.31:1 computed for system orange on the light background.
- **Where:** `WireShadows/SourceManagerView.swift:80`, `FeedEditorView.swift:105`, `FeedListView.swift:124`, `LaunchView.swift:127`, `BackupView.swift:58`, `GroupRepairView.swift:45`, `StoryReaderView.swift:273`, `LibraryView.swift:391`, `SettingsView.swift:344`, and `VideoShadowsUI/InspectorView.swift:165`, `DiscoverView.swift:134`, `Components.swift:325`.
- **Expected:** at least 4.5:1. **Impact:** failure messages are the hardest text to read.
- **Root cause:** vivid colour used as ink, although `Theme.warning` (5.02:1) and Stream's warning ink (6.02:1) exist.
- **Correction:** share one text-safe warning ink through StudioKit. Keep orange for symbols beside text.
- **Regression test:** a contrast test over semantic inks in both appearances, plus a source check that rejects `.orange` on text.

### A11Y-S4 · P3 · ⌘⌫ in the capture preview
- **Evidence:** executed with the same declaration. The button ignores the character a real Delete key sends (0x7F) and accepts only 0x08. Menu commands are not affected.
- **Expected:** the confirmation opens, as the tooltip says. **Actual:** nothing. The button itself still works.
- **Correction:** handle the real Delete key in the window, or use a menu command.
- **Regression test:** send the real key event to the hosted preview.

### A11Y-S5 · P3 · Timed capture card
- **Evidence:** code trace. Dismissal pauses for pointer hover, keyboard focus or delete confirmation. The panel is non-activating and excluded from window cycling, so a VoiceOver cursor does not pause it.
- **Expected:** enough time to reach it. **Actual:** 8 seconds. The same actions remain in the popover, which is why this is P3.
- **Correction:** keep the card open while VoiceOver is running, or make the time adjustable.
- **Regression test:** inject the VoiceOver state and assert that no dismissal is scheduled.

### A11Y-S6 · P3 · Region position not spoken
- **Evidence:** code trace. The value contains size only, so a move posts a value change with the same text.
- **Correction:** include left and top position in the value after a move.
- **Regression test:** move by an arrow key and assert that the value changes.

## 6. Concerns needing verification

1. **Wire inspector text may be unreadable after leaving a dark room.** In `Wire-light-compact.png` the window reports light, yet Wire is drawn dark with a light inspector. Sampled text there is 1.11:1. A small fixture with the same switch settled correctly within 0.6 seconds, so this may be a mid-transition capture. Repeat with a longer wait. If it persists, it is a P2.
2. Unmodified timeline keys (Space, I, O, J, K, L, Delete, arrows) use the same menu route. The fixture could not establish their real order with a focused text field, so it is not claimed. It should be included in S2's test.
3. Timeline clips can be pressed and have a menu through accessibility, but do not take keyboard focus. Moments search and Mark Clip Range (X) are working alternatives.
4. Wire success ink (4.25:1) and dark danger ink on cards (4.09:1) are just below 4.5:1. Whether they colour small text was not traced.

## 7. Preferences and P4

- Let the room rail follow a larger text size.
- Announce the countdown before a recording.
- Announce "Copied selection" and "Saved" in Crop, using S1's announcer.

## 8. Required tests

- The regression tests listed for S1 to S6.
- A repeat of the Wire light-appearance capture after a dark room, sampled at 0.5, 2 and 5 seconds.
- An extension of the existing unnamed-control audit to sheets and settings windows.

## 9. Unverified areas

Editor sheets, Import and Stream settings, and parts of Wire were searched but not read in full. Increase Contrast and Reduce Transparency were read in source, not rendered. The key-event results come from fixtures that ask the window, then the menu, in AppKit order. They were not repeated in the packaged app.

Out of scope: spoken VoiceOver review by a person, first-time human users, real microphones and cameras, live broadcasts.

## 10. Initial release recommendation

**Conditional.** No P0 or P1 was found. Three P2 defects are open, each with a contained correction and an existing good pattern in the same codebase.

## Round 2

Reviewed on the merged branch at 41acb81. Criteria and weights are unchanged.

**Score: 96 / 100. Recommendation: conditional. Do not release until SS-010 is closed.** The score does not override an open P2.

| # | Criterion | Weight | Round 1 | Round 2 | Why |
|---|---|---:|---:|---:|---|
| 1 | Names, roles and values | 20 | 18 | 20 | The region's position is in its value. 0 unnamed controls in 6 rooms |
| 2 | Changes and errors announced | 20 | 12 | 17 | Finished and failed jobs speak in all rooms. Failed saves do not |
| 3 | Keyboard completion and shortcut safety | 20 | 14 | 19 | Typing keeps its keys, tested in the real Edit view with its real menus. Slider Left and Right go to the timeline |
| 4 | Contrast | 15 | 12 | 15 | Problem text uses shared inks. Capture text is 5.48:1 or better. Wire's inspector went from 1.11 to 6.02 |
| 5 | Meaning without colour | 10 | 9 | 10 | See the scoring note |
| 6 | Motion, transparency and contrast settings | 8 | 8 | 8 | No change |
| 7 | Text size and target size | 7 | 5 | 7 | See the scoring note |
| | **Total** | **100** | **78** | **96** | |

**Scoring note.** Three points are corrections to my Round 1 scoring, not product improvements. I took 2 points in criterion 7 for the fixed 11 pt rail, which I had myself listed as a P4 preference. I took 1 point in criterion 5 without recording a defect. This time I read every remaining vivid status colour that a source search found, and each sits beside a symbol or words. Without these three points the total is 93.

### Remaining deductions

| Points | Reason |
|---:|---|
| 2 | A failed save is silent in Edit (executed) and Voice (traced) |
| 1 | Voice's refused generation, failed move to Trash and missing take are silent (traced) |
| 1 | A11Y-S7: slider Left and Right |

### Reopened

**SS-010, P2.** With the library folder read-only, an edit in Edit shows "Couldn't save changes…" but posts no announcement (`ClipShadows/EditorStore.swift:279`). A blind editor can keep working without knowing that nothing is being saved. Voice has the same gap (`VoiceShadows/WorkspaceStore.swift:1456`). Announce once when saving first fails, not on every retry.

### New

**A11Y-S7, P3.** With a slider focused in Edit, Left and Right step the playhead, because Previous Frame and Next Frame use the same plain keys in the menu. Up, Down and VoiceOver move exactly one step. This is older than the SS-011 fix. Hand plain Left and Right to a focused slider before the menu sees them.

### Closed from Round 1

S1 except as reopened above, S2, S3, S4, S5 and S6. Concern 1 (Wire's unreadable inspector) no longer appears in the render. Concern 2 (plain timeline keys while typing) is settled: text wins.

### Limits

Key results come from a hidden background window running the product's own Edit code at the shipped design version, with Keyboard Navigation simulated. They were not repeated by hand in the packaged app. Increase Contrast was not rendered.

## Round 3

Reviewed at e4dfff0, compared with 41acb81. Criteria and weights are unchanged.

**Score: 99 / 100. Recommendation: approve for accessibility.** I found no open P0, P1 or P2 accessibility defect.

| # | Criterion | Weight | Round 1 | Round 2 | Round 3 | Why |
|---|---|---:|---:|---:|---:|---|
| 1 | Names, roles and values | 20 | 18 | 20 | 20 | Voice's new banner and Wire's new page have clear names and text |
| 2 | Changes and errors announced | 20 | 12 | 17 | 19 | Failed saves and refused actions now speak once. One Voice message at opening does not |
| 3 | Keyboard completion and shortcut safety | 20 | 14 | 19 | 20 | A focused slider keeps Left and Right. Typing still keeps its keys |
| 4 | Contrast | 15 | 12 | 15 | 15 | Lowest text in the room renders is 4.64:1 (selected sidebar rows are under Limits). Secondary text went from 3.95:1 to 5.94:1 or better |
| 5 | Meaning without colour | 10 | 9 | 10 | 10 | No change |
| 6 | Motion, transparency and contrast settings | 8 | 8 | 8 | 8 | No change |
| 7 | Text size and target size | 7 | 5 | 7 | 7 | No change |
| | **Total** | **100** | **78** | **96** | **99** | |

Three of the points gained in Round 2 were corrections to my own Round 1 scoring, as noted there.

### Results for my assigned corrections

| Item | Result | Evidence |
|---|---|---|
| SS-010 | VERIFIED | Executed in Edit and Voice: a failed save is spoken once for each failure, not on every retry. Refusals, the missing take and Trash speak. Stream was checked by a passing test and by trace |
| SS-078 (A11Y-S7) | VERIFIED | Executed in the real Edit view with its real menus: all four arrows move a focused slider one step and the playhead stays put |
| SS-076 | VERIFIED, measured | Rendered text in six rooms. Shared ink reads 5.94:1 or better |

### Shared contrast scan

It covers every room. A grey label added to each of the 10 source folders with Swift was reported every time. Of 276 lines put back to system grey, it reported 256. The other 20 hold symbols and one outline, no words. Weakening the shared ink itself also fails.

It does not catch every bad colour. It knows only system greys and missed 10 of 13 other faint colours. I read every current use of such colours and found no words below 4.5:1.

### Remaining deduction

| Points | Reason |
|---:|---|
| 1 | A11Y-S8 below |

### New

**A11Y-S8 · P3 · Voice doesn't speak that voice files are missing (`VoiceShadows/WorkspaceStore.swift:218`)**
- **Status:** confirmed by running it. It is older than this round, and I missed it in Round 2.
- **Reproduction:** remove one voice file from the library's references folder, then open Voice.
- **Expected:** the message is shown and spoken once, as Edit does with its opening problems.
- **Actual:** "Some voice files are unavailable. Return them to VoiceData/references and reopen Shadow Studio. Your transcripts are saved." is shown. Nothing is spoken.
- **Impact:** a blind person can start work without knowing that a voice is missing. The text can still be reached with VoiceOver, and nothing is lost.
- **Correction:** announce the message once when Voice appears.

**A11Y-S9 · P4 · Test gap: selected rows are never drawn with the coloured selection (`Tests/StudioKitTests/ReadableTextTests.swift:139`)**
- **Status:** confirmed. I changed `rowDetail()` to always use the dark ink, and the test still passed.
- **Impact:** none for customers today. In an active window the real row text turns white and reads 4.75:1 in light and 5.48:1 in dark. With the change it would read 1.35:1 and 3.09:1, and no test would notice.
- **Correction:** draw the row in a key window and check that the selection is coloured before measuring. The scan could also list the other faint colours. No points taken.

### Limits, no points taken

- Key and speech results come from a hidden background window running the product's own code. Keyboard Navigation was simulated. I recorded the announcements that were sent, and nobody listened to them.
- Three things in Stream and Wire were not executed: Stream's Library errors, the order of its damaged-take warning, and Wire's new page in dark.
- Increase Contrast was not rendered.
- White detail text on a selected sidebar row reads 3.57:1 in light and 3.96:1 in dark. The system's own titles read the same there, so I did not count it.

### Recommendation

**Approve for accessibility.** A11Y-S8 is a small correction worth making soon. It need not hold the release.

## Round 4

Reviewed at 0ac90d2, compared with e4dfff0. Criteria and weights are unchanged.

**Score: 99 / 100. Recommendation: approve for accessibility.** I found no open P0, P1 or P2 accessibility defect. All my assigned corrections hold. One of the other corrections made a failure message in Import silent (A11Y-S10, P3).

| # | Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Why |
|---|---|---:|---:|---:|---:|---:|---|
| 1 | Names, roles and values | 20 | 18 | 20 | 20 | 20 | The new buttons, titles and messages have clear names |
| 2 | Changes and errors announced | 20 | 12 | 17 | 19 | 19 | Voice's opening news now speaks. Import's damaged-library message does not |
| 3 | Keyboard completion and shortcut safety | 20 | 14 | 19 | 20 | 20 | Return opens Backup Instructions. ⌘R pauses and resumes the queue |
| 4 | Contrast | 15 | 12 | 15 | 15 | 15 | Floating messages and popovers are solid and read 5.48:1 or better |
| 5 | Meaning without colour | 10 | 9 | 10 | 10 | 10 | No change |
| 6 | Motion, transparency and contrast settings | 8 | 8 | 8 | 8 | 8 | The floating cards no longer depend on Reduce Transparency |
| 7 | Text size and target size | 7 | 5 | 7 | 7 | 7 | No change |
| | **Total** | **100** | **78** | **96** | **99** | **99** | |

The point for A11Y-S8 is returned, and A11Y-S10 costs one. No points are held for a decision that belongs to the owner.

### Remaining deduction

| Points | Reason |
|---:|---|
| 1 | A11Y-S10 below |

### Results for my assigned corrections

| Item | Result | Evidence |
|---|---|---|
| SS-096 (A11Y-S8) | VERIFIED | Test run with the real Voice room and a missing voice file: the message is spoken once, and not again on return. A restored draft joins the same announcement |
| SS-010, Round 3 addition | VERIFIED | Tests run: an unreadable library, unreadable audio, a changed microphone, a draft that can't be saved and a cancelled transcription each speak once. I read the engine setup buttons and did not run them |
| SS-097 (A11Y-S9) | VERIFIED | Test run: the row must be drawn on a coloured selection, and a second test shows that fixed ink fails there. Lists, sidebars and tables, light and dark |
| SS-115 | VERIFIED | Test run on this Mac. The rule is right: macOS chooses the selection colour, and the detail must read at least as well as macOS's own title. Rows that are not selected still need 4.5:1. The newer macOS 27.0.1 result on GitHub is not known to me |
| SS-076 | VERIFIED, measured | My own drawing of Import's message over white and over black: 5.48:1 in light and 6.41:1 in dark, with a solid background. A real popover measured the same. The project's test for Quick Preview and the countdown passed over both backgrounds |
| SS-086, names and speech | VERIFIED | Test run: the command stays on, also after a relaunch. The dialog is titled "Finish erasing removed items?" and explains itself. Both results go through the message function that speaks |
| SS-087, names and keys | VERIFIED | Test run: Return opens the instructions. By reading: the button is named "Backup Instructions", and it is absent for a newer library |
| SS-093, names, keys and speech | VERIFIED | Tests run: the control changes between Pause, Resume and Start Queue. The accessibility tree reads "Status: Queue paused". By reading: the menu item and the toolbar button share one name and ⌘R. Pausing is not announced, like every other job that the customer stops |

### New

**A11Y-S10 · P3 · Import doesn't speak that the library is damaged (`VideoShadowsUI/AppModel.swift:399-404, 459, 504`)**
- **Status:** confirmed by running it. The correction for SS-090 caused the part that happens during a job.
- **Reproduction:** start a download task, then send Import the two events that the engine sends when it finds damage during a job (`library.problem`, then an error with the code `library_damaged`), and let the task fail.
- **Expected:** the message is shown and spoken once.
- **Actual:** the message is shown and the queue is emptied. Nothing is spoken. The same error without that code, which is how e4dfff0 handled it, is spoken: "Downloading failed. Your Import library is damaged…".
- **Also silent:** damage that the engine finds with no action running, and a library that can't be opened when Import starts. The last one is older, and I missed it in earlier rounds.
- **Impact:** a blind person can wait for a download that has stopped. Damage is rare, the message stays on screen where VoiceOver can reach it, and the next action that needs the library speaks the reason. Nothing is lost.
- **Correction:** announce the message once in `showLibraryProblem`.
- **Regression test:** send those events to a model with a recording announcer and require one announcement.

### Not checked

- Nobody listened with VoiceOver. I counted the announcements that were sent.
- Damage was simulated with the engine's events. I read the engine side and did not run it with a damaged file.
- Wire's "Library unavailable" page was not measured again. It uses the page style that I measured in Round 3.
- Increase Contrast was not rendered. Stream's paused-preview label was only read.
- The result of the newest GitHub run is unknown to me.

### Recommendation

**Approve for accessibility.** A11Y-S10 is a small correction. It need not hold the release.

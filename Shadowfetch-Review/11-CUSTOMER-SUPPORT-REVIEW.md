# Shadow Studio · 25 December 2026 · Support · Sophia Mitchell

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

# Sophia Mitchell · Shadow Studio · Round 2

**92/100, up from 82. VERIFICATION INCOMPLETE.** Same five 20-point criteria. First success 16→18 (tool setup), accurate settings and consent 16→19 (browser and manual install distinguished), recovery and cancellation 16→17 (Wire route), export and removal 18→19 (optional tool folder), help and escalation 16→19 (persistent warning).

Independent diff review against 6d3c8c9. I ran 15 document tests and four focused Swift tests from scratch/board25/ss/verify/debug. The sandbox denied two synthetic report writes on the first attempt. All four Swift checks passed in an isolated scratch home on approved retry. Logs ss-scripts1 and ss-frozen1 show 80 script checks and one frozen import job passed. I did not count ss-suite1 or ss-interface as complete while still running.

* SS-CX1 verified. Sources/StreamShadows/UI/Components/InspectorSidebar.swift:685–701 and ViewModels/StreamViewModel.swift:1319–1330 now match README.md:75 and docs/Guide.md:9–12,22–23,186. SettingsDiscoveryTests.swift:28–51 passed with stubbed URL success/failure, no installation, a missing executable bit and successful manual recheck. Guide line 169 distinguishes separately stored tools.
* SS-CX2 verified for the message and topic. Sources/WireShadows/StoryStore.swift:64 describes Wire Help → Backups before quitting. WireRoomTests.swift:15–21 checks the route, copy advice and import topic. The ss-probe log reports Help verified, but Sources/Shadowstudio/StudioProbe.swift:237–247 checks neither Wire Help nor the Backups topic. Confirm live reachability from a damaged library.
* SS-CX3 verified. Sources/Shadowstudio/SupportReport.swift:57–58 warns about names and manual review. ShellTests.swift:104–118 and the chosen-file test passed, including persisted “New Project” and hidden quoted text. Real save-panel cancellation remains unverified.

**Challenge to Charlotte Bennett.** Merge SS-PROD-01 with SS-CX1. Her browser correction is sufficient for the false promise. The fixture checks path detection only. It cannot demonstrate working encoding, successful dual-tool setup by a novice or time saved. The new probe establishes synthetic transfer and reopen and Voice recovery. Its muted slate cannot justify a live readiness or retention claim. Require a local rehearsal and first-time and returning journey measurements.

## Independent intake

# Sophia Mitchell · Customer experience and support · Shadow Studio

## Executive summary and initial score

**82/100 · VERIFICATION INCOMPLETE.** Sample editing and save recovery offer useful entry points. The Stream setup action opens a website while the guide promises on-demand installation. Wire recovery directions and support report language need correction. Hold release.

Fixed criteria for each review round, 20 points each, require independently usable paths and clear expectations. First success **16** (sample available, missing-tool detour). Accurate settings and consent **16** (room-specific settings, misleading install action). Recovery and cancellation **16** (safe exit checks, incomplete Wire route). Export and removal **18** (clear media/key distinctions, separate tools folder). Help and escalation **16** (public and private paths, contradictory report text). Scores judge source evidence. Unknown tests earn no pass.

## Areas inspected and evidence

Static customer simulations at main 6d3c8c9. Paths below relative to Sources unless stated. No app, external service, camera, microphone, credential, real media or live broadcast used. No runtime tests claimed.

* New editor → Try a Sample → import selected media → switch project while waiting. ClipShadows/ViewerPane.swift:116 wires sample creation. Shadowstudio/Workspace.swift:170–209 checks the destination and gives recovery guidance when it changes. ClipShadows/TimelineTools.swift:140–141 exposes Retry Save and Save a Copy.
* Quit during capture or export → inspect choices. SnapShadows/App/AppDelegate.swift:180 offers Stop and Save. Shadowstudio/Workspace.swift:216–248 blocks pending file work, active streams and schedules, then rechecks before committing.
* Remove a project versus removing media → docs/Guide.md:48 distinguishes Trash and Put Back. ClipShadows/WorkspaceSheets.swift:174 and ClipShadows/ClipShadowsApp.swift:417 separate the actions. StreamShadows/UI/Components/DestinationsPanel.swift:60–73 confirms key deletion. docs/Guide.md:153–179 covers background queue shutdown and residual files. The separate tools path at StudioKit/FFmpegInstaller.swift:8–19 is absent from that removal checklist. Consider mentioning manually installed files without directing blanket deletion.
* Find help → Shadowstudio/Workspace.swift:392–402 offers room settings and distinct public and security links. StudioKit/StudioSupport.swift:5–13 uses remote pages. WireShadows/GuideView.swift:75,81 describes no Studio account and possible provider charges. No first-party purchase, refund or subscription cancellation flow identified.

## Confirmed deficiencies, corrections and required tests

All open. Independent retest pending.

* **SS-CX1 · P2 · First-run tools.** On a Mac missing FFmpeg, follow docs/Guide.md:9–12,184 and README.md:75 to Stream → Output → Install FFmpeg. StreamShadows/UI/Components/InspectorSidebar.swift:685–701 invokes openFFmpegDownloads. StreamShadows/ViewModels/StreamViewModel.swift:1319–1324 opens a download website and asks for Refresh. The installer at 1282–1311 has no production caller in Sources. Label the action “Open FFmpeg Downloads…” and explain manual installation, Browse and detection in all three surfaces. Avoid silently enabling network installation. Test the missing-tool state with a stub URL opener, then a disposable valid executable selection, refresh and failure. Confirm Import separately requires ffprobe.
* **SS-CX2 · P3 · Recovery instructions.** A damaged library gets “Help → Backups” at WireShadows/StoryStore.swift:64–68. Shadowstudio/Workspace.swift:395–403,417–421 and WireShadows/App.swift:128–136 expose Wire Help only in Wire. Backups is a topic inside it (WireShadows/GuideView.swift:11,65–71). Give the full route before Quit, preserving private copy, move-aside and verified restore instructions. Test a disposable damaged library from launch and a running room. Verify the topic and backup guide are reachable.
* **SS-CX3 · P2 · Diagnostic expectations.** Save a report and read its header. Shadowstudio/SupportReport.swift:57 says the marker replaces every word that could be yours. Lines 76–125 preserve recognized words including “New” and “Project” unquoted. The save panel at 132 and docs/Guide.md:186–194 instead acknowledge residual names. Put that qualified warning in the persistent file too. Test a synthetic ordinary-word project name and a quoted sentinel, assert suppression where promised and confirm the saved warning, cancellation and a denied save. No disclosure observed.

## Ten hypothetical one-star reviews and prevention

Plausible reactions grounded in the paths above, not customer reports or ten additional defects.

1. “Install just opened a website.” Name the browser action accurately.
2. “Streaming worked but Import still wanted another tool.” Distinguish the ffprobe requirement during setup.
3. “I opened settings and saw the wrong controls.” Name the active room in settings.
4. “The file didn’t follow me to my next project.” Retain the destination warning and explain how to retry.
5. “I couldn’t quit before my scheduled stream.” Point directly to pending schedules.
6. “I trashed the project but the media remains.” Explain the separate unused-media action.
7. “I can’t find Help → Backups.” Give the nested Wire Help path.
8. “The report said my words were hidden.” Qualify the saved report and prompt review.
9. “I didn’t expect charges for a model check.” Repeat provider cost guidance beside testing.
10. “I removed Studio and still found tools.” List the optional separate directory in uninstall instructions.

## Potential concerns and unverified areas

Check offline guide availability, first-run completion, cancellation and actual save recovery with synthetic media, Voice setup, changed destinations, denied permissions, assistive access, provider sign-ins and actual links. No measured refund rates, customer sentiment or operational failures inferred from these simulations.

---

## Earlier board record

# Shadow Studio: customer experience and support review

Reviewer 10, Sophia Mitchell, Director of Customer Experience and Support. Round 1.

## 1. Executive summary

What would make a customer uninstall this? A full disk they can't clean up, and a backup they can't open.

- Edit copies the media you import into its library. It has no way to delete a project or that media, and nobody is told how to reclaim the space.
- Import offers "Restore Backup", but the app cannot open the restored library.
- While typing a caption, ⌘⌫ deletes the whole caption instead of the line. It can be undone, but it will feel like a bug.

The rest is good support-minded work. Help has a guide, release notes and a problem link. Quit protects recordings and drafts. Errors are plain and usually give a next step. Every control I checked from the Guide exists. I found no way to lose a finished file without a warning.

**Initial score: 78 / 100. Recommendation: do not release yet.** I found no P0 or P1, but the score is well below 95.

## 2. Scoring criteria and initial score

Criteria and weights are locked for later rounds. Checks the owner removed from scope carry no weight.

| # | Criterion | Weight | Score | Why |
| --- | --- | ---: | ---: | --- |
| 1 | First run: next step is obvious, terms are explained | 15 | 12 | Try a Sample and room placeholders are clear. FFmpeg and Voice need Terminal. |
| 2 | Actions do what their labels promise | 20 | 15 | Caption keys misfire (S1). Two "Go Live" buttons mean different things (S4). |
| 3 | Error messages say what happened and what to do | 15 | 13 | Strong across Capture, Stream, Voice and Wire. Some Edit errors stop at "Cannot…" (S7). |
| 4 | Undo, confirmation and recovery | 20 | 17 | Trash, undo, recovery copies and quit protection are thorough. Import restore is a dead end (S2). |
| 5 | Help and documents match the app | 10 | 9 | Named controls exist. Some release jargon and older product names remain (S6). |
| 6 | Support path, diagnostics, uninstall | 10 | 6 | Report a Problem exists. A report file exists only in Import, and there is no uninstall help (S5). |
| 7 | Control over data: export, delete, reclaim | 10 | 6 | Exports are good. Edit projects and media cannot be deleted (S3). |
| | **Total** | **100** | **78** | |

## 3. Areas inspected

Host window, room rail, transfer actions, quit flow, Help menu and Settings routing. In each room I read menus, settings, confirmations and error text: Edit, Capture, Import, Wire, Voice and Stream. I also read the Guide in full, the opening of the README, Wire's in-app guide and its bundled reference files, and the Import engine's restore code. Large service files were searched for customer-facing text, not read line by line.

## 4. Evidence collected

- **Executed:** an offscreen window with a focused text view and a menu declared like Edit's Timeline menu, sent hardware-style key events. The text view and window declined Command-Delete and Command-Left. The menu then ran Ripple Delete and Go to Start.
- **Executed:** the Import engine's restore function against an empty temporary library. It wrote `Restored.sqlite3`. A new session still opened `queue.sqlite3`.
- **Viewed:** renders of Edit (empty, populated, compact), Capture, Import (welcome and main), Wire, Voice and Stream, with light compact versions of Stream, Voice, Wire and Edit. Toolbars are not included in these images.
- **Checked by search:** the Guide's named buttons, menu items, status words and file names against the source, and every reference file linked from Wire's guide. All exist. `PRIVACY.md` is created by the build script.
- I did not run the test suite.

## 5. Confirmed deficiencies

| ID | Severity | Category | Defect |
| --- | --- | --- | --- |
| CX-S1 | P2 | Accidental action | ⌘⌫ while typing a caption deletes the caption |
| CX-S2 | P2 | Recovery | A restored Import backup cannot be opened in the app |
| CX-S3 | P2 | Data control | Edit projects and imported media cannot be deleted |
| CX-S4 | P2 | Misleading label | "Go Live" opens a room in one place and broadcasts in another |
| CX-S5 | P2 | Support | No app-wide report file and no uninstall instructions |
| CX-S6 | P3 | Terminology | Older product names and internal round labels appear to customers |
| CX-S7 | P3 | Errors | Some Edit errors have no next step |
| CX-S8 | P3 | Settings | Settings in Capture opens a window holding one button |

### CX-S1. ⌘⌫ while typing a caption deletes the caption (P2)
- **Files:** `Sources/ClipShadows/EditorCommands.swift:88-89`, `:104-105`; `InspectorPane.swift:246`; `EditorStore.swift:587-588`, `:634-639`.
- **Repro:** select a caption, type in the Caption text box and press ⌘⌫. The key order was executed in an isolated window. The deletion was traced: with a caption selected, Ripple Delete calls delete caption.
- **Expected:** text before the cursor is deleted, as in other Mac apps. **Actual:** the whole caption goes. ⌘← and ⌘→ also jump the playhead instead of the cursor.
- **Impact:** lost wording and a confusing moment. ⌘Z brings the caption back.
- **Root cause:** menu shortcuts stay active while a text field has focus.
- **Smallest complete correction:** disable the clashing Timeline commands, or pass them to the text view, whenever a text view is the first responder.
- **Regression test:** focus the caption editor, send ⌘⌫, ⌘← and ⌘→, and expect the caption and playhead unchanged.

### CX-S2. A restored Import backup cannot be opened (P2)
- **Files:** `Sources/VideoShadowsUI/SettingsView.swift:341-347`; `AppModel.swift:864-869`; `EngineLocator.swift:18-20`; `Engine/videoshadows/maintenance.py:38`; `storage.py:77`.
- **Repro (engine part executed):** Import › Settings › Advanced › Restore Backup to a New Library. Choose a backup and a destination.
- **Expected:** a way to use the restored library. **Actual:** the message says the current library was not changed and gives a path. The app always opens its fixed library, and only an environment variable changes the folder.
- **Impact:** after a real loss, the backup feature does not get the customer's library back.
- **Root cause:** restore was built as a safe copy, without the step that switches to it.
- **Correction:** after restoring, offer "Use This Library". Stop the engine, keep the current library beside it as a dated copy, swap, then restart. Until then, rename the button "Extract Backup…" and document the manual steps.
- **Regression test:** back up a library with one item, start with an empty one, restore, switch, and expect the item.

### CX-S3. Edit projects and media cannot be deleted (P2)
- **Files:** `Sources/ClipShadows/WorkspaceSheets.swift:86-200`; `LibraryPane.swift:286-290`; `EditorImport.swift:21`; footer at `ClipShadowsApp.swift:401`.
- **Trace:** the Projects sheet offers New, Recover Copy, Cancel and Open. No code deletes a project. "Remove from Project" drops the reference and leaves the copied file. The only file removal in this room is for unfinished work and interrupted saves.
- **Impact:** video files are large. On the same drive a copy may share space with the original at first, but once the original is deleted the hidden copy keeps that space. Test projects also stay in the list forever. Settings says to back up the folder but not how to free space.
- **Correction:** add "Move Project to Trash…" with a size. Then offer to move media that no project uses to the Trash. Show the library size in Settings.
- **Regression test:** two projects share a file. Trashing one keeps the file, and trashing both offers it for removal.

### CX-S4. Two "Go Live" buttons do different things (P2)
- **Files:** `Sources/Shadowstudio/StudioSurface.swift:100-102`; `Sources/StreamShadows/ViewModels/SessionSafety.swift:27-31`; `PublishingSession.swift:76-88`; default at `StreamViewModel.swift:163`.
- **Trace:** in Edit, a prominent red "Go Live" button only opens the Stream room. In Stream, once a destination is ready, "Go Live" starts broadcasting at once, because the review option is off by default.
- **Impact:** the harmless button teaches people that the label is safe. The next press is public. The opposite is also true: in Edit the button does not do what it says.
- **Correction:** rename the Edit button "Open Stream" and drop the red style. Turn on "Review preflight before going live" for new installations.
- **Regression test:** assert that only a control that starts a broadcast uses the label, and that a new profile opens the review first.

### CX-S5. No app-wide report file or uninstall help (P2)
- **Files:** `Sources/Shadowstudio/Workspace.swift:319-324`; `Sources/VideoShadowsUI/SettingsView.swift:362-375`; `docs/Guide.md:113-117`.
- **Trace:** Report a Problem opens the issues page. The Guide asks for build, macOS version, room and steps. Only Import can save a redacted report. Stream can copy its log and connection readings. Edit, Capture, Voice and Wire offer nothing equivalent. No page explains how to remove the app, its libraries, saved keys or Import's background queue.
- **Impact:** slow support threads, and leftover files after people think they have uninstalled.
- **Correction:** add Help › Save Support Report… with the build, macOS version, tool status and recent redacted messages for every room. Add "Remove Shadow Studio" to the Guide, and tell people to turn off the background queue first.
- **Regression test:** create a report with a fake key and web address in the logs and expect neither in the file.

### CX-S6. Old product names and internal labels (P3)
- **Files:** `VideoShadowsCore/EngineClient.swift:15-16`, `:533`; `VideoShadowsUI/SettingsView.swift:338-368`; `WireShadows/GuideView.swift:75`, `:138`; `WireShadows/ContentView.swift:174`; `VoiceShadows/WorkspaceStore.swift:238`; `StreamShadows/UI/Components/UplinkDiagnostics.swift:148`; `ClipShadows/ProjectPackage.swift:56`; `SnapShadows/App/AppDelegate.swift:334`; `docs/Guide.md:69`.
- **Trace:** a customer who bought Shadow Studio reads "The VideoShadows engine keeps stopping", "Choose a ClipShadows project package" and "WireShadows has no accounts". The About panel opened from Capture says "By ShadowCode", which is a different product. The Guide mentions "the R28 source preview".
- **Correction:** use "Shadow Studio" and room names in visible text. Keep old names only for importing old libraries. Do not rename files on disk or formats.
- **Regression test:** scan visible strings for the old names, with a short approved list.

### CX-S7. Some Edit errors stop at the problem (P3)
- **Files:** `Sources/ClipShadows/AudioAnalysis.swift:40`, `:87`, `:100`; `HardwareExporter.swift:226`, `:256`, `:286`, `:313`, `:342`, `:347`, `:393`; `ProjectLibrary.swift:63-92`.
- **Trace:** "Cannot configure the video writer." and "Two clips overlap on the same track." reach the customer without a next step. Nearby messages about space and folders show the right standard.
- **Correction:** add one action to each group: try another format, check space, or open the previous save from Projects.
- **Regression test:** require a next step in every error of these types.

### CX-S8. Settings in Capture is an extra step (P3)
- **Files:** `Sources/Shadowstudio/Workspace.swift:354-356`.
- **Trace:** in Capture, ⌘, or the gear opens a window with one button, "Capture Settings…", which opens the real settings.
- **Correction:** show Capture's settings directly in that window.
- **Regression test:** open Settings from each room and expect that room's controls.

## 6. Concerns needing verification

- **Other keys while typing captions.** ⌥← and ⌥→ are Previous and Next Marker, and single letters such as N and I are also menu shortcuts. My isolated window could not prove how a live key window treats these. If they are taken while someone types, this is worse than CX-S1. Check it in the running editor.
- **Wire, light and compact.** The inspector text in the render is white on pale grey and almost unreadable, while the rest of the room is dark. It may be a capture effect. The visual reviewers should confirm it.
- **Quit with a schedule.** The alert offers only Keep Open and names several possible causes in one sentence (`Workspace.swift:152`). Someone with a forgotten schedule may not know where to cancel it.
- **Help needs the internet.** The main Help item opens the newest online guide, which may not match the installed build. I could not check the page itself.

## 7. Preferences and P4 enhancements

- Offer to help install FFmpeg from one place instead of explaining it in Stream and Import separately.
- Voice setup asks for a Terminal command and about 5 GB. The steps are honest and clear, but a guided installer would serve more people.
- Give "Remove" on a watched source an undo (`VideoShadowsUI/SettingsView.swift:188`).
- Use simpler words in Wire's backup text, such as "other apps" for "consumers and other writers".

### Ten hypothetical one-star reviews

These are invented examples. No customer wrote them.

1. **"Ate 80 GB and won't give it back."** "I can't delete old projects." Observed, CX-S3 (the size is invented). Prevent: Move to Trash and a library size.
2. **"Backups are useless."** "It restored to a file the app can't open." Observed, CX-S2. Prevent: Use This Library.
3. **"Deletes my captions while I type."** "One normal shortcut and the caption is gone." Observed, CX-S1. Prevent: text editing wins.
4. **"I went live by accident."** "The same button had been harmless in Edit." Labels observed, CX-S4. The accident is a plausible scenario. Prevent: rename it and review first.
5. **"What is VideoShadows?"** "I bought Shadow Studio. The error is about another app." Observed, CX-S6. Prevent: one product name.
6. **"Needs Terminal to make a voice."** "A command and a 5 GB download before the first word." Observed, `VoiceShadows/StudioSettings.swift:173-190`. Prevent: a guided installer and an early warning.
7. **"Streaming didn't work out of the box."** "It wanted FFmpeg, whatever that is." Observed, `StreamViewModel.swift:587`. Prevent: one setup step with a plain explanation.
8. **"Won't let me quit."** "It says it's still working and only offers Keep Open." Observed, `Workspace.swift:152`, `:214-226`. Prevent: name the exact task and link to it.
9. **"Uninstalled it and it kept running."** "A background task was left behind." Plausible scenario; the opt-in queue is in `VideoShadowsUI/SettingsView.swift:167-174`. Prevent: removal instructions.
10. **"Support asked me twenty questions."** "There was no report to send." Observed, CX-S5. Prevent: one report for the whole app.

## 8. Required tests

- Text editing keys in the caption editor, marker name and timecode fields of the running editor.
- Import backup, restore and switch, starting from an empty library.
- Project and media deletion with shared files, a full disk and undo from the Trash.
- "Go Live" label use and the default review setting in a new profile.
- Support report redaction.
- A scan of visible text for old product names and of Guide controls against the source.

## 9. Unverified areas

- The online help, releases and issues pages, because no network was used.
- Toolbars, which the renders leave out, and the parts of large service files that hold no customer-facing text.
- Out of scope by the owner's decision: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review, and first-time human users.

## 10. Initial release recommendation

**Not ready for paying customers.** Fix CX-S1 to CX-S5, verify the caption key concern in the running editor, and rescore against the same criteria.

## Round 2

**Score: 91 / 100 (Round 1: 78). Recommendation: do not release yet.** One reopened P2 is small to fix. Checked on the merged branch at 41acb81.

| # | Criterion | Weight | Round 1 | Round 2 | Why |
| --- | --- | ---: | ---: | ---: | --- |
| 1 | First run | 15 | 12 | 13 | The Guide has one tools table and clear Voice steps. Wire's own backup no longer needs Python. |
| 2 | Labels keep their promise | 20 | 15 | 20 | Typing keys stay with the text. "Go Live" appears only in Stream. |
| 3 | Error messages | 15 | 13 | 14 | Edit's messages now give a next step. |
| 4 | Undo, confirmation, recovery | 20 | 17 | 18 | An Import backup can now be used, even when the library is damaged. |
| 5 | Help matches the app | 10 | 9 | 9 | Recovery commands work as printed. Old names are gone. |
| 6 | Support path, diagnostics, uninstall | 10 | 6 | 7 | App-wide report, removal steps and a private security route exist. |
| 7 | Control over data | 10 | 6 | 10 | Projects, unused media and removed Import records can be cleared. Library size is shown. |
| | **Total** | **100** | **78** | **91** | |

### Remaining deductions

- **Criterion 1, 2 points:** streaming, downloads and speech setup still need Terminal or a tool the customer installs.
- **Criterion 3, 1 point:** the full Wire backup command does not say when the library is missing. It lists validation, stability, storage and limits instead.
- **Criterion 4, 2 points:** CX2-S1.
- **Criterion 5, 1 point:** CX2-S3.
- **Criterion 6, 3 points:** SS-023 reopened (2) and CX2-S2 (1).

### Reopened

**SS-023 (P2).** Executed through the real engine. An address with an apostrophe, such as `…/Schindler's_List?key=…`, keeps the rest of its path and its key in Import's support report. Cause: `Engine/videoshadows/runtime.py:117` and `:145`. The preview lets a careful customer notice, but Settings promises this cannot happen.

### New defects

| ID | Severity | Defect |
| --- | --- | --- |
| CX2-S1 | P3 | A project in the Trash cannot be recognized |
| CX2-S2 | P3 | Removal steps leave out private copies |
| CX2-S3 | P3 | The Guide's inspector shortcut row omits two rooms |
| CX2-S4 | P3 | A missing blank line puts subtitle times into a caption |

- **CX2-S1** (traced). `ProjectLibrary.swift:108` names projects with an identifier, and `ProjectTrash.swift` moves that file unchanged. The confirmation says to choose Put Back in the Trash (`TrashPrompts.swift`), but the customer sees only `<identifier>.json` and its `.previous` file, not "Birthday". With two projects there, they must guess. **Fix:** add a "Put Back" action in Projects, or show the file name to look for. Do not rename the file in the Trash, which would break Put Back. **Test:** trash two projects and identify and restore one from what the app shows.
- **CX2-S2** (traced, backup folder executed). A failed Wire import can leave a hidden `.WireShadows-Import-…` folder in `Application Support/Shadowstudio` with a full private copy (`MigrationCoordinator.swift:240`). Terminal backups leave `ShadowStudio-Wire-…` folders in the home folder, with the preferences of every room. The removal section lists neither. **Fix:** say to remove the whole `Shadowstudio` folder once its contents are saved, and name the backup folders. **Test:** require both in the removal section.
- **CX2-S3** (read). `docs/Guide.md:139` lists Edit, Import and Wire. Voice and Stream use the same shortcut. **Fix:** add them. **Test:** compare the row with the declared shortcuts.
- **CX2-S4** (executed; the old parser does the same). When a cue follows without a blank line, the next number, times and words become text in the first caption, with no warning. **Fix:** treat a time line as the start of a new cue, or refuse the file and name the block. **Test:** two cues without a blank line.

### What I ran

Selected Swift tests for the assigned defects, the Python report and restore tests, the guide and document tests, my own inputs against the merged and earlier subtitle parsers, the merged timecode parser, and the recovery commands on synthetic libraries. The full Swift results came from the shared run. I did not click through the running app.

### What closes the gap to 95

Fix SS-023 (2 points) and CX2-S1 (2 points). Together they reach 95. CX2-S2 and CX2-S3 are text changes worth 1 point each.

## Round 3

**Score: 95 / 100 (Round 1: 78, Round 2: 91). Recommendation: ready from Support's side, with three small defects to fix next.** Checked at e4dfff0 against 41acb81. Giving the app to anyone else still waits for the owner's decision on the x264, x265 and FFmpeg licences. That decision is not part of this score.

| # | Criterion | Weight | Round 1 | Round 2 | Round 3 | Why |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| 1 | First run | 15 | 12 | 13 | 13 | Unchanged. |
| 2 | Labels keep their promise | 20 | 15 | 20 | 20 | No regression found. |
| 3 | Error messages | 15 | 13 | 14 | 13 | A backup with no library now says so (+1). Two older messages point to a step the customer cannot take or find (−2). |
| 4 | Undo, confirmation, recovery | 20 | 17 | 18 | 20 | Projects carry their names in the Trash. |
| 5 | Help matches the app | 10 | 9 | 9 | 10 | The inspector row lists every room that has one. |
| 6 | Support path, diagnostics, uninstall | 10 | 6 | 7 | 9 | The reopened address leak is fixed, and removal names the private leftovers. One narrow path remains. |
| 7 | Control over data | 10 | 6 | 10 | 10 | No regression found. |
| | **Total** | **100** | **78** | **91** | **95** | |

### Remaining deductions

- **Criterion 1, 2 points:** streaming, downloads and speech setup still need Terminal or a tool the customer installs.
- **Criterion 3, 2 points:** CX3-S1 (1) and CX3-S2 (1).
- **Criterion 6, 1 point:** CX3-S3.

### Results

SS-016 (beyond report privacy), SS-023, SS-080, SS-081, SS-082, SS-083 and R2-4 are verified. Nothing is reopened. The new messages in Edit, Voice and Stream, and the new restore and backup messages in Import and Wire, say what happened and give a step the customer can take.

### New defects

| ID | Severity | Defect |
| --- | --- | --- |
| CX3-S1 | P3 | After an incomplete erase, Import says to choose Erase Removed Items again, but the command is off |
| CX3-S2 | P3 | Wire's "Library unavailable" page names recovery instructions but offers no way to open them |
| CX3-S3 | P3 | An address typed with a name or password and without `https://` keeps its path in Import's support report |

- **CX3-S1** (engine executed, app traced). The rows are deleted before the clean-up that can fail. The list is then empty, which turns the only command off (`Commands.swift:108-109`). The customer has been told that traces may remain. Removing another item and erasing again works. **Fix:** keep the command on until an erase completes.
- **CX3-S2** (traced). The page offers only Quit (`LaunchView.swift`), and Wire's Settings is empty in this state. Only Help, Wire Help, Backups leads there. **Fix:** add the existing Backup Instructions button.
- **CX3-S3** (engine executed, app traced). Import refuses such an address and logs it without the name, password or query, but with its path. The report recognizes only addresses that have `https://`. **Fix:** keep `https://` in that message (`bridge.py:181`).

CX3-S1 and CX3-S2 are older than this round. I missed them in Rounds 1 and 2.

### What I ran

53 selected Swift tests, 44 Python tests and 21 guide and document tests, all passing. My own address, subtitle and erase inputs. The printed Wire commands with the packaged app's files, on made-up homes with a good, a missing and a newer library. The full test results came from the shared run. I did not click through the running app, use Finder's Put Back or drive a save panel.

### What would raise the score

The three defects are worth 1 point each. The other 2 points need setup without Terminal.

## Round 4

**Score: 97 / 100 (Round 1: 78, Round 2: 91, Round 3: 95). Recommendation: ready from Support's side.** One small message is still wrong. Checked at 0ac90d2 against e4dfff0. Giving the app to anyone else still waits for the owner's decision on the x264, x265 and FFmpeg licences. No points are held for that decision, or for the GitHub run that was still queued.

| # | Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Why |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| 1 | First run | 15 | 12 | 13 | 13 | 13 | Unchanged. |
| 2 | Labels keep their promise | 20 | 15 | 20 | 20 | 20 | Pause Queue now stays paused, and the button then says Resume Queue. |
| 3 | Error messages | 15 | 13 | 14 | 13 | 14 | The erase message and Wire's unavailable page now lead somewhere (+2). An older crash message makes a false promise (−1). |
| 4 | Undo, confirmation, recovery | 20 | 17 | 18 | 20 | 20 | A library that turns out to be damaged offers a restore at once. |
| 5 | Help matches the app | 10 | 9 | 9 | 10 | 10 | Wire's guide sends people to Import. |
| 6 | Support path, diagnostics, uninstall | 10 | 6 | 7 | 9 | 10 | Typed addresses no longer keep their path in the report. |
| 7 | Control over data | 10 | 6 | 10 | 10 | 10 | An unfinished erase can be finished, also after a restart. |
| | **Total** | **100** | **78** | **91** | **95** | **97** | |

### Remaining deductions

- **Criterion 1, 2 points:** streaming, downloads and speech setup still need Terminal or a tool the customer installs.
- **Criterion 3, 1 point:** CX4-S1.

### Results

| ID | Result | Evidence |
| --- | --- | --- |
| SS-086 (CX3-S1) | VERIFIED | Repeated my Round 3 case in the engine, with a reopened library, and ran the app test. |
| SS-087 (CX3-S2) | VERIFIED | The page test. The packaged app contains the guide. |
| SS-088 (CX3-S3) | VERIFIED | 18 typed address forms through the app's message and the report. This is the same fault as SS-023, reported twice. |
| SS-094 | VERIFIED | The name test, and a search of the packaged guides. |
| SS-108 | VERIFIED | Both name tests, and a trace of the backup window. |

The new messages for a damaged library, a failed backup, a paused queue and a skipped link say what happened. They give the next step where there is one.

### New defect

**CX4-S1 (P3): After a crash, Import promises to retry downloads, but cancels them.** `AppModel.swift:357` says "Running downloads were interrupted and will be retried from where they stopped." I killed the engine during a download, started it again and ran the queue. The item was Cancelled, and the test server got no new request. Nothing in the app retries it until the customer chooses Retry. If the queue was paused, the item waits until they resume. No work is lost. This is older than the review, and I missed it in Rounds 1 to 3. **Fix:** say that the download stopped and that Retry continues it. **Test:** compare the message with the item's state after a restart.

### What I did not check

- The running app by hand, Wire's unavailable page and the paused queue on screen, and the save panel.
- A real full disk, a real damaged disk and a real Agent News Bot library.
- The online pages. The security page that Help now opens is not on the `main` branch yet, so that link needs this branch to be merged first.
- The queued GitHub run.

### What would raise the score

CX4-S1 is worth 1 point. The other 2 points need setup without Terminal.

## Last check

Read at `e2528bff`. Reading only: no build, test or app run by me.

**Final score: 98/100 (97 in Round 4, 97.5 at e08f952). No P0, P1 or P2, and no regression found. Recommendation: ready from Support's side.** Giving the app to others still waits for the licence decision. I hold no points for that.

| Item | Verdict | Evidence |
| --- | --- | --- |
| CX5-S1, Known issues in the Guide | **Closed by reading** | Tells the two reports apart, names the right place for Import's own report, and says that a sign-in name and password can stay |
| CX5-S2, save panel and Settings footer | **Closed by reading** | Both say "it recognizes" and ask the person to read the report. No copy of the old promises is left in the sources or tests |
| Short microphone gaps, now in Known issues | **Agrees with the record (O-20)** | Clear, and gives a next step |
| CX4-S1, crash message (SS-121, 0d91fb9) | **Closed by reading** | It says to select the item in Queue and choose Retry. Retry is available for a cancelled item |

### Score

| Criterion | Weight | Round 4 | Now | Deduction |
| --- | ---: | ---: | ---: | --- |
| First run | 15 | 13 | 13 | 2: streaming, downloads and speech setup need Terminal or a tool the customer installs |
| Labels keep their promise | 20 | 20 | 20 | |
| Error messages | 15 | 14 | 15 | |
| Undo, confirmation, recovery | 20 | 20 | 20 | |
| Help matches the app | 10 | 10 | 10 | |
| Support path, diagnostics, uninstall | 10 | 10 | 10 | |
| Control over data | 10 | 10 | 10 | |
| **Total** | **100** | **97** | **98** | |

**For the records:** file 19 (condition 5) should no longer say "Not done yet". Files 19 and 20 say, for O-55, that the person sees the report before saving it. That is true, because O-55 concerns Import's own report. Naming that report there would make it clear. The app-wide report is not shown before it is saved. This corrects my last message, which called file 20 inaccurate.

**Not checked:** test results for this commit, and the save panel, Settings footer and Guide on screen.

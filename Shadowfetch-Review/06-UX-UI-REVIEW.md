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

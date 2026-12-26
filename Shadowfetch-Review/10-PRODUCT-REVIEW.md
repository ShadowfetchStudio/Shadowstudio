# Shadow Studio · 25 December 2026 · Product · Charlotte Bennett

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

# Charlotte Bennett • Shadow Studio • Product round 2

**94/100, up from 86. VERIFICATION INCOMPLETE.** Same five equally weighted criteria. Value and positioning 19 unchanged. First success 18 (+2) for explicit manual setup and recovery. Repeat use 19 (+1) for verified room shortcuts and return to Edit. Discoverability 19 (+2) for actionable empty states and tool guidance. Trust and upgrades 19 (+3) for consistency across the action, guide and failed-open fallback. No new product defect confirmed.

**SS-PROD-01 verified for action, fallback and documentation.** InspectorSidebar.swift:669–735 now labels the browser action, explains Browse and recheck and handles stale custom paths. StreamViewModel.swift:1319–1329 reports failure to open the site. README.md:75 and docs/Guide.md:9–12,22–23,186 specify manual installation and distinguish Import’s ffprobe requirement. Independently reran the named setup documentation test, 1/1 passed (scratch/board25/product/doc-test.log). Reviewed ss-sre-ui-final:4–11 and SettingsDiscoveryTests.swift:29–51 covering stubbed browser success and failure, no installer start and executable detection after a permission change. No external install attempted.

**Challenge to UX 05.** The old selection instructions were impossible on empty lists. Removing those instructions resolves the contradiction, but cannot establish faster first success. In ss/cs/probe.bbmTKu, Wire-light-compact preserves Refresh and Search Library while the other panes explain their purpose. Import-dark-compact still repeats the same valid paste/inspect instruction. Avoid treating repetition as blocking without evidence. InspectorView.swift:11–20,36–40 now checks visible results. Import-welcome shows both tools ready and Stream-light-compact shows Sources. Neither proves the missing-tool Output layout. Inspect that branch on a narrow screen before declaring visual closure.

**Remaining evidence.** ss-probe:80–86 and final lines establish compact navigation, six shortcuts and a 119 ms median return to Edit in this run. Verify real first-run manual setup, FFmpeg alone, local rehearsal, sample-to-export playback and return after upgrade. No live publishing or retention measurement.

## Independent intake

# Charlotte Bennett • Chief Product Officer • Shadow Studio 6d3c8c94

1. **Executive summary.** Creators can practice with a sample, then send selected assets to a single timeline without organizing intermediary files by hand. Missing media tools expose a misleading installation path before a first recording.
2. **Initial product score 86/100.** Fixed criteria for both rounds, each worth 20. Value and positioning 19 (one editing destination), first success 16 (sample is prominent, recording setup misdirects), repeat use 18 (room state and project targeting), discoverability 17 (named transfers, unclear tool acquisition), trust and upgrade clarity 16 (preview caveats and separate live controls, inaccurate setup promise). Board judgment only. No timing inferred.
3. **Areas inspected.** Edit entry, import, capture, voice, headlines, transfer, broadcast preparation, setup dependencies and preview upgrades. No purchase, subscription or restoration flow identified in app sources. No assumed future pricing.
4. **Evidence.** docs/Guide.md:3–46,58–75 and Sources/ClipShadows/ViewerPane.swift:103–123 show local practice and optional dependencies. Sources/Shadowstudio/Workspace.swift:13–36,100–137,154–209 names each transfer, protects active voice recording and checks the destination. Inspected older synthetic probe renders empty, edit, Import-welcome and Stream-light-compact under scratch/crucible-r32/shadowstudio/probe/probe.8N5RIc. Sample, populated timeline, installed-tool guidance and offline Slate are visible. The probe does not establish current missing-tool behavior.
5. **Confirmed deficiency SS-PROD-01 • P2 • setup.** On a Mac without FFmpeg or a custom path, follow docs/Guide.md:9,184 and README.md:75 to Stream → Output → Install FFmpeg…. Expected advertised installation into Studio’s tools folder. The button requests an external download page and sets a manual-install banner. No install or progress can begin from that action. This leaves recording and streaming unavailable until manual setup. Sources/StreamShadows/UI/Components/InspectorSidebar.swift:684–702 invokes Sources/StreamShadows/ViewModels/StreamViewModel.swift:1319–1324. Its separate installer at 1282–1311 has no caller in Sources (searched installFFmpeg and FFmpegDownloadSpec construction). Source trace, no browser launched.
6. **Concerns.** Confirm how a user with FFmpeg alone discovers Import also needs ffprobe. Measure abandonment during optional Terminal-based Voice setup. No observed customer failure rate.
7. **Correction.** Name the action “Open FFmpeg Downloads…” and explain the external step, Browse and recheck. Align both guide passages and README. Keep manual paths available. A managed download is a separate product decision.
8. **Required tests.** With an isolated locator and stub URL opener, check absent, open-failed, executable-only and complete tool states. Verify wording, detection and local rehearsal. Time sample creation, selected captures, caption and voice transfers, export and reopen for new and returning users. Count app switches and check playback. Never broadcast.
9. **Coverage and unknowns.** Source, guide and four prior renders. No exact-build GUI interaction, actual installation, hardware inputs, export playback, migration, retention or competitor comparison measured by this reviewer.
10. **Initial recommendation.** VERIFICATION INCOMPLETE. Open P2 and score below 95 preclude approval.

---

## Earlier board record

# Product review · Shadow Studio

Reviewer 09, Charlotte Bennett, Chief Product Officer. Round 1, independent review of baseline 7e8ded5 (0.1.0 build 24, app code b14c0a5).

## 1. Executive summary

**Initial score: 70/100. Recommendation: do not release yet.**

The first minute is good. The app opens in Edit with a sample one click away, and playing it needs no account, download or FFmpeg. The rooms connect: a capture, download, voice clip or stream recording can go straight to the open timeline. That hand-off is the reason to choose this over separate tools.

The product still carries the remains of six separate apps. The most serious case is backup. Studio's own Wire settings send people to instructions that copy a different app's library. A customer who also has that app receives a "verified" backup that does not contain their Studio research.

**Why choose it?** One free, open source, local-first Mac app takes media from capture to edit without file juggling.
**Why keep using it?** Projects stay open across rooms, and recordings and drafts have recovery paths.
**Why recommend it?** Not yet. Backup instructions must be right, and setup costs must be stated before a customer meets them.

Pricing: not applicable. The app is free under the MIT licence. There is no purchase or subscription to assess.

## 2. Scoring criteria (locked) and initial score

| Criterion | Weight | Score | Reason |
|---|---:|---:|---|
| Value and differentiation | 20 | 14 | The room-to-timeline hand-off is useful. Wire's breadth dilutes the pitch |
| Truthful claims and trust | 20 | 13 | Limits are disclosed candidly. S1 gives false backup confidence |
| Time to first successful outcome | 20 | 15 | The sample is excellent. Import, Voice and Stream need outside tools |
| Completeness of the core job | 15 | 12 | Capture, import, edit and export are all present. Migration detection fails |
| Discoverability and simplicity | 10 | 7 | Clear rail and empty states. Old names and a wrong shortcut confuse |
| Updates, support and retention | 15 | 9 | Help, releases and issue links exist. Wire recovery instructions fail |
| **Total** | **100** | **70** | |

No criterion depends on a check removed by the owner's scope change, so no weight moved.

## 3. Areas inspected

README, Guide, changelog, all six rooms' entry points, the sample project, Import onboarding, voice engine setup, Wire library paths, backup, migration, guide and recovery documents, menus, support links, default names and seven baseline renders.

## 4. Evidence collected

- Compiled the shipped Wire `Paths.swift` in a small harness. It printed the library as `Shadowstudio/Wire` and the older library as `Shadowstudio/AgentNewsBot`.
- Ran only the profile assignment from the shipped recovery guide in a disposable home containing both libraries. It selected `WireShadows`, not `Shadowstudio/Wire`. I did not run the backup commands.
- Searched for 21 documented interface labels. All exist in source.
- Checked relative links in README, Guide and changelog. None were missing.
- Viewed the empty Edit, populated Edit, Capture, Import welcome, Wire, Voice and Stream renders.
- Read the baseline results. The build, package and probe exited 0. The listed test bundles passed, with one test skipped. Release launches took 0.156 to 0.165 seconds over five runs. The app is 616 MB. I did not run the suite.

**Steps to a first outcome**, counted from the documentation and source:

| Outcome | Customer actions | Outside prerequisites |
|---|---|---|
| Install a preview | Verify checksum, quit old copy, move app, open | A preview supplied by the developer |
| Play an edit | Try a Sample, press Space | None |
| Import a video | Paste, Inspect or Quick Download | FFmpeg and ffprobe. Deno or Node for some sites |
| Generate speech | Copy command, run in Terminal, Check Again, supply a voice, generate | uv and a download of up to about 5 GB |
| Prepare a stream | Choose source, destination and output, then rehearse | FFmpeg with `setts` and `noise` filters |
| Back up Wire research | Open backup, choose folder, confirm | Python 3.10 or later |

## 5. Confirmed deficiencies

| ID | Severity | Category | Summary |
|---|---|---|---|
| CPO-S1 | P1 | Trust, data protection | Shipped backup and maintenance instructions target another app and its library |
| CPO-S2 | P2 | Migration | Studio looks in the wrong folder for an Agent News Bot library |
| CPO-S3 | P2 | Completeness | In-app Wire backup and import need a separate Python installation |
| CPO-S4 | P3 | Expectations | The setup guide leaves out the size and tools needed by three features |
| CPO-S5 | P3 | Consistency | Old product names appear in customer messages, files and folders |
| CPO-S6 | P3 | Voice setup | The bundled setup script defaults to the old app's folder and names that app |
| CPO-S7 | P3 | Discoverability | Wire's guide advertises a Help shortcut that is absent in Wire |

### CPO-S1 · P1 · Backup instructions target the wrong library

- **Files:** `Resources/APPLICATION_RECOVERY.md:7,35,43-44`, `Resources/RESEARCH_RECOVERY.md:19-20`, `Resources/HISTORY_RETENTION.md:27-28`. Opened from `Sources/WireShadows/SettingsView.swift:160-164` and `GuideView.swift:109`. The real location is `Sources/WireShadows/Paths.swift:19-20`.
- **Evidence:** The guides hard-code the WireShadows app and library. Studio stores research in `Shadowstudio/Wire`. Settings tells customers to follow these instructions to include settings and exports.
- **Repro:** Open Wire settings, choose Backup Instructions and compare the commands with the library path shown directly above the button.
- **Expected:** The commands back up the library the customer is using.
- **Actual:** Without the standalone app, the helper path does not exist. With it, the commands select the standalone library.
- **Impact:** The customer has no complete backup, or trusts a verified copy of the wrong data. The retention guide directs maintenance at the wrong library too.
- **Root cause:** Standalone documents were bundled without changing the app path, library or preferences domain.
- **Smallest complete correction:** Use Studio's app path, library and domain in all three documents, including the comparison table. Keep standalone WireShadows as a clearly labelled alternative.
- **Regression test:** Extract each documented profile, domain and helper path and compare it with the app's actual values.

### CPO-S2 · P2 · Agent News Bot library is never detected

- **Files:** `Sources/WireShadows/Paths.swift:23-25`, used by `LaunchView.swift:29` and `BackupView.swift:106`.
- **Evidence:** The path is built beside the Wire folder. Since Wire moved one level deeper, this resolves to `Shadowstudio/AgentNewsBot`. The shipped guide places the older library directly in Application Support.
- **Repro:** Compile `Paths.swift` and print `legacyProfile`.
- **Expected:** `Application Support/AgentNewsBot`.
- **Actual:** `Application Support/Shadowstudio/AgentNewsBot`.
- **Impact:** Returning customers are not offered their older library. Importing a backup made another way remains a workaround.
- **Root cause:** A relative path was kept after the library moved.
- **Smallest complete correction:** Resolve the older folder directly from Application Support, while retaining the test override.
- **Regression test:** Check the default and overridden paths. No current test names `legacyProfile`.

### CPO-S3 · P2 · Backup depends on software the customer may not have

- **Files:** `Sources/WireShadows/MigrationCoordinator.swift:69-72,152-161`.
- **Evidence:** The app tries two package-manager locations and the system Python, then requires 3.10. The system Python on the review Mac is 3.9.6.
- **Repro:** Use a Mac with no Python 3.10 or later at those locations, then back up or import research. I traced this path and did not run it in the app.
- **Expected:** An in-app data protection command works after installation.
- **Actual:** It stops with a message asking for Python 3.10.
- **Impact:** Data protection is unavailable until the customer installs a developer tool. The backup screen discloses the need, but README and Guide do not list it as a customer prerequisite.
- **Root cause:** Studio ships a private Python-based import helper, but Wire recovery uses an external interpreter.
- **Smallest complete correction:** Ship a supported interpreter or helper for recovery, or perform the backup natively. Until then, state the requirement in setup and link to an installer.
- **Regression test:** Back up and restore a fixture with no external Python available.

### CPO-S4 · P3 · Setup guide understates prerequisites

- **Files:** `docs/Guide.md:5-14`. Details appear only in `Sources/VoiceShadows/StudioSettings.swift:173-201` and `Sources/VideoShadowsUI/SettingsView.swift:234,254`.
- **Evidence:** The guide says Voice needs "a separate model setup". It omits uv, Terminal and the download of up to about 5 GB. It also omits the JavaScript tool some import sites need, and Python for Wire recovery.
- **Repro:** Read "Set up a preview", then open those settings.
- **Expected:** Customers know the cost before choosing a feature.
- **Actual:** They discover it inside each room.
- **Impact:** Unexpected downloads and abandoned setup.
- **Root cause:** Setup documentation covers FFmpeg only.
- **Smallest complete correction:** Add a short table of features, tools and download sizes.
- **Regression test:** A documentation check for every external tool named in settings.

### CPO-S5 · P3 · Old product names remain visible

- **Files:** `Sources/VideoShadowsUI/SettingsView.swift:338,343,350,357,368`, `VideoShadowsUI/AppModel.swift:288`, `VideoShadowsCore/Models.swift:71`, `WireShadows/ContentView.swift:174`, `WireShadows/GuideView.swift:138`, `ClipShadows/ProjectPackage.swift:20,56`.
- **Evidence:** Messages refer to a VideoShadows backup, a VideoShadows engine and the WireShadows guide. The Import render shows downloads going to a VideoShadows folder.
- **Repro:** Open Import and read the save location, or hover over Wire's Guide button.
- **Expected:** Shadow Studio and its room names.
- **Actual:** Names of products the customer may never have installed.
- **Impact:** Errors and backups are harder to understand, and the product feels assembled.
- **Root cause:** Text was carried over from the standalone apps.
- **Smallest complete correction:** Change customer text and new default names. Keep existing folders, identifiers and file formats readable.
- **Regression test:** Scan customer strings for the six old names, with an allowlist for migration text.

### CPO-S6 · P3 · Voice setup script names the wrong app and folder

- **Files:** `Resources/runtime/setup.sh:10-13,121`.
- **Evidence:** Its comment says the default is where the app looks. The default is the VoiceShadows folder, while Studio looks in `Shadowstudio/Voice/Runtime`. Its last line says "Return to VoiceShadows".
- **Repro:** Read the bundled script's default and closing message. I did not run the download.
- **Expected:** Studio's folder and name.
- **Actual:** The command copied from the app passes the correct folder, but a direct run does not. Both end with the wrong app name.
- **Impact:** A direct run can put up to about 5 GB where Studio will not find it.
- **Root cause:** The script was not updated for the combined app.
- **Smallest complete correction:** Change the default and the closing message.
- **Regression test:** Compare the script's bundled default with the app's runtime location.

### CPO-S7 · P3 · Wire's Help shortcut does nothing

- **Files:** `Sources/WireShadows/GuideView.swift:98`, `Sources/ClipShadows/EditorCommands.swift:132`, `Sources/Shadowstudio/Workspace.swift:338-342`.
- **Evidence:** Wire's shortcut list includes Help, Command-slash. The only binding belongs to Edit, and Studio attaches those commands only while Edit is selected.
- **Repro:** Complete code trace. I did not press the shortcut in a running app.
- **Expected:** The shortcut opens help in Wire.
- **Actual:** Wire provides no command for it.
- **Impact:** Customers seeking help follow an instruction that fails.
- **Root cause:** The standalone command was removed without updating the guide.
- **Smallest complete correction:** Bind it to the Wire guide, or remove the row.
- **Regression test:** Check every listed Wire shortcut against its active commands.

## 6. Concerns needing verification

- Help, release notes, releases and issue links open the project's online pages. I did not check that they are reachable by a customer. If they are not, Studio has no working support route.
- Online help follows the main branch, so it may describe a different build from the one installed.
- Wire's guide also lists Command-N for reopening Studio. I could not establish whether the system supplies it.
- The populated Edit render shows a black preview. The probe says video surfaces can be missing from saved views, so this is not reported as a defect.

## 7. Preferences and P4 enhancements

These change the product and are not defects.

1. Lead the README with the capture, edit and share workflow. Move test history and build notes elsewhere.
2. Provide a guided installation for FFmpeg and the voice engine.
3. Decide how much of Wire belongs in a creator's studio. News research supports a script. Markets, agent handoffs and social drafts weaken the focus.
4. Add an optional update check once public builds exist.
5. Publish a notarized build. README already states that none is offered, so this is a documented limit.
6. Bundle a short offline guide that matches the installed version.

## 8. Required tests

- Documented recovery paths compared with Studio's real library, domain and app location.
- Agent News Bot detection with a fixture in the original location.
- Wire backup and restore without an external Python.
- Old-name scan and Wire shortcut check.
- Voice setup default location, without downloading the engine.

## 9. Unverified areas

- No installed app was launched, and elapsed time to a first outcome was not measured.
- Compact and light renders were not assessed here. They belong mainly to the design reviews.
- Import from real sites and the voice engine download were not run.
- Remote help and release pages were not opened.
- Out of scope: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review by a person, and first-time human users.

## 10. Initial release recommendation

**Reject for release at 70/100.** Correct S1 first, then S2 and S3. The remaining items are small text and documentation changes. The product direction is sound, and the P4 ideas do not block release.

## Round 2

Merged branch at 41acb81, same criteria and weights.

**Score: 93/100 (Round 1: 70). Recommendation: do not release yet.** The work a customer sees is much better. Two things stand in the way: the score is two points short, and the README itself says not to give the app to anyone until a licence review is finished.

| Criterion | Weight | Round 1 | Round 2 | Why it changed |
|---|---:|---:|---:|---|
| Value and differentiation | 20 | 14 | 19 | Round 1 held back points for Wire's breadth. That is a preference, so I removed it |
| Truthful claims and trust | 20 | 13 | 19 | Recovery guides target Studio. Privacy covers all six rooms |
| Time to first successful outcome | 20 | 15 | 18 | Tools, sizes and Voice steps are stated before they are needed |
| Completeness of the core job | 15 | 12 | 14 | Older libraries are found. Wire backup uses the built-in helper |
| Discoverability and simplicity | 10 | 7 | 10 | Open Stream, one-step Capture settings, working Wire Help |
| Updates, support and retention | 15 | 9 | 13 | One support report, private security route, removal steps |
| **Total** | **100** | **70** | **93** | |

### Remaining deductions

| Points | Criterion | Reason |
|---:|---|---|
| 1 | Value | README describes the product only at line 29, after maintenance notes (CPO-S8) |
| 1 | Truthful claims | New recordings still carry an old product name (rest of SS-048) |
| 2 | Time to first outcome | Import and Stream need FFmpeg installed separately. Voice generation needs uv and Terminal. This is documented |
| 1 | Completeness | Some export failures still give no next step (SS-061, reopened) |
| 2 | Updates and support | The licence review for bundled x264 and x265 is open, so there is no build a customer may receive |

### The five core jobs, walked again

I used the merged code, documents, tests and renders. I did not operate a running app.

1. **Capture to Edit:** Add to Edit is beside the file. The permission and recovery notes are darker in light mode.
2. **Import a video:** the FFmpeg check is on the first screen. Downloads now go to a Shadow Studio folder.
3. **Record or generate voice:** recording needs nothing extra. The guide gives five setup steps for generation and the size first.
4. **Edit and export:** Try a Sample still needs no setup. Projects can be moved to the Trash. The export message gap remains.
5. **Prepare a stream:** Edit's button no longer says Go Live. Stream still says Set Up Stream until it is ready.

### New claims checked

- **README, guide, privacy and security documents:** button names, folders, Keychain names, the background queue file, download sizes, shortcuts and room contacts match the source. Relative links open.
- **Changelog:** each line matches merged code or a passing test. "Edit opens faster" rests on the engineer's measurements, which I did not repeat.
- **Support report:** its tests confirm that all rooms are covered and private text is hidden.
- **Not confirmed:** whether GitHub accepts private security reports for this project. The policy gives an alternative.
- The recorded full run had one failing document test. The next commit corrected the guide, and that test now passes.

### New defects

| ID | Severity | Location | Defect |
|---|---|---|---|
| CPO-S8 | P3 | `README.md:1-29` | A newcomer reads about ten maintenance notes before learning what the app does |

**Evidence:** the first description, "Shadow Studio combines six native tools", is on line 29. **Expected:** purpose, audience and first step at the top. **Impact:** a potential customer cannot quickly tell why to choose it. **Correction:** move that paragraph and the room table directly under the title. Keep the notes lower down. **Test:** require the description before the first feature note.

SS-061 is reopened. SS-048 is incomplete: `LocalRecorder.swift:205` names new recordings `StreamShadows_…`. Existing files must remain recognised if this changes.

### What closes the gap

Fixing SS-061, the recording name and the README opening adds three points and reaches 96. The licence review remains a release gate at any score, because the README tells the owner not to distribute the app until it is done.

## Round 3

Version e4dfff0, same criteria and weights.

**Score: 94/100 with the licence decision open, 96 once it is settled.** My three corrections hold. I also found two defects that I missed earlier. **Recommendation: fix CPO-S9 before release, and do not give the app to anyone until the licence decision is made.**

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Why it changed |
|---|---:|---:|---:|---:|---|
| Value and differentiation | 20 | 14 | 19 | 20 | The README opens with what the app does |
| Truthful claims and trust | 20 | 13 | 19 | 19 | The recording name is fixed (+1). Wire's guide names the wrong app (−1) |
| Time to first successful outcome | 20 | 15 | 18 | 18 | Unchanged |
| Completeness of the core job | 15 | 12 | 14 | 14 | Export errors give a next step (+1). Pause Queue does not hold (−1) |
| Discoverability and simplicity | 10 | 7 | 10 | 10 | Unchanged |
| Updates, support and retention | 15 | 9 | 13 | 13 | The licence decision is still open |
| **Total** | **100** | **70** | **93** | **94** | |

### Remaining deductions

| Points | Criterion | Reason |
|---:|---|---|
| 1 | Truthful claims | Wire's guide and research export send customers to VideoBot (CPO-S10) |
| 2 | Time to first outcome | Import and Stream need FFmpeg installed separately. Voice generation needs uv and Terminal. This is documented |
| 1 | Completeness | Pause Queue does not stay paused (CPO-S9) |
| 2 | Updates and support | The owner's decision on the x264, x265 and FFmpeg licences is open |

### Score with and without the licence decision

| | Now | After CPO-S9 and CPO-S10 are fixed |
|---|---:|---:|
| Decision open | 94 | 96 |
| Decision settled | 96 | 98 |

The decision belongs to the owner and a qualified reviewer. It is not an engineering failure. While it is open, it blocks giving any build to anyone else. That includes a public download, a notarized release and updates for customers. It does not block development or use by the owner. The score cannot lift this block.

### Corrections checked

| ID | Result |
|---|---|
| SS-079 (CPO-S8) | Verified. The new test fails on the old README |
| SS-048 | Verified. Older replays are still recognised |
| SS-061 | Verified. A rare Trash error still has only an OK button. No points taken |
| SS-022, text | Verified. The CISO gives the formal result |

### New defects

| ID | Severity | Location | Defect |
|---|---|---|---|
| CPO-S9 | P2 | `Sources/VideoShadowsUI/AppModel.swift:711-718`; `Engine/videoshadows/background.py` | With default settings, Pause Queue cancels the current download and the next one starts within seconds |
| CPO-S10 | P3 | `Resources/RESEARCH_LIBRARY.md:39, 50`; `Sources/WireShadows/LibraryStore.swift:227` | Wire's guide and exported research tell customers to use VideoBot. Import does this job |

**CPO-S9 evidence:** I ran the real Import model and engine with three slow downloads from this Mac. After Pause Queue, the second item was downloading 1.9 seconds later. With **Start due items automatically** off, the queue stayed paused for the 20 seconds I watched. The background queue, run on a throwaway library with stubbed downloads, also started items left by a pause. **Correction:** remember the pause until the person presses Start Queue, in both places. **Test:** pause with two items waiting, then run the timer and one background pass. Nothing may start.

**CPO-S10 correction:** name Import in both texts, keep the stored field name, and add VideoBot to the name scan.

Both are older than this round's corrections. I should have found them earlier.

### The five core jobs

I used code, tests, documents and pictures of all six rooms. I ran Import's model but did not operate the app itself.

1. **Capture to Edit:** no change found.
2. **Import a video:** the first screen says whether FFmpeg is ready. Pausing a queue of several items fails (CPO-S9).
3. **Record or generate voice:** setup now checks each package against a recorded hash. A recovered take keeps its passage.
4. **Edit and export:** a failed export now says the project is unchanged and what to try.
5. **Prepare a stream:** new recordings carry the product's name. The Guide explains unreadable scenes.

### Documents against the app

The README, Guide, Privacy and recovery changes match the source, with one incomplete phrase. The privacy table says the background queue runs "scheduled downloads". It also starts waiting items that have no schedule. This belongs with CPO-S9.

## Round 4

Version 0ac90d2, compared with e4dfff0. Same criteria and weights. This is the final round.

**Score: 95/100 with the licence decision open, 97 once it is settled.** All six corrections assigned to me hold. I found one small older defect. **Recommendation: conditional. The product is good enough for its owner to use. Do not give it to anyone else until the licence decision is made.**

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Why it changed |
|---|---:|---:|---:|---:|---:|---|
| Value and differentiation | 20 | 14 | 19 | 20 | 20 | Unchanged |
| Truthful claims and trust | 20 | 13 | 19 | 19 | 20 | Wire now names Import, and the privacy table is complete (+1) |
| Time to first successful outcome | 20 | 15 | 18 | 18 | 18 | Unchanged |
| Completeness of the core job | 15 | 12 | 14 | 14 | 14 | Pause Queue holds (+1). Download Now can do nothing (−1) |
| Discoverability and simplicity | 10 | 7 | 10 | 10 | 10 | Unchanged |
| Updates, support and retention | 15 | 9 | 13 | 13 | 13 | The licence decision is still open |
| **Total** | **100** | **70** | **93** | **94** | **95** | |

### Remaining deductions

| Points | Criterion | Reason |
|---:|---|---|
| 2 | Time to first outcome | Import and Stream need FFmpeg installed separately. Voice generation needs uv and Terminal. This is documented |
| 1 | Completeness | Download Now does nothing for some items that offer it (CPO-S11) |
| 2 | Updates and support | The owner's decision on the x264, x265 and FFmpeg licences is open |

I hold no points for the GitHub run, whose result I do not have.

### Corrections checked

| ID | Result | What I checked |
|---|---|---|
| SS-093 (CPO-S9) | Verified | The five app tests passed in my run, with the real engine and slow local downloads. The pause survived a relaunch with automatic start on and off. Resume continued the stopped item. The background queue follows the same saved pause. I traced that part, and its tests are in the complete run, which passed |
| SS-094 (CPO-S10) | Verified | Wire's guide and a real export name Import. The packaged app has the new texts. The stored field name is kept |
| SS-048 | Verified | New downloads and clips go to folders named "Shadow Studio". Folders with both older names are still found. The name scans pass |
| SS-092 | Verified | The note matches the default for a new library. A restored library keeps its own choice |
| SS-100, customer's side | Verified | See below |
| SS-111, customer's side | Verified | The fault was real in the old code. The shipped app never used that path. Another copy now uses its own folder |

**Does the shipped app keep what it had?** Yes. I compared the old and new code for every room. The Edit, Capture, Import, Wire, Voice and Stream folders are the same. So are the settings name, Stream's three Keychain names, Wire's Keychain name and the place where an Agent News Bot library is found. The tests that pin the folders and Stream's names passed in my run. The packaged release has the exact identifier that these rules compare with. I did not open the installed app or real data.

### New defect

| ID | Severity | Location | Defect |
|---|---|---|---|
| CPO-S11 | P3 | `Sources/VideoShadowsUI/JobTables.swift:179-180`; `Sources/VideoShadowsUI/Commands.swift:87-88`; `Engine/videoshadows/storage.py`, `claim` | Download Now does nothing for a scheduled, failed or cancelled item |

**Evidence:** both commands are available for these items. They start the queue with the chosen item, but the engine takes only waiting items whose start time has passed. I ran the engine's queue on a throwaway library with a stand-in downloader. The scheduled, failed and cancelled items did not start. Each run still ended as "completed". A plain waiting item did start. **Impact:** someone who wants a scheduled item now sees no download and no reason. If notifications are on, the app can say "Downloads finished". **Way round:** use Retry for a failed or cancelled item, and turn off Start later for a scheduled one. **Correction:** when a person chooses items, put failed and cancelled ones back in the queue and ignore the start time. **Test:** choose one item of each kind and check that it starts. This is older than Round 3. No correction caused it.

### Documents against the app

- The Privacy table now says that the background queue starts waiting and scheduled downloads, and what a pause does. This matches the code. The packaged copy is identical.
- The README's warning about locally built apps, the test copy's identity and its folder names match the build script and the code.
- The Guide's removal steps still name the right folders, settings file and Keychain entries.
- **Not a defect today:** Help → Report a Security Problem opens the security page on the main branch. That page is not on main yet, so merge this branch before giving out a build.
- **Suggestion, no points:** the release notes do not say that a paused queue now stays paused, or that Stop Everything pauses it too.

### Not checked

- The running app, and pictures of the paused queue. The pictures in the complete run do not show that state.
- A real background task, real download sites and the installed app's data.
- The double file extension that QA noted in Round 3. QA has that item.
- Whether GitHub's private report form is turned on.

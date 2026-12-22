# Shadow Studio · Defect register

Baseline 7e8ded5 (application code b14c0a5, build 24). Merged from the eleven Round 1 reviews, the test matrix and all eleven cross-examinations. The Chief's Phase 3 rulings are applied. The records officer judged nothing new. Notes marked "Records check" report source lines or file names read to settle a conflict.

Updated after the correction phase. The corrections are on branch `review/board-1` at 41acb81. The full account is in `15-CORRECTION-LOG.md`, and the merged test run is in `16-REGRESSION-REPORT.md`.

**Totals:** 65 confirmed defects. P0: 0. P1: 5. P2: 27. P3: 32. P4: 1. None is disputed.

**Correction status:** 63 corrected, awaiting independent verification. For SS-025 this covers the notices only. 1 partly done (SS-062). 1 not done (SS-041). No defect has a final result yet.

**Changes since Round 1:** SS-006 moved from P2 to P1, because it was reproduced in a visible window. SS-064 and SS-065 are new P2 defects found in the correction phase. No ID was renumbered.

**Distribution gate:** SS-025. The app must not be given to anyone else until a qualified person settles the x264 and x265 licences. The notices are corrected. The licence decision is still open.

**How to read evidence.** *Executed*: someone ran product code, the packaged probe, a fixture or a system call. Fixtures are named as such. *Measured*: a number, or the contents of a built file, was read with a tool. *Traced*: the source was read and nothing was run.

**Verifiers.** The named verifier did not raise the defect and must not fix it.

**Coordinator ruling, SS-030:** P2. The text measures about 3.8:1, below the 4.5:1 limit both products use, and the stricter rating applies when reviewers disagree and the Chief did not rule.

## 1. Summary

| ID | Severity | Title | Source findings | Fix group | Status |
|---|---|---|---|---|---|
| SS-001 | P1 | Wire notifications can never be enabled or delivered | CARO-S1 | Wire | Corrected, awaiting independent verification |
| SS-002 | P1 | Backup and maintenance guides point at another app's library | CARO-S2, CPO-S1, SEC-S1 (part) | Documentation | Corrected, awaiting independent verification |
| SS-003 | P1 | Photo details can replace a story's headline and summary | QA-S1 | Wire | Corrected, awaiting independent verification |
| SS-004 | P1 | A restored Import backup cannot be used | SRE-S3, CX-S2 | Import | Corrected, awaiting independent verification |
| SS-005 | P2 | The live audio mixer never removes a backlog | PSE-S1; Performance cross-examination (slow clock) | Stream and StudioKit | Corrected, awaiting independent verification |
| SS-006 | P1 | On a light Mac, Wire stays dark with an unreadable inspector, and the probe passes | UX-S1, CARO-S4; A11Y concern 1, QA and CX concerns | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-007 | P2 | Wire and Voice overwrite each other's appearance setting | UX-S2, CARO-S3 | Wire | Corrected, awaiting independent verification |
| SS-008 | P2 | Menu shortcuts take text-editing keys while a caption is being typed | A11Y-S2, CX-S1 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-009 | P2 | Problem messages in orange are too faint in light mode | A11Y-S3 | Wire | Corrected, awaiting independent verification |
| SS-010 | P2 | Finished and failed jobs are not announced in four rooms | A11Y-S1 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-011 | P2 | Opening Edit freezes the app for about half a second | PERF-S1 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-012 | P2 | A Voice take is lost from the app if Studio stops mid-recording | SRE-S1 | Voice | Corrected, awaiting independent verification |
| SS-013 | P2 | Voice keeps no previous copy of its index | SRE-S2 | Voice | Corrected, awaiting independent verification |
| SS-014 | P2 | Edit projects and their copied media cannot be deleted | CX-S3 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-015 | P2 | "Go Live" opens a room in Edit and starts a broadcast in Stream | CX-S4, UX-S5; Product cross-examination | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-016 | P2 | No app-wide support report and no uninstall help | CX-S5; SRE documentation note | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-017 | P2 | Valid feed dates are rejected or read as the year 26 | QA-S2 | Wire | Corrected, awaiting independent verification |
| SS-018 | P2 | Ordinary subtitle files are refused or show markup | QA-S3 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-019 | P2 | Wire's parsing, notices and settings have almost no tests | QA-S7, CARO-S6 | Wire | Corrected, awaiting independent verification |
| SS-020 | P2 | An older Agent News Bot library is never found | CPO-S2 | Wire | Corrected, awaiting independent verification |
| SS-021 | P2 | Wire backup and import need a separate Python | CPO-S3 | Wire | Corrected, awaiting independent verification |
| SS-022 | P2 | The app states a false network boundary, and its privacy document covers one room | SEC-S1 | Documentation | Corrected, awaiting independent verification |
| SS-023 | P2 | Import support reports keep addresses and credentials they promise to remove | SEC-S2 | Import | Corrected, awaiting independent verification |
| SS-024 | P2 | Tested bundles are signed differently from shipped ones, and no committed check covers the result | CTO-S4, SEC-S3; CARO concern | Build and packaging | Corrected, awaiting independent verification |
| SS-025 | P2 | x264, x265 and FFmpeg ship without notices | CTO-S2 | Build and packaging | Notices corrected, awaiting independent verification. Licence decision open; the distribution gate stays |
| SS-026 | P2 | The release engine is built from another project's environment | CTO-S3; SEC-S7 (part) | Build and packaging | Corrected, awaiting independent verification |
| SS-027 | P2 | The Import engine has no Python tests here | CTO-S5 | Import | Corrected, awaiting independent verification |
| SS-028 | P2 | The test runner draws a different control style from the shipped app | Principal Engineer cross-examination (no ID) | Build and packaging | Corrected, awaiting independent verification |
| SS-029 | P2 | Opening a project package does not show Edit | CARO-S5 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-030 | P2 | Small secondary text in Capture is too faint | UX-S3 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-031 | P3 | The app is stamped with SDK 15.0 by accident | CTO-S1 | Build and packaging | Corrected, awaiting independent verification |
| SS-032 | P3 | Unreadable Stream scenes or profiles are silently replaced | SRE-S4, CTO-S6 (Stream part) | Stream and StudioKit | Corrected, awaiting independent verification |
| SS-033 | P3 | The Import engine writes to a library from a newer version | CTO-S6 (Import part); SRE concern | Import | Corrected, awaiting independent verification |
| SS-034 | P3 | Voice drops data written by a newer version | CTO-S6 (Voice part) | Voice | Corrected, awaiting independent verification |
| SS-035 | P3 | CI actions and FFmpeg are not pinned | CTO-S7; CISO enhancement | Build and packaging | Corrected, awaiting independent verification |
| SS-036 | P3 | Replacing a voice clip on an exFAT drive fails with the wrong advice | PSE-S2 | Voice | Corrected, awaiting independent verification |
| SS-037 | P3 | Import drops the HttpOnly flag from cookies | SEC-S4 | Import | Corrected, awaiting independent verification |
| SS-038 | P3 | Downloads send the full page address to the media host | SEC-S9 (was CISO concern 1) | Import | Corrected, awaiting independent verification |
| SS-039 | P3 | There is no private way to report a vulnerability | SEC-S5 | Documentation | Corrected, awaiting independent verification |
| SS-040 | P3 | Removed Import history cannot be erased | SEC-S6 | Import | Corrected, awaiting independent verification |
| SS-041 | P3 | Voice packages are installed without hash checks | SEC-S7 | Voice | Not done. It needs an approved download |
| SS-042 | P3 | Two links in the bundled privacy document are broken | SEC-S8 | Documentation | Corrected, awaiting independent verification |
| SS-043 | P3 | Go to Timecode rejects a comma decimal | QA-S4 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-044 | P3 | Dated file names use the region's calendar and digits | QA-S5 | Stream and StudioKit | Corrected, awaiting independent verification |
| SS-045 | P3 | Weather cuts off decimals and always uses American units | QA-S6 | Wire | Corrected, awaiting independent verification |
| SS-046 | P3 | Settings in Capture opens a window with one button | UX-S4, CX-S8 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-047 | P3 | The inspector shortcut differs between rooms | UX-S6 (inspector part) | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-048 | P3 | Old product names and versions appear to customers | UX-S7, CPO-S5, CX-S6; CTO cross-examination (part); CARO preference | Import | Corrected, awaiting independent verification |
| SS-049 | P3 | A 35 MB library ships that nothing uses | PERF-S2 | Build and packaging | Corrected, awaiting independent verification |
| SS-050 | P3 | Import does not prevent idle sleep during downloads | SRE-S5 | Import | Corrected, awaiting independent verification |
| SS-051 | P3 | Edit export allows idle sleep | QA cross-examination (no ID) | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-052 | P3 | Edit's stall check counts time asleep | QA cross-examination (no ID) | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-053 | P3 | ⌘⌫ does nothing in the capture preview | A11Y-S4 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-054 | P3 | The capture card closes before a VoiceOver user can reach it | A11Y-S5 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-055 | P3 | Moving a capture region does not speak its position | A11Y-S6 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-056 | P3 | Three Wire text colours are just below the contrast limit | A11Y concern 4 | Wire | Corrected, awaiting independent verification |
| SS-057 | P3 | The setup guide leaves out large downloads and tools | CPO-S4 | Documentation | Corrected, awaiting independent verification |
| SS-058 | P3 | The voice setup script uses the old app's folder and name | CPO-S6, CARO-S8 | Voice | Corrected, awaiting independent verification |
| SS-059 | P3 | Wire's Help shortcut does nothing | CPO-S7 | Wire | Corrected, awaiting independent verification |
| SS-060 | P3 | "Wire Help" opens an empty window before Wire is opened | CARO-S7 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-061 | P3 | Some Edit errors give no next step | CX-S7 | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-062 | P3 | The Import engine keeps unused Qt and Linux code | CTO cross-examination (no ID) | Import | Partly done, by design. The completed part awaits independent verification |
| SS-063 | P4 | The resampling test checks unused code | PSE-S3 | Stream and StudioKit | Corrected, awaiting independent verification |
| SS-064 | P2 | Edit timeline does not scroll back to the playhead at the app's design version | Correction phase (no reviewer ID) | Edit, Capture and shell | Corrected, awaiting independent verification |
| SS-065 | P2 | Import preview images are cut off at 4,000 characters | Correction phase (no reviewer ID) | Import | Corrected, awaiting independent verification |

## 2. Fix groups

Each group owns the listed files. No file has two owners.

| Group | Files it owns | Defects |
|---|---|---|
| Wire | `Sources/WireShadows/`, `Sources/WireFeedTransport/`, `Tests/WireShadowsTests/`, `Resources/*.py` | SS-001, SS-003, SS-007, SS-009, SS-017, SS-019, SS-020, SS-021, SS-045, SS-056, SS-059 |
| Voice | `Sources/VoiceShadows/`, `Resources/runtime/`, `Tests/VoiceShadowsTests/` | SS-012, SS-013, SS-034, SS-036, SS-041, SS-058 |
| Import | `Engine/videoshadows/`, `Engine/pyproject.toml`, new `Engine/tests/`, `Sources/VideoShadows/`, `Sources/VideoShadowsCore/`, `Sources/VideoShadowsUI/`, `Tests/VideoShadowsCoreTests/`, `Tests/VideoShadowsUITests/` | SS-004, SS-023, SS-027, SS-033, SS-037, SS-038, SS-040, SS-048, SS-050, SS-062, SS-065 |
| Edit, Capture and shell | `Sources/ClipShadows/`, `Sources/SnapShadows/`, `Sources/Shadowstudio/`, `Tests/ClipShadowsTests/` except `ReleaseTests.swift`, `Tests/SnapShadowsTests/`, `Tests/ShadowstudioTests/` | SS-006, SS-008, SS-010, SS-011, SS-014, SS-015, SS-016, SS-018, SS-029, SS-030, SS-043, SS-046, SS-047, SS-051, SS-052, SS-053, SS-054, SS-055, SS-060, SS-061, SS-064 |
| Stream and StudioKit | `Sources/StreamShadows/`, `Sources/StudioKit/`, `Tests/StreamShadowsTests/`, `Tests/StudioKitTests/` | SS-005, SS-032, SS-044, SS-063 |
| Build and packaging | `scripts/`, `.github/workflows/`, `Package.swift`, `Info.plist`, `Resources/Shadowstudio.entitlements`, `Licenses/`, `Engine/packaging/`, `Engine/third_party.py`, `Engine/requirements-lock.txt`, `Tests/ClipShadowsTests/ReleaseTests.swift` | SS-024, SS-025, SS-026, SS-028, SS-031, SS-035, SS-049 |
| Documentation | `README.md`, `docs/`, `Resources/*.md`, new `SECURITY.md` | SS-002, SS-022, SS-039, SS-042, SS-057 |

### Work that crosses groups

The owner of the file makes the edit, even when another group owns the defect.

| File | Owner | Defects | Note |
|---|---|---|---|
| `Sources/StudioKit/` (shared inks, announcer, sleep helper, comment in `RoomAppearance.swift`) | Stream and StudioKit | SS-009, SS-030, SS-056, SS-010, SS-050, SS-051, SS-007 | Land these first. Other groups then use them. |
| `Sources/WireShadows/ContentView.swift` | Wire | SS-006, SS-047 | Edit, Capture and shell designs the appearance value. Wire makes the edit. |
| `Sources/WireShadows/ResearchPackage.swift` | Wire | SS-044 | One-line locale fix. |
| `Sources/VideoShadowsUI/` colour lines and message point | Import | SS-009, SS-010 | After StudioKit lands. |
| `Sources/VideoShadowsUI/SettingsView.swift:322-323` | Import | SS-022 | Documentation supplies the sentence. |
| `Sources/VoiceShadows/VoiceShadowsApp.swift` message point | Voice | SS-010 | After StudioKit lands. |
| Old names in each room's files | Each group | SS-048 | Import owns the entry and the scan. |
| `README.md`, `docs/Guide.md` | Documentation | SS-015, SS-016, SS-013, SS-026, SS-047, SS-048 | Other groups supply the facts. |
| `scripts/build.sh` | Build and packaging | SS-022, SS-042, SS-002 | Privacy file copying and the bundle name. |
| `.github/workflows/checks.yml` | Build and packaging | SS-027 | Import supplies the test command. |

## 3. Confirmed defects

### SS-001 · P1 · Wire notifications can never be enabled or delivered

- **Reviewers and original IDs:** Chief (CARO-S1). Source: CARO-S1.
- **Severity:** P1. P1, unchanged. The Chief upheld her own finding. No other reviewer examined it.
- **Category:** Broken feature
- **Description:** Wire checks for the identity of the old separate app before it asks for permission, posts a notice or handles a click. Studio has a different identity, so every check fails.
- **Files and lines:** `Sources/WireShadows/LocalNotifications.swift:76-77, 116-117`; `Sources/WireShadows/Paths.swift:6-11`
- **Evidence:**
  - Executed (standalone snippet using the real path source): the guard is false under the Studio identity.
  - Measured (bundle inspection): build 24 is `studio.shadowfetch.shadowstudio`.
  - Traced: request, post and click routing all stop at the guard.
- **Reproduction:** Turn on notifications in Wire settings.
- **Expected:** macOS asks for permission, then alerts arrive.
- **Actual:** No macOS prompt appears. The switch returns to off. The message sends the user to System Settings, which cannot help.
- **Customer impact:** An advertised feature is dead for every customer, and the advice is misleading.
- **Root cause:** The guard dates from the separate Wire app and was not updated in the merge.
- **Recommended correction:** Keep one production identity in one shared place and compare with it. Make the notification delegate handle every room.
- **The fix must not:** Do not remove the test-profile protection. Do not install the present delegate unchanged: it would suppress other rooms' notices while the app is in front.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 48c1fa5
- **Files changed:** `Sources/WireShadows/LocalNotifications.swift`, `Sources/WireShadows/Paths.swift`, `Tests/WireShadowsTests/WireNoticeTests.swift`
- **Regression tests:** WireNoticeTests: onlyTheShippedAppMayNotify, aFollowedStoryUpdateReachesNotificationCenter, everyRoomsNoticeShowsAndOnlyWiresOpensWire.
- **Verification method:** Assert that the guard accepts the identity in the packaged Info.plist and rejects a test profile. Test permission, delivery and routing for all rooms with a fake notification centre.
- **Fix group:** Wire
- **Independent verifier:** QA
- **Final result:** Pending

### SS-002 · P1 · Backup and maintenance guides point at another app's library

- **Reviewers and original IDs:** Chief (CARO-S2), Product (CPO-S1). In cross-examination Support extended the file list, and the CISO added the library location in the privacy document. Source: CARO-S2, CPO-S1, SEC-S1 (part).
- **Severity:** P1. P1 from both, unchanged. Upheld by UX, Support and the Chief.
- **Category:** Data protection, trust
- **Description:** The guides opened from Wire settings use the WireShadows app, library and preferences. Studio keeps Wire research in `Shadowstudio/Wire`.
- **Files and lines:** `Resources/APPLICATION_RECOVERY.md:5-10, 35, 37, 43-49`; `Resources/RESEARCH_RECOVERY.md:19-20`; `Resources/HISTORY_RETENTION.md:27-28`; `Resources/OPERATIONS.md:69`; `Resources/CONSUMER_RECOVERY.md:64, 72`; `Resources/WirePrivacy.md`. Opened from `Sources/WireShadows/SettingsView.swift:155-164` and `Sources/WireShadows/GuideView.swift:109`. Real location: `Sources/WireShadows/Paths.swift:19-20`.
- **Evidence:**
  - Executed (Product, compiled `Paths.swift`): the app's library is `Shadowstudio/Wire`.
  - Executed (Product, only the guide's profile assignment, in a disposable home holding both libraries): it selected `WireShadows`.
  - Executed (Chief, snippet): the two locations differ.
  - Executed (Support, shell check): setting `library=Shadowstudio/Wire` alone makes `mktemp` fail, exit 1, in zsh, bash and sh.
  - Traced: the rest of the commands. Nobody ran the full backup against a real profile.
- **Reproduction:** Open Wire settings, choose Backup Instructions, and compare the commands with the library path shown above the button.
- **Expected:** The commands back up the library in use.
- **Actual:** Without the old app, the paths do not exist and the commands fail. With it, they archive and verify the old library.
- **Customer impact:** The customer has no backup, or trusts a verified copy of the wrong data. HISTORY_RETENTION is the worst file: `prune-history` would remove revisions from an old WireShadows library if one is present.
- **Root cause:** Documents for the separate app were bundled without changing the app path, library or preferences domain.
- **Recommended correction:** Correct every listed file. In APPLICATION_RECOVERY set `resources`, `domain=studio.shadowfetch.shadowstudio`, `profile="$HOME/Library/Application Support/Shadowstudio/Wire"` and a separate `work` folder name. Rewrite the legacy note at line 37 and the comparison table. The Chief ruled that the preferences export must cover all rooms. Say so plainly in the guide.
- **The fix must not:** Do not only change `library`: the same variable names the backup folder. Do not rename `WireShadows-Library.id`, `WireShadows-Import.json`, `.WireShadows-Import-*`, the API `app` value or the legacy domain. Do not suggest importing the exported preferences over the whole Studio domain. Do not edit `Resources/SKILL.md:14, 44` alone, because `Sources/WireShadows/Engine.swift:677-678` replaces those exact strings.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 5e67574
- **Files changed:** `Resources/AGENT_HANDOFF.md`, `Resources/API_CONTRACT.md`, `Resources/APPLICATION_RECOVERY.md`, `Resources/CONSUMER_RECOVERY.md`, `Resources/DATA_RIGHTS.md`, `Resources/HISTORY_RETENTION.md`, `Resources/OPERATIONS.md`, `Resources/RESEARCH_LIBRARY.md`, `Resources/RESEARCH_RECOVERY.md`, `Resources/SAVED_SEARCH_ALERTS.md`, `Resources/SOURCE_HEALTH.md`, `Resources/maintenance.py`, `scripts/tests/__init__.py`, `scripts/tests/test_guides.py`, `scripts/tests/wire_library.py`
- **Regression tests:** scripts/tests/test_guides.py.
- **Verification method:** Extract each snippet and run it against a synthetic library in a temporary home. Require the archive to contain that library. Reject old identity strings outside a named migration list.
- **Fix group:** Documentation
- **Independent verifier:** QA
- **Final result:** Pending
- **Note:** Two points for the fixer. (1) UX warned that a whole-domain export counts against the 512 KiB limit. Check that it fits. (2) Bundle name, records check: `scripts/build.sh:15` makes `Shadow Studio.app`, but the finished build 24 on the board is named `Shadowstudio.app`. The `resources` path must match what customers install. No reviewer settled this. **Settled in correction:** the guides use `/Applications/Shadow Studio.app`, and the round 2 package is named `Shadow Studio.app`.

### SS-003 · P1 · Photo details can replace a story's headline and summary

- **Reviewers and original IDs:** QA (QA-S1). Source: QA-S1.
- **Severity:** P1. P1, unchanged. No other reviewer examined it.
- **Category:** Incorrect result
- **Description:** The feed parser drops the namespace prefix, so `media:title` is treated as `title`. The last matching element wins.
- **Files and lines:** `Sources/WireShadows/RSSClient.swift:220-270`
- **Evidence:**
  - Executed (product parser compiled in a small program, made-up feed): the headline became `photo-1234.jpg` and the summary became the photo caption.
  - Not shown: that a live feed triggers it. QA thinks five built-in New York Times feeds are likely to, but did not fetch them.
- **Reproduction:** Parse an item with its own title and description, followed by `media:title` and `media:description`.
- **Expected:** The story's own title and description.
- **Actual:** The photo's file name and caption.
- **Customer impact:** The reader shows, stores and searches the wrong text.
- **Root cause:** The parser removes the prefix from element names.
- **Recommended correction:** Keep the prefix. Accept only unprefixed RSS and Atom elements, plus `content:encoded` and `dc:date`.
- **The fix must not:** Do not drop `content:encoded` or `dc:date`.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 5ccde0c
- **Files changed:** `Sources/WireShadows/RSSClient.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`
- **Regression tests:** WireFeedTests: photoDetailsNeverReplaceTheStory, aStoryWithOnlyAPhotoTitleIsNotAStory, atomFeedsWorkWithAndWithoutAPrefix, aStoredStoryKeepsItsOwnWordsAndDate.
- **Verification method:** Store a feed with media elements before and after the story's own fields. Require the story's own title and summary.
- **Fix group:** Wire
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-004 · P1 · A restored Import backup cannot be used

- **Reviewers and original IDs:** Reliability (SRE-S3), Support (CX-S2). Source: SRE-S3, CX-S2.
- **Severity:** P1. P2 from both. Raised to P1 by the Chief. QA had upheld P2 but said the defect was understated.
- **Category:** Recovery
- **Description:** Restore writes a new library file, but the app always opens its fixed one. If the live library is damaged, the app cannot reach Restore at all.
- **Files and lines:** `Sources/VideoShadowsUI/SettingsView.swift:341-347`; `Sources/VideoShadowsUI/AppModel.swift:864-869`; `Sources/VideoShadowsUI/EngineLocator.swift:18-20`; `Sources/VideoShadowsCore/EngineClient.swift:239-256, 317, 413-421`; `Engine/videoshadows/bridge.py:942-946`; `Engine/videoshadows/maintenance.py:38-67`; `Engine/videoshadows/storage.py:77`
- **Evidence:**
  - Executed (Support, engine function, empty library): it wrote `Restored.sqlite3`. A new session still opened `queue.sqlite3`.
  - Executed (Reliability, engine code): restore succeeded into a new file. The live library still failed with "file is not a database". Restoring onto the live path was refused.
  - Executed (QA, raw engine bridge): `hello` failed on the damaged library and `backup.restore` then succeeded.
  - Traced (QA, Chief): in the app, a failed `hello` stops every later request, so Restore is never reached.
- **Reproduction:** Healthy library: back up, restore, relaunch. Damaged library: damage `queue.sqlite3`, open Import and try Restore.
- **Expected:** The restored library is in use.
- **Actual:** With a healthy library, success is reported but the old library still opens. With a damaged one, Restore cannot run.
- **Customer impact:** The recovery feature works in neither case. Media and the backup file survive, so the Chief did not rate it P0.
- **Root cause:** Restore was built for a command line that names its database.
- **Recommended correction:** Make Restore work before the live library opens. Then offer "Use This Library": stop the engine, set the current library aside with its `-wal` and `-shm` files, swap, restart. Offer it on the startup failure.
- **The fix must not:** The swap alone is not enough, because it would still be unreachable. Do not overwrite or delete the damaged library.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 215e003, 8ec7026
- **Files changed:** `Engine/videoshadows/background.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/cli.py`, `Engine/videoshadows/maintenance.py`, `Sources/VideoShadowsCore/Models.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Engine/tests/test_restore.py`, `Tests/VideoShadowsCoreTests/EngineClientTests.swift`, `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`, `Tests/VideoShadowsUITests/LibraryRestoreTests.swift`
- **Regression tests:** Engine/tests/test_restore.py; LibraryRestoreTests; damagedLibraryStillAllowsRestore; aDamagedLibraryCanBeReplacedByAnEmptyOne.
- **Verification method:** Start `EngineClient` on a damaged database, request a restore and require success. It fails today at `hello`. Then back up one item, start empty, restore, switch, relaunch, and require the item and settings.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Final result:** Pending
- **Note:** Reliability's written reproduction (damage, then restore in the app, success reported) cannot happen in the app. Support's reproduction with an empty library stands.

### SS-005 · P2 · The live audio mixer never removes a backlog

- **Reviewers and original IDs:** Principal Engineer (PSE-S1). Performance added the slow-clock case in cross-examination. Source: PSE-S1; Performance cross-examination (slow clock).
- **Severity:** P2. P2, unchanged. Upheld by CTO, Performance and the Chief. The slow-clock case is P3 and is merged here because it has the same root cause.
- **Category:** Audio sync
- **Description:** Late audio or a fast clock leaves a lasting delay of up to 500 ms between sound and picture. A slow clock gives short silent blocks.
- **Files and lines:** `Sources/StreamShadows/Services/AudioMixer.swift:179, 384-398, 426-465, 489-490`
- **Evidence:**
  - Executed (real mixer, simulated clock, Principal): one delivery 200 ms late raised the delay from 40 to 220 ms and it stayed there. A clock 50 ppm fast reached 240 ms at 60 minutes and 500 ms at 180 minutes.
  - Executed (real mixer, Performance): reproduced for microphone and system audio. Final delay at 60 minutes was 220 ms. A clock 50 ppm slow gave one silent 20 ms block about every 7 minutes.
  - Not shown: how often real devices cause this.
- **Reproduction:** Feed steady 20 ms blocks, hold one back for 200 ms, deliver it as a burst, then continue.
- **Expected:** A brief glitch, then the normal delay of about 40 to 60 ms.
- **Actual:** The delay rises to 220 ms and stays there.
- **Customer impact:** Speech arrives after the picture in the stream and the recording until the source is muted or the session stops. There is no warning.
- **Root cause:** `appendCaptured` fills missing time but never trims extra time. The resampler uses a fixed ratio.
- **Recommended correction:** Trim in the capture buffers, on the lowest buffer level. Performance suggests a window of about 10 seconds or more. Back off after a trim that is followed by a dropout. Treat microphone and system audio separately. Prefer quiet audio, with a crossfade. Correct the comment at line 179.
- **The fix must not:** Do NOT use the one-second window first proposed: in a prototype it raised silent blocks from 5 to 797 in 10 minutes. Do not trim on the average level. Do not trim again straight after a dropout. Do not touch `micDelayLine`, which holds the user's chosen delay.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 911af3d, 75e568f
- **Files changed:** `Sources/StreamShadows/Services/AudioMixer.swift`, `Sources/StreamShadows/Services/BacklogTrim.swift`, `Tests/StreamShadowsTests/AudioBacklogTests.swift`
- **Regression tests:** AudioBacklogTests.
- **Verification method:** The Chief's acceptance test, simulated clock, microphone and system audio. (a) One 200 ms late delivery: added delay at most 110 ms within 20 seconds. (b) Clock 50 ppm fast for 60 minutes: at most 110 ms. (c) Clock 50 ppm slow: no more silent blocks than today. (d) 120 ms late every 3 seconds for 10 minutes: no more silent blocks than today. (e) The same every 15 and every 40 seconds: at most 15 silent blocks. (f) The chosen microphone delay is unchanged. This replaces the original limit of 80 ms within 2 seconds.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** Reliability
- **Final result:** Pending
- **Note:** The 110 ms and 15-block limits are the Chief's judgement, not measurements of a finished fix. Performance's 10-second prototype would fail (e): it gave 16 blocks at 15 seconds and 57 at 40 seconds. The design is not finished.

### SS-006 · P1 · On a light Mac, Wire stays dark with an unreadable inspector, and the probe passes

- **Reviewers and original IDs:** UX (UX-S1), Chief (CARO-S4). Accessibility, QA and Support saw the same image and listed it as unverified. Source: UX-S1, CARO-S4; A11Y concern 1, QA and CX concerns.
- **Severity:** P1. Raised from P2 after it was reproduced in a visible window. In Round 1: P2 from both. Accessibility raised its concern to this defect. The Chief ruled P2 until seen in a visible window, and P1 if it is. Product said the same.
- **Category:** Light and dark, false pass in the probe
- **Description:** After a dark room, Wire's rail, list and reader stay dark while the inspector turns light with near-white text. The probe checks only the window's declared appearance, so it exits 0.
- **Files and lines:** `Sources/WireShadows/ContentView.swift:78, 81`; `Sources/ClipShadows/ClipShadowsApp.swift:173`; `Sources/Shadowstudio/StudioProbe.swift:326-358, 547-582`; `Sources/StudioKit/RoomAppearance.swift`
- **Evidence:**
  - Executed (packaged probe): three of three UX runs and both Chief runs gave the same picture. The probe exited 0.
  - Executed (isolated test build with timed captures, UX): Wire was still dark after 8 seconds.
  - Measured (UX, Accessibility): inspector text is 1.11:1.
  - Executed (separate small fixture, Accessibility): it settled in 0.6 seconds. Accessibility later said the fixture does not reproduce the shell.
  - Limit of Round 1: every image was an offscreen render. No visible window was checked.
  - Executed (correction phase, debug build, isolated home, light Mac): reproduced in a visible window. Wire stayed dark for 5 seconds. Capture and Import showed near-white text on light grey. The app was on screen but not frontmost.
- **Reproduction:** On a light Mac with default settings, open Edit, choose Wire and show the inspector.
- **Expected:** Wire is fully light.
- **Actual:** The content keeps the dark scheme while the window turns light.
- **Customer impact:** The inspector text vanishes and the window looks broken on the default path.
- **Root cause:** UX: each room sets a window-wide colour preference, and System is expressed as no preference. The Chief's report said the rendering cause was not yet established.
- **Recommended correction:** Hold one resolved appearance in the shell and always pass an explicit light or dark value. Make the probe compare the content's scheme and sample pixels in the rail and inspector.
- **The fix must not:** Do not just recolour the inspector text. The resolved value must follow a live change in macOS and must not discard the Increase Contrast appearance. Cover sheets, which set their own scheme.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 96f84af, b44814d
- **Files changed:** `Sources/Shadowstudio/StudioProbe.swift`, `Sources/Shadowstudio/StudioSurface.swift`, `Sources/Shadowstudio/Workspace.swift`, `Sources/WireShadows/App.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/LaunchView.swift`, `Sources/WireShadows/MacAppearance.swift`, `Sources/WireShadows/SettingsView.swift`, `Tests/ShadowstudioTests/RoomAppearanceTests.swift`, `Tests/WireShadowsTests/WireAppearanceTests.swift`
- **Regression tests:** RoomAppearanceTests; wireIsFullyLightOnALightMacAfterADarkRoom; packaged probe (8 appearance checks).
- **Verification method:** Every pair of a dark room followed by a System room, sampled at 0.5, 2 and 5 seconds, with pixel checks. Repeat in a visible test window.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-007 · P2 · Wire and Voice overwrite each other's appearance setting

- **Reviewers and original IDs:** UX (UX-S2), Chief (CARO-S3). Source: UX-S2, CARO-S3.
- **Severity:** P2. P2 from both, unchanged. Upheld by Accessibility and Product.
- **Category:** Settings integrity
- **Description:** Both rooms store `appearance` in the same preferences. Wire writes `dark` and Voice writes `Dark`. Neither reads the other's form.
- **Files and lines:** `Sources/WireShadows/SettingsStore.swift:13, 162, 198`; `Sources/WireShadows/Engine.swift:171`; `Sources/VoiceShadows/VoiceShadowsApp.swift:72`; comment in `Sources/StudioKit/RoomAppearance.swift`
- **Evidence:**
  - Executed (UX, program using the same calls): Voice chooses Dark, Wire reads System. Wire saves, Voice reads System.
  - Executed (Chief, real appearance type in a throwaway app): same collision.
  - Traced: Wire saves its settings whenever it starts.
- **Reproduction:** Set Voice to Dark, open Wire, then return to Voice.
- **Expected:** Each room keeps its own preference, as the README says.
- **Actual:** Voice returns to System. A choice in Voice discards Wire's choice at its next launch.
- **Customer impact:** A setting silently does not stick. A person who needs one appearance loses it.
- **Root cause:** One key name in one store. The probe and tests give Wire a separate store, which hides it.
- **Recommended correction:** Give Wire its own key, such as `wireAppearance`, and migrate the old value once. Correct the comment in `RoomAppearance.swift`.
- **The fix must not:** Migrate only a lowercase value. A capitalised value belongs to Voice. This replaces the Chief's Round 1 suggestion to accept either form. Do not let Wire overwrite Voice during migration.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 440cec7
- **Files changed:** `Resources/migrate.py`, `Sources/WireShadows/SettingsStore.swift`, `Tests/WireShadowsTests/NewsStoreTests.swift`
- **Regression tests:** wireAndVoiceKeepTheirOwnAppearance, anEarlierWireChoiceIsKept, anApplicationBackupKeepsWiresAppearance.
- **Verification method:** Run both rooms on one shared store, save in both orders, relaunch, and require each value unchanged.
- **Fix group:** Wire
- **Independent verifier:** QA
- **Final result:** Pending

### SS-008 · P2 · Menu shortcuts take text-editing keys while a caption is being typed

- **Reviewers and original IDs:** Accessibility (A11Y-S2), Support (CX-S1). Source: A11Y-S2, CX-S1.
- **Severity:** P2. P2 from both, unchanged.
- **Category:** Keyboard, accidental action
- **Description:** ⌘⌫ removes the whole caption or clip instead of the text before the cursor. ⌘← and ⌘→ move the playhead instead of the cursor.
- **Files and lines:** `Sources/ClipShadows/EditorCommands.swift:88-89, 104-105`; `Sources/ClipShadows/InspectorPane.swift:246`; `Sources/ClipShadows/EditorStore.swift:587-588, 634-639`
- **Evidence:**
  - Executed (Accessibility, fixture): with a text editor focused, the menu took ⌘⌫ and ⌘←.
  - Executed (Support, separate isolated window): the menu ran Ripple Delete and Go to Start.
  - Traced: Ripple Delete removes the selected caption first. Neither ran the packaged editor.
- **Reproduction:** Select a caption, type in Caption text and press ⌘⌫.
- **Expected:** Text before the cursor is deleted.
- **Actual:** The whole caption is removed. In a Photo duration field the clip is removed and later clips move.
- **Customer impact:** Lost wording and a confusing moment. ⌘Z brings it back.
- **Root cause:** Timeline keys are global menu commands with no text-focus rule. Wire already has one (`ReaderKeys.isTyping`).
- **Recommended correction:** While an editable text view is the first responder, disable the clashing commands or pass the action to the text view.
- **The fix must not:** Do not remove the shortcuts from the timeline. Include the unverified keys listed under U-15.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 8a1f851
- **Files changed:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/TypingKeys.swift`, `Tests/ClipShadowsTests/HostedWindow.swift`, `Tests/ClipShadowsTests/TypingKeyTests.swift`
- **Regression tests:** TypingKeyTests.
- **Verification method:** Focus Caption text in the packaged probe, send ⌘⌫, ⌘← and ⌘→, and require the caption count and playhead unchanged. Include marker name, timecode and Photo duration fields.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-009 · P2 · Problem messages in orange are too faint in light mode

- **Reviewers and original IDs:** Accessibility (A11Y-S3). Source: A11Y-S3.
- **Severity:** P2. P2, unchanged. Accessibility noted that UX missed it.
- **Category:** Contrast
- **Description:** Warnings and failures use system orange as text.
- **Files and lines:** `Sources/WireShadows/`: `SourceManagerView.swift:80`, `FeedEditorView.swift:105`, `FeedListView.swift:124`, `LaunchView.swift:127`, `BackupView.swift:58`, `GroupRepairView.swift:45`, `StoryReaderView.swift:273`, `LibraryView.swift:391`, `SettingsView.swift:344`. `Sources/VideoShadowsUI/`: `InspectorView.swift:165`, `DiscoverView.swift:134`, `Components.swift:325`. Shared ink: `Sources/StreamShadows/UI/StudioStyle.swift:12-19`.
- **Evidence:**
  - Measured (computed from the system colour): 2.31:1 on white.
  - Traced: the listed uses.
- **Reproduction:** Cause any listed failure on a light Mac.
- **Expected:** At least 4.5:1.
- **Actual:** 2.31:1.
- **Customer impact:** Failure messages are the hardest text to read.
- **Root cause:** A vivid colour is used as ink although text-safe inks exist.
- **Recommended correction:** Move Stream's inks into StudioKit and use them for words. Warning is `#8A4908` light and `#F7BD73` dark. Keep orange for symbols beside text.
- **The fix must not:** Do not import StreamShadows from other rooms: the package does not allow it. Do not recolour symbols. Do not reject every `.orange` in a source scan, because it cannot tell text from symbols.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 9479514, 96ed94d, 3535978
- **Files changed:** `Sources/VideoShadowsUI/Components.swift`, `Sources/VideoShadowsUI/DiscoverView.swift`, `Sources/VideoShadowsUI/InspectorView.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Sources/WireShadows/BackupView.swift`, `Sources/WireShadows/CoverageView.swift`, `Sources/WireShadows/EditorialBriefView.swift`, `Sources/WireShadows/FeedEditorView.swift`, `Sources/WireShadows/FeedListView.swift`, `Sources/WireShadows/GroupRepairView.swift`, `Sources/WireShadows/LaunchView.swift`, `Sources/WireShadows/LibraryView.swift`, `Sources/WireShadows/OperatorControlsView.swift`, `Sources/WireShadows/SettingsView.swift`, `Sources/WireShadows/SourceManagerView.swift`, `Sources/WireShadows/StoryReaderView.swift`, `Tests/VideoShadowsUITests/ImportTextTests.swift`, `Tests/WireShadowsTests/WireContrastTests.swift`
- **Regression tests:** vividColoursAreOnlyForSymbolsAndWashes (Wire); problemWordsUseReadableInks (Import); sharedInksReadOnEveryRoomBackground (StudioKit).
- **Verification method:** Contrast test over the shared inks in both appearances, on their real backgrounds. Scan only `Text` and `Label` styles.
- **Fix group:** Wire
- **Independent verifier:** UX
- **Final result:** Pending
- **Note:** Records check: a source search shows other `.orange` uses the report does not list, for example `Sources/VideoShadowsUI/SettingsView.swift:179` and `Sources/VoiceShadows/VoiceShadowsApp.swift:542`. No reviewer has ruled on them.

### SS-010 · P2 · Finished and failed jobs are not announced in four rooms

- **Reviewers and original IDs:** Accessibility (A11Y-S1). Source: A11Y-S1.
- **Severity:** P2. P2, unchanged. No other reviewer examined it.
- **Category:** Announcements
- **Description:** Capture, Import, Voice and Edit show results but post no spoken announcement. Several messages disappear after 2 to 8 seconds.
- **Files and lines:** `Sources/SnapShadows/App/AppDelegate.swift:135`; `StatusController.swift:158` in SnapShadows; `Sources/VideoShadowsUI/AppModel.swift:885`; `Sources/VoiceShadows/VoiceShadowsApp.swift:538`; `Sources/ClipShadows/TimelineTools.swift:142`
- **Evidence:**
  - Traced: a source search found announcement calls only in Stream, Wire, two Edit fields and Voice's microphone check.
- **Reproduction:** Finish a capture, download, saved take or export with VoiceOver on.
- **Expected:** One short spoken result for each finished or failed job.
- **Actual:** Nothing is posted.
- **Customer impact:** A blind creator has to poll long jobs by hand. The popover, the Import log and Show in Finder partly help.
- **Root cause:** Each room built its own message surface. Only Stream included speech.
- **Recommended correction:** Move a small announcer into StudioKit and call it from the four message points.
- **The fix must not:** Do not announce progress ticks.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** b4c0238, 8af2385, f4ed5a1, 3cc0beb
- **Files changed:** `Sources/ClipShadows/EditorExport.swift`, `Sources/ClipShadows/EditorImport.swift`, `Sources/ClipShadows/EditorSmartTools.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/ProjectTrash.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/SnapShadows/Features/Preview/QuickPreview.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/ImportAnnouncements.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/ClipShadowsTests/JobResultTests.swift`, `Tests/SnapShadowsTests/AccessTests.swift`, `Tests/VideoShadowsUITests/ImportJobTests.swift`, `Tests/VoiceShadowsTests/AnnouncementTests.swift`
- **Regression tests:** AnnouncementTests (Voice); ImportJobTests (Import); testEveryFinishedAndFailedCaptureIsAnnouncedOnce (Capture); JobResultTests (Edit).
- **Verification method:** Inject a recording announcer. Require one message per success and per failure in each room.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** UX
- **Final result:** Pending

### SS-011 · P2 · Opening Edit freezes the app for about half a second

- **Reviewers and original IDs:** Performance (PERF-S1). Source: PERF-S1.
- **Severity:** P2. P2, unchanged. Upheld by Reliability.
- **Category:** Main-thread responsiveness
- **Description:** The inspector sliders have a `step`, so macOS builds one tick mark per step. The Clip page has 1,231. They are rebuilt on every switch in or out of Edit.
- **Files and lines:** `Sources/ClipShadows/InspectorPane.swift:373, 376, 390-393`; `Sources/Shadowstudio/StudioSurface.swift:48-53`; shared use at `Sources/ClipShadows/WorkspaceSheets.swift:357-358`
- **Evidence:**
  - Measured (debug build): 503 to 591 ms per visit. `editloop:20` medians were 517 and 567 ms, worst 707 ms.
  - Measured (profile): 1,677 of 1,988 samples (84%) were slider tick work.
  - Measured (sliders alone): 28 to 38 ms with steps, 5 to 14 ms without.
  - Disclosure from Reliability: a profiler was attached to one of the two loop launches. The latency table had none and agrees.
  - Not measured: a release build. The full gain in the app is unknown.
- **Reproduction:** Run `quit-stress.py --scenario latency --times 5` and `--scenario editloop:20 --times 2` on the debug test app.
- **Expected:** About 100 ms for a room already in memory.
- **Actual:** About 500 to 590 ms, no faster on return.
- **Customer impact:** Every transfer lands in Edit, so people meet this pause often. Clicks and keys wait.
- **Root cause:** The `step` argument on a macOS slider.
- **Recommended correction:** Remove `step:` from this slider and add left and right arrow-key handling, including repeats, that moves one step. Set the one-step accessibility adjustment explicitly.
- **The fix must not:** Do NOT remove `step:` alone. One arrow press would then move 5% of the range: Rotation jumps 18 degrees instead of 1. Keep the setter's rounding and clamping, the undo merge keys, the label and the spoken value. Leave `fxSlider` in `AudioMixerPanel.swift:304-316` alone.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** fefcf36, 6bd6589
- **Files changed:** `Sources/ClipShadows/InspectorPane.swift`, `Tests/ClipShadowsTests/AdjustmentTests.swift`
- **Regression tests:** AdjustmentTests, including slidersHaveNoTickMarks.
- **Verification method:** `editloop:20` fails above an agreed limit (Performance suggests a 150 ms median), same build type, no profiler. One arrow press on Rotation and Speed moves one step. One drag is one undo. Test Threshold and Min. pause in silence removal. Check the size and direction of the accessibility adjustment.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Reliability
- **Final result:** Pending
- **Note:** The VoiceOver effect of removing `step:` is not settled. Reliability's snippet could not reach the slider's accessibility element.

### SS-012 · P2 · A Voice take is lost from the app if Studio stops mid-recording

- **Reviewers and original IDs:** Reliability (SRE-S1). Source: SRE-S1.
- **Severity:** P2. P2, unchanged. Upheld by QA.
- **Category:** Crash recovery
- **Description:** The recorder writes the file directly, but the take is registered only after Stop. The file header is unfinished and nothing looks for unlisted takes.
- **Files and lines:** `Sources/VoiceShadows/InputCapture.swift:89`; `Sources/VoiceShadows/WorkspaceStore.swift:319-328, 1125, 1267-1312`
- **Evidence:**
  - Executed (Reliability, small writer with the same settings, killed): 2,879,872 bytes on disk, but 0 of 960,000 frames opened.
  - Measured (QA, same file): 958,592 of 960,000 frames (99.9%) follow the bad header.
  - Traced: the library never lists the file.
- **Reproduction:** Record a take, force quit before Stop and reopen Voice.
- **Expected:** The take is offered for recovery, as in Capture and Stream.
- **Actual:** Nothing is shown. Importing the file by hand gives no audio.
- **Customer impact:** The take appears lost although nearly all its audio is on disk.
- **Root cause:** The header is completed only on close. There is no record of a take in progress.
- **Recommended correction:** Record under a recognisable partial name, or repair the WAV sizes from the file length. List unfinished takes when the library opens.
- **The fix must not:** Never overwrite the original while repairing. Do not list the take being recorded now. Do not let the stale-file cleanup at line 1125 remove partial takes.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** d8f8fa9, 7d4303e
- **Files changed:** `Sources/VoiceShadows/InputCapture.swift`, `Sources/VoiceShadows/Models.swift`, `Sources/VoiceShadows/TakeRecovery.swift`, `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `docs/Guide.md`, `Tests/VoiceShadowsTests/TakeRecoveryTests.swift`, `scripts/tests/test_documents.py`
- **Regression tests:** TakeRecoveryTests (5); test_voice_recovery_names_what_the_app_offers.
- **Verification method:** Open a library holding a small WAV with unfinished sizes. Require a recoverable take with at least 95% of its frames.
- **Fix group:** Voice
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-013 · P2 · Voice keeps no previous copy of its index

- **Reviewers and original IDs:** Reliability (SRE-S2). Source: SRE-S2.
- **Severity:** P2. P2, unchanged. Upheld by QA.
- **Category:** Backup
- **Description:** If `library.json` cannot be read, Voice does not open. The Guide tells people to restore a known-good copy that Studio never makes.
- **Files and lines:** `Sources/VoiceShadows/WorkspaceStore.swift:1228-1241`; `docs/Guide.md:80`
- **Evidence:**
  - Traced: complete trace. Not executed.
- **Reproduction:** Open Voice with an unreadable `library.json`.
- **Expected:** Voice offers the previous version, as Edit does.
- **Actual:** Voice stays closed until the person supplies a good index.
- **Customer impact:** Names, transcripts, trims and history cannot be recovered in the app. Audio files remain. Likelihood is low because writes are atomic.
- **Root cause:** Edit's previous-copy protection was not applied to Voice.
- **Recommended correction:** Keep a validated `library.json.previous` before each replacement and offer it on failure.
- **The fix must not:** Copy only an index that decodes and validates. Do not switch to the older copy without asking.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 226c196, 7d4303e
- **Files changed:** `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `docs/Guide.md`, `Tests/VoiceShadowsTests/LibraryIndexTests.swift`, `scripts/tests/test_documents.py`
- **Regression tests:** LibraryIndexTests.
- **Verification method:** Save twice, damage `library.json`, reopen, and require the offer and the first save's contents.
- **Fix group:** Voice
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-014 · P2 · Edit projects and their copied media cannot be deleted

- **Reviewers and original IDs:** Support (CX-S3). Source: CX-S3.
- **Severity:** P2. P2, unchanged. No other reviewer examined it.
- **Category:** Data control
- **Description:** Edit copies imported media into its library. It has no way to delete a project or that media.
- **Files and lines:** `Sources/ClipShadows/WorkspaceSheets.swift:86-200`; `Sources/ClipShadows/LibraryPane.swift:286-290`; `Sources/ClipShadows/EditorImport.swift:21`; `Sources/ClipShadows/ClipShadowsApp.swift:401`
- **Evidence:**
  - Traced: no code deletes a project. Remove from Project drops the reference and leaves the file.
- **Reproduction:** Import a large file, remove it from the project and look for a way to free the space.
- **Expected:** A way to delete projects and unused media.
- **Actual:** None exists, and nobody is told how to reclaim space.
- **Customer impact:** Video files are large. Hidden copies keep their space after the original is deleted.
- **Root cause:** The report names no cause beyond the missing action.
- **Recommended correction:** Add "Move Project to Trash…" with a size. Then offer to move media that no project uses to the Trash. Show the library size in Settings.
- **The fix must not:** Do not remove a file that another project still uses. Use the Trash.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 722c972
- **Files changed:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/ProjectLibrary.swift`, `Sources/ClipShadows/ProjectTrash.swift`, `Sources/ClipShadows/TrashPrompts.swift`, `Sources/ClipShadows/WorkspaceSheets.swift`, `Tests/ClipShadowsTests/ProjectTrashTests.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Regression tests:** ProjectTrashTests (6).
- **Verification method:** Two projects share a file. Trashing one keeps it. Trashing both offers it for removal. Include undo from the Trash and a full disk.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Reliability
- **Final result:** Pending

### SS-015 · P2 · "Go Live" opens a room in Edit and starts a broadcast in Stream

- **Reviewers and original IDs:** Support (CX-S4), UX (UX-S5). Product added in cross-examination that the label ignores a live broadcast. Source: CX-S4, UX-S5; Product cross-examination.
- **Severity:** P2. Support P2, UX P3. UX raised its own to P2. Accessibility and Product held P3. The Chief ruled P2 for the rename.
- **Category:** Misleading label
- **Description:** The red Edit button only selects the Stream room. In Stream the same words start a public broadcast when setup is complete.
- **Files and lines:** `Sources/Shadowstudio/StudioSurface.swift:100-102`; `Sources/StreamShadows/ViewModels/SessionSafety.swift:27-31`; `PublishingSession.swift:76-88` and `StreamViewModel.swift:163` in the same folder; `README.md:40`
- **Evidence:**
  - Traced: both paths. No accidental broadcast was shown.
  - Traced (Product): the Edit label is fixed and still says "Go Live" during a live broadcast.
- **Reproduction:** Compare the two buttons.
- **Expected:** One label, one consequence.
- **Actual:** The first press is harmless. The second is public.
- **Customer impact:** It teaches people that a red "Go Live" is safe. VoiceOver users hear the same label.
- **Root cause:** A navigation control is styled as a command.
- **Recommended correction:** Rename the Edit button "Open Stream" in every state and drop the red prominent style. Change the label itself, not only the help text. Update README line 40.
- **The fix must not:** Do not rename the button in Stream or Preflight. Do not make the Edit button start a broadcast. Do not turn on the preflight review by default in this fix: that part is P4 (E-28), and `StudioExperienceTests.swift:718` asserts it is off.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 69b0247
- **Files changed:** `Sources/Shadowstudio/StudioProbe.swift`, `Sources/Shadowstudio/StudioSurface.swift`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression tests:** editOffersStreamWithoutSayingGoLive; packaged probe.
- **Verification method:** Assert that no control outside Stream is titled "Go Live", including while a broadcast is live.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-016 · P2 · No app-wide support report and no uninstall help

- **Reviewers and original IDs:** Support (CX-S5). Reliability noted that the Guide omits a lost Voice take and a damaged Import library. Source: CX-S5; SRE documentation note.
- **Severity:** P2. P2, unchanged. No other reviewer examined it.
- **Category:** Support
- **Description:** Only Import can save a report. No page explains how to remove the app, its libraries, saved keys or Import's background queue.
- **Files and lines:** `Sources/Shadowstudio/Workspace.swift:319-324`; `Sources/VideoShadowsUI/SettingsView.swift:362-375`; `docs/Guide.md:113-117`
- **Evidence:**
  - Traced: menus, settings and Guide read.
- **Reproduction:** Look for a report file in Edit, Capture, Voice or Wire. Look for removal steps in the Guide.
- **Expected:** One report for the whole app, and removal steps.
- **Actual:** Neither exists.
- **Customer impact:** Slow support threads, and leftover files after people think they have uninstalled.
- **Root cause:** The report names no cause beyond the missing feature.
- **Recommended correction:** Add Help › Save Support Report… with build, macOS version, tool status and recent redacted messages for every room. Add "Remove Shadow Studio" to the Guide, and say to turn off the background queue first. Add the two missing recovery topics.
- **The fix must not:** Do not reuse Import's present redaction until SS-023 is fixed.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 08252fc
- **Files changed:** `Sources/ClipShadows/SupportStatus.swift`, `Sources/Shadowstudio/StudioProbe.swift`, `Sources/Shadowstudio/SupportReport.swift`, `Sources/Shadowstudio/Workspace.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/StreamShadows/SupportStatus.swift`, `Sources/VoiceShadows/SupportStatus.swift`, `Sources/WireShadows/SupportStatus.swift`, `docs/Guide.md`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression tests:** ShellTests: supportReportCoversEveryRoomAndHidesPrivateText, supportReportIsWrittenOnlyToTheChosenFile, supportLogIsBoundedAndSkipsRepeats, roomBannersReachTheReport.
- **Verification method:** Create a report with a fake key and web address in the logs. Require neither in the file.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** CISO
- **Final result:** Pending

### SS-017 · P2 · Valid feed dates are rejected or read as the year 26

- **Reviewers and original IDs:** QA (QA-S2). Source: QA-S2.
- **Severity:** P2. P2, unchanged. No other reviewer examined it.
- **Category:** Incorrect result
- **Description:** Dates without seconds or a weekday are not read. A two-digit year becomes the year 0026.
- **Files and lines:** `Sources/WireShadows/Models.swift:301-334`
- **Evidence:**
  - Executed (product date code in a small program): four date forms returned nothing, and `26` became year 0026.
- **Reproduction:** Parse `Tue, 22 Dec 2026 10:00 GMT`, `22 Dec 2026 10:00:00 +0000`, `2026-12-22T10:00Z`, `2026-12-22T10:00:00` and a two-digit year.
- **Expected:** The first three are valid and are read. `26` means 2026.
- **Actual:** No date, or a date in the year 26.
- **Customer impact:** Old stories can appear new. Current stories can disappear without explanation.
- **Root cause:** The accepted formats are too few.
- **Recommended correction:** Make seconds and weekday optional, accept W3C dates without seconds, expand two-digit years and treat a missing time zone as UTC.
- **The fix must not:** Invalid dates must stay undated.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 5ccde0c
- **Files changed:** `Sources/WireShadows/Models.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`
- **Regression tests:** validDatesAreRead, shortYearsAndPlainDays, invalidDatesStayUndated.
- **Verification method:** A table of every accepted form, plus invalid forms that must stay undated.
- **Fix group:** Wire
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-018 · P2 · Ordinary subtitle files are refused or show markup

- **Reviewers and original IDs:** QA (QA-S3). Source: QA-S3.
- **Severity:** P2. P2, unchanged. No other reviewer examined it.
- **Category:** Import failure
- **Description:** A cue with a line holding one space fails. One empty cue refuses the whole file. Tags and entities appear as text.
- **Files and lines:** `Sources/ClipShadows/SubtitleFile.swift:12-35`
- **Evidence:**
  - Executed (product subtitle code in a small program, made-up files): all three results.
- **Reproduction:** Import a file shaped like automatic captions, an SRT with one empty cue, and a file with `<i>`, `<v Ana>` and `&amp;`.
- **Expected:** Cues end only at an empty line, empty cues are skipped, and markup is removed or decoded.
- **Actual:** The file is refused, or the markup is visible.
- **Customer impact:** A caption file downloaded in Import can fail in Edit.
- **Root cause:** The parser treats a blank-looking line as the end of a cue, and does not handle empty cues or markup.
- **Recommended correction:** Separate cues only on empty lines. Skip and report empty cues. Strip tags and decode standard entities.
- **The fix must not:** Do not skip cues silently.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 86090bb
- **Files changed:** `Sources/ClipShadows/EditorSubtitles.swift`, `Sources/ClipShadows/SubtitleFile.swift`, `Tests/ClipShadowsTests/SubtitleTests.swift`
- **Regression tests:** SubtitleTests.
- **Verification method:** An automatic-caption file, an SRT with an empty cue, and a file with tags and entities.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support
- **Final result:** Pending

### SS-019 · P2 · Wire's parsing, notices and settings have almost no tests

- **Reviewers and original IDs:** QA (QA-S7), Chief (CARO-S6). Source: QA-S7, CARO-S6.
- **Severity:** P2. P2 from both, unchanged.
- **Category:** Missing coverage
- **Description:** No test covers feed parsing, feed dates, weather, notices or backup.
- **Files and lines:** `Tests/WireShadowsTests/`
- **Evidence:**
  - Measured (line counts): 333 test lines for 13,133 source lines. Edit has 7,361 test lines and Stream 13,094.
  - Traced: a search of the test files found no mention of these clients.
- **Reproduction:** Search the Wire tests for the feed client, date parser, weather client or notices.
- **Expected:** Tests for each.
- **Actual:** None.
- **Customer impact:** SS-001, SS-003 and other Wire defects reached this build unnoticed. The combined pass count does not speak for Wire.
- **Root cause:** The suite covers storage, credentials and appearance only.
- **Recommended correction:** Add stored sample feeds for RSS, Atom, media elements, damaged input and each date form. Cover notices, settings persistence, backup, migration and engine start. Report counts per room.
- **The fix must not:** Do not use the network.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** f665608, 48c1fa5, 5ccde0c, b44814d, b011533, 9479514
- **Files changed:** `Tests/WireShadowsTests/WireAppearanceTests.swift`, `Tests/WireShadowsTests/WireBackupTests.swift`, `Tests/WireShadowsTests/WireContrastTests.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`, `Tests/WireShadowsTests/WireNoticeTests.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`
- **Regression tests:** Six new suites, 32 tests: feeds 10, notices 6, settings, names, dates, shortcuts and weather 8, backup 4, appearance 1, contrast 3.
- **Verification method:** The new suite itself, run without network access.
- **Fix group:** Wire
- **Independent verifier:** Reliability
- **Final result:** Pending

### SS-020 · P2 · An older Agent News Bot library is never found

- **Reviewers and original IDs:** Product (CPO-S2). Source: CPO-S2.
- **Severity:** P2. P2, unchanged. Upheld by Support. UX read the path code and agreed.
- **Category:** Migration
- **Description:** The path is built beside the Wire folder. Wire moved one level deeper, so the path is now wrong.
- **Files and lines:** `Sources/WireShadows/Paths.swift:23-25`; `Sources/WireShadows/LaunchView.swift:29`; `Sources/WireShadows/BackupView.swift:106`
- **Evidence:**
  - Executed (Product, compiled `Paths.swift`): it printed `Shadowstudio/AgentNewsBot`.
- **Reproduction:** Print `legacyProfile`.
- **Expected:** `Application Support/AgentNewsBot`.
- **Actual:** `Application Support/Shadowstudio/AgentNewsBot`.
- **Customer impact:** Returning customers are not offered their older library.
- **Root cause:** A relative path was kept after the library moved.
- **Recommended correction:** Resolve the older folder directly from Application Support.
- **The fix must not:** Keep the `WIRESHADOWS_HOME` override, so tests never see a real profile.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 4976538
- **Files changed:** `Sources/WireShadows/Paths.swift`
- **Regression tests:** theOlderLibraryIsFoundWhereAgentNewsBotKeptIt.
- **Verification method:** Check the default and overridden paths, with a fixture in the original location.
- **Fix group:** Wire
- **Independent verifier:** QA
- **Final result:** Pending

### SS-021 · P2 · Wire backup and import need a separate Python

- **Reviewers and original IDs:** Product (CPO-S3). Source: CPO-S3.
- **Severity:** P2. P2, unchanged. Upheld by Support.
- **Category:** Completeness
- **Description:** The app looks for Python 3.10 or later in fixed places. Without it, in-app backup and import stop.
- **Files and lines:** `Sources/WireShadows/MigrationCoordinator.swift:69-72, 152-161`
- **Evidence:**
  - Measured: the system Python on the review Mac is 3.9.6.
  - Traced: the failure in the app was not run.
- **Reproduction:** Use a Mac with no Python 3.10 or later at those places, then back up research.
- **Expected:** Backup works after installation.
- **Actual:** It stops with a message asking for Python 3.10.
- **Customer impact:** Data protection is unavailable until the customer installs a developer tool.
- **Root cause:** Recovery uses an external interpreter although Studio ships a Python-based helper.
- **Recommended correction:** Ship a supported interpreter or helper for recovery, or do the backup natively. Until then, state the need before the user starts and link to an installer.
- **The fix must not:** Stating the need is only Product's interim step. It does not meet the regression test.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** b011533, 41acb81
- **Files changed:** `Engine/videoshadows/enginehost.py`, `Resources/RESEARCH_RECOVERY.md`, `Sources/WireShadows/BackupView.swift`, `Sources/WireShadows/GuideView.swift`, `Sources/WireShadows/MigrationCoordinator.swift`, `Sources/WireShadows/SettingsView.swift`, `docs/Guide.md`, `Tests/WireShadowsTests/WireBackupTests.swift`
- **Regression tests:** WireBackupTests, including backupAndRestoreUseTheBundledEngine.
- **Verification method:** Back up and restore a fixture with no external Python available.
- **Fix group:** Wire
- **Independent verifier:** Reliability
- **Final result:** Pending
- **Note:** Support's cross-examination asked only for the notice. See X-14 in the cross-examination record.

### SS-022 · P2 · The app states a false network boundary, and its privacy document covers one room

- **Reviewers and original IDs:** CISO (SEC-S1). Source: SEC-S1.
- **Severity:** P2. P2, unchanged. The CISO re-checked it and kept P2, because no permission is granted on that sentence.
- **Category:** Privacy disclosure
- **Description:** Import says Shadow Studio contacts only the sites you inspect. Wire contacts news, market and weather services. The bundled privacy document is Wire's policy only.
- **Files and lines:** `Sources/VideoShadowsUI/SettingsView.swift:322-323`; `Resources/WirePrivacy.md`; `scripts/build.sh:28`. Contradicted by `Sources/WireShadows/MarketsClient.swift:24`, `HNClient.swift:19-20`, `WeatherClient.swift:19, 41` and `Engine/videoshadows/discovery.py:179-207`.
- **Evidence:**
  - Traced: text and network clients read. No request was captured.
- **Reproduction:** Read Import › Settings › Privacy, then start Wire with its default refresh choice.
- **Expected:** Accurate statements for the app and each room.
- **Actual:** The sentence names the whole product and is wrong. Nothing covers Stream, Voice setup, Import cookies or recordings.
- **Customer impact:** Customers make privacy choices on incorrect information.
- **Root cause:** Text from a separate app was carried into the merged one.
- **Recommended correction:** Limit the sentence to Import and mention embedded page content. Ship one privacy document covering all six rooms, with Studio's real library location. Cover the referrer behaviour in SS-038 if it is not fixed.
- **The fix must not:** Do not leave a sentence that names the whole product.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** cf096fc, 3535978, 82ea51d
- **Files changed:** `README.md`, `Resources/PRIVACY.md`, `Resources/WirePrivacy.md`, `Sources/StudioKit/StudioSupport.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `docs/Guide.md`, `Tests/StudioKitTests/SupportTests.swift`, `Tests/VideoShadowsUITests/ImportTextTests.swift`, `scripts/tests/test_documents.py`
- **Regression tests:** test_privacy_covers_every_room, test_import_does_not_speak_for_the_whole_app; supportLinksBelongToTheMergedApplication; thePrivacyStatementCoversImportOnly.
- **Verification method:** Require a section per room and reject the old sentence.
- **Fix group:** Documentation
- **Independent verifier:** Product
- **Final result:** Pending

### SS-023 · P2 · Import support reports keep addresses and credentials they promise to remove

- **Reviewers and original IDs:** CISO (SEC-S2). Source: SEC-S2.
- **Severity:** P2. P2, unchanged.
- **Category:** Diagnostic privacy
- **Description:** An address without a query is kept whole. `access_token` and quoted credential fields escape the filter.
- **Files and lines:** `Sources/VideoShadowsUI/SettingsView.swift:375`; `Sources/VideoShadowsUI/AppModel.swift:871-874`; `Engine/videoshadows/runtime.py:104-125`; `Engine/videoshadows/bridge.py:949-959`; `Engine/videoshadows/discovery.py:206`
- **Evidence:**
  - Executed (real engine report function, made-up text): the file kept a full address and `access_token=demo-value-only`. Its mode was 0644.
  - Traced (cross-examination): Import logs each inspected address, so the address half fails in ordinary use. The credential half needs unusual log text.
- **Reproduction:** Export a report after a log line holding an address with no query.
- **Expected:** "Reports never include cookies, passwords or full web addresses."
- **Actual:** The report holds them. The app says addresses were removed.
- **Customer impact:** A customer may attach private links or credentials to a public issue.
- **Root cause:** A display filter is presented as complete removal, and there is no preview.
- **Recommended correction:** Reduce addresses to the host, handle prefixed and quoted credential names, create the file as private and show the exact report before saving.
- **The fix must not:** Keep what works: URL queries and plain `Authorization:` lines are removed today.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 642fec9
- **Files changed:** `Engine/videoshadows/bridge.py`, `Engine/videoshadows/runtime.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Engine/tests/test_report.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression tests:** Engine/tests/test_report.py; supportReportIsShownBeforeItIsSaved.
- **Verification method:** Export the examples above and require that none survives.
- **Fix group:** Import
- **Independent verifier:** Support
- **Final result:** Pending

### SS-024 · P2 · Tested bundles are signed differently from shipped ones, and no committed check covers the result

- **Reviewers and original IDs:** CTO (CTO-S4), CISO (SEC-S3). The Chief listed release packaging outside the repository as a concern. Source: CTO-S4, SEC-S3; CARO concern.
- **Severity:** P2. P2 from both. The CISO called SEC-S3 a duplicate of CTO-S4. Upheld by the Principal Engineer.
- **Category:** Release
- **Description:** The build script signs without the hardened runtime or entitlements. A separate release tool adds them. CI builds no bundle.
- **Files and lines:** `scripts/build.sh:33-34`; `Resources/Shadowstudio.entitlements`; `.github/workflows/checks.yml`; `Tests/ClipShadowsTests/ReleaseTests.swift:28-31`
- **Evidence:**
  - Measured (bundle inspection, CTO): build 23 had no entitlements. Build 24 has the audio and camera keys.
  - Measured (bundle inspection, CISO): the script's test app has no hardened runtime and no entitlements. Build 24 is signed, notarized and hardened.
  - Executed (Principal, small program): the loader refuses a private library to an ad hoc program with the hardened runtime.
- **Reproduction:** Run `codesign -d --entitlements -` on both builds and read the signing line in `build.sh`.
- **Expected:** A committed release path that signs nested code, applies the reviewed entitlements and checks the result.
- **Actual:** Signing rules live outside the repository. The test reads only the source file.
- **Customer impact:** The missing-permission fault that reached build 23 could happen again without a failed check.
- **Root cause:** Release signing was never committed.
- **Recommended correction:** Commit the signing step that produced build 24, and a check of the finished bundle's runtime flag, entitlements and nested signatures. Sign inside-out, with separate entitlements for the app and the engine. Build a bundle in CI. Test the hardened runtime with one real signing identity, or give test bundles only a library-validation exception.
- **The fix must not:** Do NOT just add the runtime flag to ad hoc bundles, as CTO-S4 first proposed: the engine could not load its own libraries. Never add the library-validation exception to the release entitlements. Do not use `--deep` with one entitlement file. Put no credentials in the repository.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 1e616a0, 659f4bb
- **Files changed:** `.github/workflows/checks.yml`, `README.md`, `Resources/Engine.entitlements`, `scripts/build.sh`, `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression tests:** scripts/tests/test_bundle.py (10).
- **Verification method:** Run the check on a correct bundle and on one without entitlements. Then start the bundle's engine and complete the handshake.
- **Fix group:** Build and packaging
- **Independent verifier:** QA
- **Final result:** Pending

### SS-025 · P2 · x264, x265 and FFmpeg ship without notices

- **Reviewers and original IDs:** CTO (CTO-S2). Source: CTO-S2.
- **Severity:** P2. P2, unchanged. Upheld by the Principal Engineer and the Chief. DISTRIBUTION GATE: the Chief ruled that the app must not be given to anyone else until this is settled.
- **Category:** Licensing
- **Description:** PyAV brings FFmpeg libraries, x264 and x265 into the engine. No notice names them. The notices list Qt parts that do not ship.
- **Files and lines:** `Engine/third_party.py`; `Engine/packaging/engine.spec:3`
- **Evidence:**
  - Measured (bundle inspection, CTO): the libraries are in build 24, and no notice mentions x264 or x265.
  - Executed (CTO, loaded the bundled library in a separate process): it links both encoders and calls itself "LGPL version 3 or later".
  - Measured (Principal, packaged app): confirmed.
- **Reproduction:** List `engine/_internal/av/.dylibs`, then search the notices for x264.
- **Expected:** Notices name each library and meet its terms.
- **Actual:** They do not. License text is also missing for tqdm, flatbuffers, tokenizers and ctranslate2.
- **Customer impact:** Public distribution may breach these licenses. No qualified license review was done.
- **Root cause:** The collector copies files named in Python metadata and never looks at native libraries.
- **Recommended correction:** A qualified person must make the licence decision. Decide whether PyAV is needed. If so, use a build without the GPL encoders or meet their terms. Generate notices from the finished bundle.
- **The fix must not:** Do not rely on the library's own LGPL label. Do not drop PyAV without proving that transcription still reads audio.
- **Correction status:** Notices corrected, awaiting independent verification. Licence decision open; the distribution gate stays.
- **Correction commits:** f20266a, 1e616a0
- **Files changed:** `Engine/third_party.py`, `Licenses/Native/index.json`, `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression tests:** test_engine_contents; test_a_missing_notice_text_fails.
- **Verification method:** Fail packaging when a native library has no approved notice entry.
- **Fix group:** Build and packaging
- **Independent verifier:** CISO
- **Final result:** Pending

### SS-026 · P2 · The release engine is built from another project's environment

- **Reviewers and original IDs:** CTO (CTO-S3). The CISO (SEC-S7) also raised the unpinned PyInstaller. Source: CTO-S3; SEC-S7 (part).
- **Severity:** P2. P2, unchanged. Upheld by the Principal Engineer.
- **Category:** Supply chain
- **Description:** The release tool falls back to the old VideoShadows environment. Nothing compares it with this repository's lock.
- **Files and lines:** `scripts/build-engine.sh:8-18`; `README.md:53` and build steps; `Engine/requirements-lock.txt`; the separate release tool
- **Evidence:**
  - Measured (bundle inspection): build 24 metadata requires PySide6. `setuptools` and `tomli` ship but are not in the lock.
  - Measured (CTO): locked versions match the release environment today.
- **Reproduction:** Read the engine's `METADATA` and `THIRD-PARTY-NOTICES/INDEX.json` in build 24.
- **Expected:** A clean environment made from this repository's lock.
- **Actual:** Versions match only because nobody has changed the other environment.
- **Customer impact:** An upgrade in a retired project could change what Studio ships, and the receipt would not show it.
- **Root cause:** The engine moved into Studio without its build environment.
- **Recommended correction:** Create the environment from the lock for each release, pin and hash PyInstaller, and record the installed set in the receipt.
- **The fix must not:** This also removes the false PySide6 notices. Do not treat that as closing SS-025.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** f20266a
- **Files changed:** `Engine/build-tools-lock.txt`, `Engine/environment.py`, `Engine/packaging/engine.spec`, `scripts/build-engine.sh`, `scripts/tests/test_engine_environment.py`
- **Regression tests:** test_engine_environment.
- **Verification method:** Change one package version and require the engine build to fail.
- **Fix group:** Build and packaging
- **Independent verifier:** Reliability
- **Final result:** Pending

### SS-027 · P2 · The Import engine has no Python tests here

- **Reviewers and original IDs:** CTO (CTO-S5). Source: CTO-S5.
- **Severity:** P2. P2, unchanged. Upheld by the Principal Engineer.
- **Category:** Testing
- **Description:** The engine is 4,729 lines. Its test folder is configured but missing.
- **Files and lines:** `Engine/pyproject.toml:25`; `Engine/videoshadows/`; `.github/workflows/checks.yml`
- **Evidence:**
  - Traced (repository search): no `test_*.py`. The original project has 128 test functions, and its engine files match these today.
  - Studio's Swift tests do exercise the bridge, so coverage is not zero.
- **Reproduction:** Search the repository for `test_*.py`.
- **Expected:** Code carries its tests.
- **Actual:** This copy does not, and CI runs none.
- **Customer impact:** Queue, recovery and storage logic can change without a direct test.
- **Root cause:** The source was copied without its tests.
- **Recommended correction:** Bring over the tests that apply and run them in CI.
- **The fix must not:** Do not bring Qt back.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** e00ccb2, 3d5af6c, 63aaf93
- **Files changed:** `.github/workflows/checks.yml`, `Engine/tests/support.py`, `Engine/tests/test_bridge.py`, `Engine/tests/test_cli.py`, `Engine/tests/test_discovery.py`, `Engine/tests/test_download.py`, `Engine/tests/test_library.py`, `Engine/tests/test_migration.py`, `Engine/tests/test_report.py`, `Engine/tests/test_storage.py`
- **Regression tests:** Engine/tests/ (131 tests with those of other defects).
- **Verification method:** The ported suite, run in CI.
- **Fix group:** Import
- **Independent verifier:** QA
- **Final result:** Pending

### SS-028 · P2 · The test runner draws a different control style from the shipped app

- **Reviewers and original IDs:** Principal Engineer (cross-examination). Source: Principal Engineer cross-examination (no ID).
- **Severity:** P2. P2, raised in cross-examination. The Chief upheld P2, as a test-validity fault and not a customer defect.
- **Category:** Testing, platform
- **Description:** The test runners carry SDK stamp 27.0. The shipped app carries 15.0. macOS uses the host's stamp to choose control sizes.
- **Files and lines:** `scripts/build.sh:12-13`; Studio's in-runner interface tests
- **Evidence:**
  - Measured: `swiftpm-testing-helper` and `xctest` are stamped 27.0, and build 24 is stamped 15.0.
  - Executed (small program): the same control code stamped 15.0 drew at 27.0 sizes inside a 27.0 host. A pop-up menu was 78 points wide at 15.0 and 119 at 27.0.
- **Reproduction:** Compare the stamps, then the control sizes.
- **Expected:** Tests render what customers see.
- **Actual:** In-runner tests draw the newer style and customers get the older one.
- **Customer impact:** A layout can pass in tests and still differ in the app, or the reverse.
- **Root cause:** The build system sets the stamp without a recorded choice.
- **Recommended correction:** Stamp the runner like the app and assert it.
- **The fix must not:** Do not discard Studio's probe images. The packaged app rendered them, so they stand, including the mixed Wire picture.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** aa91af0, 978df6d
- **Files changed:** `.github/workflows/checks.yml`, `README.md`, `Sources/StreamShadows/UI/Components/InspectorSidebar.swift`, `scripts/test-interface.sh`, `Tests/StreamShadowsTests/StudioSnapshotTests.swift`
- **Regression tests:** scripts/test-interface.sh; StudioSnapshotTests.
- **Verification method:** Assert the host's stamp before accepting interface test results.
- **Fix group:** Build and packaging
- **Independent verifier:** UX
- **Final result:** Pending

### SS-029 · P2 · Opening a project package does not show Edit

- **Reviewers and original IDs:** Chief (CARO-S5). Source: CARO-S5.
- **Severity:** P2. P2, unchanged. The Chief upheld her own finding. No other reviewer examined it.
- **Category:** Workflow
- **Description:** The open handler loads the package but never selects Edit. Messages appear in a hidden room.
- **Files and lines:** `Sources/ClipShadows/ClipShadowsApp.swift:180-184`
- **Evidence:**
  - Traced: complete trace. Not executed.
- **Reproduction:** Open a package from Finder while Wire is in front.
- **Expected:** Edit appears with the project or the error.
- **Actual:** Nothing seems to happen.
- **Customer impact:** The active project has changed, so the next transfer goes into a project the user has not seen.
- **Root cause:** Edit stays mounted and invisible.
- **Recommended correction:** Select Edit before opening, and show failures at app level.
- **The fix must not:** Do not leave errors only inside Edit.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 0094c2e
- **Files changed:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/Shadowstudio/StudioSurface.swift`, `Sources/Shadowstudio/Workspace.swift`, `Tests/ShadowstudioTests/PackageOpenTests.swift`
- **Regression tests:** PackageOpenTests.
- **Verification method:** Open valid and damaged packages while Wire is in front, then from each other room.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA
- **Final result:** Pending

### SS-030 · P2 · Small secondary text in Capture is too faint

- **Reviewers and original IDs:** UX (UX-S3). Source: UX-S3.
- **Severity:** P2, by coordinator ruling. UX P3. Accessibility re-rated it to P2 and joined it with A11Y-S3. Product holds P3. The Chief did not rule on it.
- **Category:** Contrast
- **Description:** The permission text, the recovery note, the capture details and the shortcuts are below 4.5:1 in light mode.
- **Files and lines:** `Sources/SnapShadows/Features/MenuBar/CapturePopover.swift:181, 359, 394, 492`
- **Evidence:**
  - Measured (UX, image pixels): 3.77:1 and 3.80:1.
  - Measured (Accessibility, computed): the system secondary colour is 3.95:1 on white and lower on grey.
- **Reproduction:** Open Capture on a light Mac.
- **Expected:** 4.5:1.
- **Actual:** 3.77 to 3.80:1.
- **Customer impact:** Instructions about permission and recovery are the faintest words on the page.
- **Root cause:** The system secondary style on a grey window.
- **Recommended correction:** Use one shared secondary ink from StudioKit (`#55565D` light, `#BDBDC4` dark). Cover lines 359 and 492 first; Product found the original citation missed them.
- **The fix must not:** Do not touch disabled controls or titles. Do not replace every secondary label. Keep dark mode readable.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** f4ed5a1
- **Files changed:** `Sources/SnapShadows/Features/MenuBar/CapturePopover.swift`, `Tests/SnapShadowsTests/AccessTests.swift`
- **Regression tests:** testSmallTextInCaptureIsReadable (drawn pixels).
- **Verification method:** Extend the existing readout contrast test to Capture.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Performance
- **Final result:** Pending
- **Note:** UX proposed Edit's `editorReadout`. Accessibility says it also passes, but one ink must be chosen.

### SS-031 · P3 · The app is stamped with SDK 15.0 by accident

- **Reviewers and original IDs:** CTO (CTO-S1). Source: CTO-S1.
- **Severity:** P3. CTO P2. The Principal Engineer re-rated it to P3, and the Chief ruled P3.
- **Category:** Platform
- **Description:** The stamp is the deployment target, not the compile SDK. Nobody chose or checks it.
- **Files and lines:** `scripts/build.sh:12-13`
- **Evidence:**
  - Measured (CTO): builds 23, 24 and the baseline report `minos 15.0, sdk 15.0`. A one-file package gives 15.0 with the default build system and 27.0 with the native one.
  - Measured (CTO and Principal): title bar and toolbar are 52 points at 15.0 and 66 at 27.0.
- **Reproduction:** Run `vtool -show-build` on the app's executable.
- **Expected:** The compile SDK, or a recorded choice.
- **Actual:** The deployment target, with no check.
- **Customer impact:** Customers on newer macOS see the older control style. Nothing is shown broken.
- **Root cause:** The default build system in Swift 6.4.
- **Recommended correction:** Record the choice and assert 15.0 in the package check.
- **The fix must not:** Do NOT move to 27.0 in this cycle. That is a design change needing its own visual, keyboard and accessibility pass.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 1e616a0
- **Files changed:** `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression tests:** test_another_design_version_fails.
- **Verification method:** Assert the stamp on the finished bundle.
- **Fix group:** Build and packaging
- **Independent verifier:** Performance
- **Final result:** Pending

### SS-032 · P3 · Unreadable Stream scenes or profiles are silently replaced

- **Reviewers and original IDs:** Reliability (SRE-S4), CTO (CTO-S6). Source: SRE-S4, CTO-S6 (Stream part).
- **Severity:** P3. P3 from both, unchanged. Upheld by QA and the Principal Engineer.
- **Category:** Persistence
- **Description:** Each list is decoded as a whole. One unknown value drops the whole list, and the next edit saves over it.
- **Files and lines:** `Sources/StreamShadows/ViewModels/StreamViewModel.swift:1444-1446, 1473-1474`
- **Evidence:**
  - Traced: both reviewers. Not executed.
- **Reproduction:** Open preferences holding a scene value this build does not know, then edit a scene.
- **Expected:** A warning, with the original data kept.
- **Actual:** Silent defaults, then permanent replacement.
- **Customer impact:** Custom scenes can be lost on a return to an older build. No shipped pair of builds with this mismatch was found.
- **Root cause:** The lists are decoded with `try?`.
- **Recommended correction:** Decode entries one at a time. On failure copy the raw data to a separate key and show a notice.
- **The fix must not:** Do not rewrite preferences while loading.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 1cbde41
- **Files changed:** `Sources/StreamShadows/ViewModels/StreamViewModel.swift`, `Tests/StreamShadowsTests/UnreadableListTests.swift`
- **Regression tests:** UnreadableListTests (4).
- **Verification method:** One valid and one unknown scene: load, edit, and require the valid scene and the saved original bytes.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** Principal Engineer
- **Final result:** Pending
- **Note:** CTO-S6 is one finding about three stores. It is split by store, here and in the next two entries, so each fix group owns its own files.

### SS-033 · P3 · The Import engine writes to a library from a newer version

- **Reviewers and original IDs:** CTO (CTO-S6). Reliability listed it as a concern. Source: CTO-S6 (Import part); SRE concern.
- **Severity:** P3. P3, unchanged. Upheld by the Principal Engineer.
- **Category:** Data
- **Description:** The engine checks only for schemas below 27.
- **Files and lines:** `Engine/videoshadows/storage.py:99`
- **Evidence:**
  - Executed (CTO): it opened and wrote to a database marked 99.
  - Executed (Reliability): a file marked 99 with no tables failed only because it had no tables.
- **Reproduction:** Open a database marked schema 99.
- **Expected:** An older build refuses or preserves newer data.
- **Actual:** It writes to it.
- **Customer impact:** Matters only on a return to an earlier build. No newer format exists today.
- **Root cause:** Each room kept its own storage rules.
- **Recommended correction:** Refuse a newer schema with a clear message.
- **The fix must not:** Do not reject today's libraries.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 3db3621
- **Files changed:** `Engine/videoshadows/storage.py`, `Engine/tests/__init__.py`, `Engine/tests/support.py`, `Engine/tests/test_storage.py`
- **Regression tests:** Engine/tests/test_storage.py.
- **Verification method:** Open a newer fixture and compare its bytes afterwards.
- **Fix group:** Import
- **Independent verifier:** QA
- **Final result:** Pending

### SS-034 · P3 · Voice drops data written by a newer version

- **Reviewers and original IDs:** CTO (CTO-S6). Source: CTO-S6 (Voice part).
- **Severity:** P3. P3, unchanged. Upheld by the Principal Engineer.
- **Category:** Data
- **Description:** `library.json` has no version. Unknown fields are lost on the next save.
- **Files and lines:** `Sources/VoiceShadows/WorkspaceStore.swift:1191`
- **Evidence:**
  - Executed (CTO, library types compiled alone): a file lost its version field and an extra field after one decode and encode.
- **Reproduction:** Round-trip a file with an extra field.
- **Expected:** Refuse or preserve it, as Voice drafts do.
- **Actual:** The fields are dropped.
- **Customer impact:** Matters only on a return to an earlier build.
- **Root cause:** Each room kept its own storage rules.
- **Recommended correction:** Add a version and refuse newer files.
- **The fix must not:** Do not reject today's unversioned files.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 226c196
- **Files changed:** `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/VoiceShadowsTests/LibraryIndexTests.swift`
- **Regression tests:** aNewerIndexIsNeverChanged, savedIndexesCarryAVersion.
- **Verification method:** Open a newer fixture and compare its bytes afterwards.
- **Fix group:** Voice
- **Independent verifier:** Reliability
- **Final result:** Pending

### SS-035 · P3 · CI actions and FFmpeg are not pinned

- **Reviewers and original IDs:** CTO (CTO-S7). The CISO listed pinning the actions as an enhancement. Source: CTO-S7; CISO enhancement.
- **Severity:** P3. P3, unchanged. Upheld by the Principal Engineer.
- **Category:** CI
- **Description:** The workflow uses moving tags and Homebrew's current FFmpeg.
- **Files and lines:** `.github/workflows/checks.yml:13-14` and the FFmpeg install step
- **Evidence:**
  - Traced: workflow read.
- **Reproduction:** Read the workflow.
- **Expected:** The same commit is tested with the same tools.
- **Actual:** They can change between runs.
- **Customer impact:** A moved tag runs unreviewed code. An FFmpeg update can change media results.
- **Root cause:** The two products do not share a CI standard.
- **Recommended correction:** Pin actions by commit and record the FFmpeg version.
- **The fix must not:** Recording the FFmpeg version is enough.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 659f4bb
- **Files changed:** `.github/workflows/checks.yml`, `scripts/tests/test_workflows.py`
- **Regression tests:** scripts/tests/test_workflows.py.
- **Verification method:** Reject unpinned actions with a small check.
- **Fix group:** Build and packaging
- **Independent verifier:** QA
- **Final result:** Pending

### SS-036 · P3 · Replacing a voice clip on an exFAT drive fails with the wrong advice

- **Reviewers and original IDs:** Principal Engineer (PSE-S2). Source: PSE-S2.
- **Severity:** P3. P3, unchanged. Upheld by CTO and Performance.
- **Category:** Error handling
- **Description:** The drive cannot swap files. The message blames free space and write permission.
- **Files and lines:** `Sources/VoiceShadows/WorkspaceStore.swift:661, 699-702`; compare `Sources/ClipShadows/HardwareExporter.swift:127` and `Sources/StudioKit/FilePublication.swift:169`
- **Evidence:**
  - Executed (small exFAT image, exact system call): error 45, "Operation not supported".
  - Traced: the message shown in the app.
- **Reproduction:** Export a clip to an exFAT drive twice with the same name and confirm Replace.
- **Expected:** A message that this drive can't replace a file safely, so choose a new name.
- **Actual:** Advice about free space and permission.
- **Customer impact:** The original is safe and a new name works.
- **Root cause:** No handler catches the error.
- **Recommended correction:** Catch the same two error codes and show Edit's message.
- **The fix must not:** Catch only the unsupported errors. Never fall back to deleting and rewriting the file.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** b78eca3
- **Files changed:** `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/VoiceShadowsTests/VoiceExportIntegrityTests.swift`
- **Regression tests:** unsupportedReplacementExplainsWhatToDo.
- **Verification method:** Return the unsupported result through the existing `swap` test hook. Check the message and the untouched original.
- **Fix group:** Voice
- **Independent verifier:** Reliability
- **Final result:** Pending

### SS-037 · P3 · Import drops the HttpOnly flag from cookies

- **Reviewers and original IDs:** CISO (SEC-S4). Source: SEC-S4.
- **Severity:** P3. P3, unchanged.
- **Category:** Credential handling
- **Description:** The flag is lost when cookies are converted for the inspection browser.
- **Files and lines:** `Engine/videoshadows/runtime.py:366-381`; used by `discovery.py` and `downloader.py`
- **Evidence:**
  - Executed (real conversion, made-up cookie): no HttpOnly flag in the result.
- **Reproduction:** Convert an HttpOnly cookie.
- **Expected:** The flag is kept.
- **Actual:** It is dropped. Domain, path and Secure are kept.
- **Customer impact:** A site's scripts can read its session cookie during inspection.
- **Root cause:** The field is not copied.
- **Recommended correction:** Copy the HttpOnly flag.
- **The fix must not:** Do not change domain, path or Secure.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 8f65313, bb2da09
- **Files changed:** `Engine/videoshadows/downloader.py`, `Engine/videoshadows/runtime.py`, `Engine/tests/test_network.py`
- **Regression tests:** test_network.py CookieTests.
- **Verification method:** Convert cookies with and without it.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-038 · P3 · Downloads send the full page address to the media host

- **Reviewers and original IDs:** CISO. Source: SEC-S9 (was CISO concern 1).
- **Severity:** P3. Concern in Round 1. The CISO confirmed it as P3 in cross-examination.
- **Category:** Privacy
- **Description:** The containing page's full address, query included, is sent as the referrer and kept through redirects.
- **Files and lines:** `Engine/videoshadows/discovery.py:238`; `Engine/videoshadows/downloader.py:295, 344, 353`
- **Evidence:**
  - Traced: complete trace. No request was captured.
- **Reproduction:** Download media hosted on another site from a page whose address has a private query.
- **Expected:** Only the origin is sent.
- **Actual:** The full address is sent.
- **Customer impact:** A private query can reach another host.
- **Root cause:** The page address is set as an explicit header.
- **Recommended correction:** Send the origin only in both places. Send nothing when the page is HTTPS and the media is HTTP.
- **The fix must not:** Do not remove the referrer entirely. Do not change `candidate.referer`: `downloader.py:344` reopens that page for fresh cookies.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** bb2da09
- **Files changed:** `Engine/videoshadows/downloader.py`, `Engine/tests/test_network.py`
- **Regression tests:** test_network.py, with loopback servers.
- **Verification method:** Two loopback hosts, a marker query and a redirect. The marker must never reach the media host.
- **Fix group:** Import
- **Independent verifier:** QA
- **Final result:** Pending

### SS-039 · P3 · There is no private way to report a vulnerability

- **Reviewers and original IDs:** CISO (SEC-S5). Source: SEC-S5.
- **Severity:** P3. P3, unchanged.
- **Category:** Security process
- **Description:** There is no `SECURITY.md`. The support link goes to public issues.
- **Files and lines:** Repository root; `Sources/StudioKit/StudioSupport.swift:11`
- **Evidence:**
  - Traced: files read.
- **Reproduction:** Look for a security policy.
- **Expected:** A private route.
- **Actual:** None.
- **Customer impact:** A reporter may have to disclose a problem publicly.
- **Root cause:** The report names no cause beyond the missing file.
- **Recommended correction:** Add supported versions, private advisory instructions and response expectations.
- **The fix must not:** Do not send security reports to public issues.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** cf096fc, 7ff7053
- **Files changed:** `SECURITY.md`, `Sources/Shadowstudio/Workspace.swift`, `Sources/StudioKit/StudioSupport.swift`, `Tests/StudioKitTests/SupportTests.swift`, `scripts/tests/test_documents.py`
- **Regression tests:** test_security_reports_have_a_private_route; supportLinksBelongToTheMergedApplication.
- **Verification method:** Check the file and the Help link.
- **Fix group:** Documentation
- **Independent verifier:** Support
- **Final result:** Pending

### SS-040 · P3 · Removed Import history cannot be erased

- **Reviewers and original IDs:** CISO (SEC-S6). Source: SEC-S6.
- **Severity:** P3. P3, unchanged.
- **Category:** Retention
- **Description:** Remove marks a row as removed and keeps its address and title.
- **Files and lines:** `Engine/videoshadows/storage.py:409-416`; `Sources/VideoShadowsUI/ContentView.swift:81-88`
- **Evidence:**
  - Traced: the only job-row delete belongs to recovery.
- **Reproduction:** Remove an item, then search the database for its address.
- **Expected:** A way to erase it.
- **Actual:** It stays in the library and its backups. The dialog says Remove can be undone.
- **Customer impact:** Viewing and download history remains.
- **Root cause:** No erase action exists.
- **Recommended correction:** Add a confirmed "Erase Removed Items" action that also removes transcripts.
- **The fix must not:** Keep Remove undoable, as the dialog says.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 3cec9b0
- **Files changed:** `Engine/videoshadows/bridge.py`, `Engine/videoshadows/maintenance.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Engine/tests/test_erase.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression tests:** Engine/tests/test_erase.py; removedItemsCanBeErased.
- **Verification method:** Erase, then search the database for a marker address.
- **Fix group:** Import
- **Independent verifier:** Reliability
- **Final result:** Pending

### SS-041 · P3 · Voice packages are installed without hash checks

- **Reviewers and original IDs:** CISO (SEC-S7). Source: SEC-S7.
- **Severity:** P3. P3, unchanged.
- **Category:** Supply chain
- **Description:** Voice packages have exact versions but no hashes.
- **Files and lines:** `Resources/runtime/setup.sh:84`; `Resources/runtime/requirements.txt`
- **Evidence:**
  - Traced: script and requirements read.
- **Reproduction:** Read the install command.
- **Expected:** Hash-locked packages, as the Import engine uses.
- **Actual:** No hashes.
- **Customer impact:** A changed package would not be noticed.
- **Root cause:** Uneven dependency rules.
- **Recommended correction:** Use a hash-locked file.
- **The fix must not:** The PyInstaller half of SEC-S7 is handled in SS-026.
- **Correction status:** Not done. It needs an approved download.
- **Correction commits:** None
- **Files changed:** None
- **Regression tests:** None.
- **Verification method:** Setup must fail when a hash is missing or wrong.
- **Fix group:** Voice
- **Independent verifier:** CTO
- **Final result:** Pending

### SS-042 · P3 · Two links in the bundled privacy document are broken

- **Reviewers and original IDs:** CISO (SEC-S8). Source: SEC-S8.
- **Severity:** P3. P3, unchanged.
- **Category:** Documentation
- **Description:** The document links into a `docs` folder that the bundle does not have.
- **Files and lines:** `Resources/WirePrivacy.md:34`; `scripts/build.sh:27-28`
- **Evidence:**
  - Traced: links compared with the copy step.
- **Reproduction:** Follow the links from the bundled file.
- **Expected:** They open.
- **Actual:** The files are beside it, not in `docs`.
- **Customer impact:** Customers cannot open the recovery and retention guides from there.
- **Root cause:** The build copies the files flat.
- **Recommended correction:** Use sibling links. Fix with SS-022.
- **The fix must not:** Do not add a second copy of the files.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** cf096fc
- **Files changed:** `Resources/PRIVACY.md`, `Resources/WirePrivacy.md`, `scripts/tests/test_documents.py`
- **Regression tests:** test_repository_links_open.
- **Verification method:** Resolve every relative link in the finished bundle.
- **Fix group:** Documentation
- **Independent verifier:** QA
- **Final result:** Pending

### SS-043 · P3 · Go to Timecode rejects a comma decimal

- **Reviewers and original IDs:** QA (QA-S4). Source: QA-S4.
- **Severity:** P3. P3, unchanged. The Chief called the `0x10` part not worth fixing now.
- **Category:** Localization
- **Description:** `4,5` is rejected although Edit shows commas in those regions. `0x10` is read as 16 seconds. `90:00` is rejected.
- **Files and lines:** `Sources/ClipShadows/Models.swift:326-343`
- **Evidence:**
  - Executed (product timecode code in a small program).
- **Reproduction:** Type `4,5` under a German setting.
- **Expected:** It is accepted.
- **Actual:** It is rejected with an error.
- **Customer impact:** Many people cannot type a time the way the app shows it.
- **Root cause:** The reader does not use the region's decimal separator.
- **Recommended correction:** Read seconds with the region's decimal separator, also accept a period, and allow only digits and one separator.
- **The fix must not:** Do not stop accepting a period.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 58e1a3a
- **Files changed:** `Sources/ClipShadows/Models.swift`, `Tests/ClipShadowsTests/TimelineTests.swift`
- **Regression tests:** timecodeFollowsTheRegion.
- **Verification method:** `4,5` and `4.5` under English and German settings. QA also asks to reject `0x10` and `1e3`.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support
- **Final result:** Pending

### SS-044 · P3 · Dated file names use the region's calendar and digits

- **Reviewers and original IDs:** QA (QA-S5). Source: QA-S5.
- **Severity:** P3. P3, unchanged.
- **Category:** Localization
- **Description:** The date format has no fixed locale in two places.
- **Files and lines:** `Sources/StreamShadows/Services/LocalRecorder.swift:195-203`; `Sources/WireShadows/ResearchPackage.swift:9-14`
- **Evidence:**
  - Executed (format only, five regions): 2569 in Thai, and other digits with a different year in Arabic and Persian. No full recording was run.
- **Reproduction:** Format a name under Thai and Arabic settings.
- **Expected:** The same name as in English.
- **Actual:** A different year or digits.
- **Customer impact:** Recordings sort incorrectly and names differ between Macs.
- **Root cause:** No fixed locale. Capture already fixes its calendar.
- **Recommended correction:** Use `en_US_POSIX` for both.
- **The fix must not:** Change file names only.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 8110f37, c6f49d3
- **Files changed:** `Sources/StreamShadows/Services/LocalRecorder.swift`, `Sources/WireShadows/ResearchPackage.swift`, `Tests/StreamShadowsTests/StreamShadowsTests.swift`
- **Regression tests:** testRecordingNamesDoNotFollowTheRegion (Stream); datedFolderNamesAreTheSameEverywhere (Wire).
- **Verification method:** Create a name under Thai and Arabic settings and require the English result.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** Reliability
- **Final result:** Pending

### SS-045 · P3 · Weather cuts off decimals and always uses American units

- **Reviewers and original IDs:** QA (QA-S6). Source: QA-S6.
- **Severity:** P3. P3, unchanged.
- **Category:** Incorrect result
- **Description:** 69.9 shows as 69, while the change check rounds it to 70. Units are always °F and mph.
- **Files and lines:** `Sources/WireShadows/WeatherClient.swift:72-73`
- **Evidence:**
  - Traced: complete trace. Not executed.
- **Reproduction:** Format 69.9.
- **Expected:** 70, in the region's units.
- **Actual:** 69°F.
- **Customer impact:** Readings are up to one degree off, and most regions see unfamiliar units.
- **Root cause:** The conversion to a whole number drops the fraction.
- **Recommended correction:** Round the displayed values and format them for the region.
- **The fix must not:** Keep the change check consistent with what is shown.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 368c22b
- **Files changed:** `Sources/WireShadows/WeatherClient.swift`
- **Regression tests:** weatherRoundsAndUsesTheRegionsUnits.
- **Verification method:** 69.9, -0.6 and a metric region.
- **Fix group:** Wire
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-046 · P3 · Settings in Capture opens a window with one button

- **Reviewers and original IDs:** UX (UX-S4), Support (CX-S8). Source: UX-S4, CX-S8.
- **Severity:** P3. P3 from both, unchanged. Upheld by Accessibility and Product.
- **Category:** Settings
- **Description:** The rail gear and ⌘, open a window whose only button opens the real settings.
- **Files and lines:** `Sources/Shadowstudio/Workspace.swift:346-359`; `Sources/Shadowstudio/StudioSurface.swift:37`
- **Evidence:**
  - Traced: neither reviewer photographed the window.
- **Reproduction:** In Capture, click the rail gear.
- **Expected:** Capture settings.
- **Actual:** A window with "Capture Settings…".
- **Customer impact:** An extra step that looks unfinished.
- **Root cause:** Capture kept its own settings window.
- **Recommended correction:** Make the gear and ⌘, open Capture settings directly.
- **The fix must not:** Handle a Settings window already open when the room changes. One combined Settings window is an enhancement, not this fix.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 69b0247
- **Files changed:** `Sources/Shadowstudio/StudioSurface.swift`, `Sources/Shadowstudio/Workspace.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression tests:** captureSettingsOpenDirectly, sharedSettingsWindowClosesWhenTheRoomBecomesCapture.
- **Verification method:** Open Settings from each room and require that room's controls.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA
- **Final result:** Pending

### SS-047 · P3 · The inspector shortcut differs between rooms

- **Reviewers and original IDs:** UX (UX-S6). Source: UX-S6 (inspector part).
- **Severity:** P3. P3, unchanged. Product split off the ⌘K part as P4, and the Chief agreed.
- **Category:** Shortcuts
- **Description:** Import and Stream use ⌥⌘I. Edit uses ⌥⌘2. Wire uses ⌃⌘I.
- **Files and lines:** `Sources/ClipShadows/EditorCommands.swift:56-61`; `Sources/WireShadows/ContentView.swift:228`; compare `Sources/VideoShadowsUI/Commands.swift:74`, `Sources/StreamShadows/StreamShadowsApp.swift:81` and `Sources/VoiceShadows/VoiceShadowsApp.swift:155-159`
- **Evidence:**
  - Traced: shortcuts read.
- **Reproduction:** Press ⌥⌘I in each room.
- **Expected:** The inspector toggles.
- **Actual:** It does not in Edit and Wire.
- **Customer impact:** Muscle memory fails.
- **Root cause:** Inherited shortcuts.
- **Recommended correction:** Add ⌥⌘I in Edit and Wire. Update help and guide text.
- **The fix must not:** Keep the existing shortcuts too. ⌥⌘2 belongs to a sensible 1, 2, 3 set.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** c0ccabb, d1bff68
- **Files changed:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/WorkspaceSheets.swift`, `Sources/WireShadows/App.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/GuideView.swift`, `Sources/WireShadows/StoryInspector.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Regression tests:** inspectorShortcutMatchesTheOtherRooms, aHiddenEditorLeavesTheInspectorKeyToOtherRooms (Edit); everyListedShortcutHasACommand (Wire).
- **Verification method:** Require the same key for each room's inspector command.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support
- **Final result:** Pending
- **Note:** UX counted Voice as a matching inspector toggle. Product said Voice's command opens Clip Details and moves to the Clips tab. The source agrees with Product.

### SS-048 · P3 · Old product names and versions appear to customers

- **Reviewers and original IDs:** UX (UX-S7), Product (CPO-S5), Support (CX-S6). The CTO added Wire's old version in cross-examination. The Chief listed old names as a preference. Source: UX-S7, CPO-S5, CX-S6; CTO cross-examination (part); CARO preference.
- **Severity:** P3. P3 from all three, unchanged.
- **Category:** Wording
- **Description:** Messages, tooltips, folders and backups use VideoShadows, WireShadows and ClipShadows. Wire shows "WireShadows 1.8.1" and sends it as its web identity. Capture's About panel says "By ShadowCode". The Guide mentions "the R28 source preview".
- **Files and lines:** Import: `Sources/VideoShadowsCore/EngineClient.swift:15-16, 280, 533`, `Sources/VideoShadowsCore/Models.swift:71`, `Sources/VideoShadowsUI/SettingsView.swift:338-368`, `Sources/VideoShadowsUI/AppModel.swift:288`. Wire (`Sources/WireShadows/`): `ContentView.swift:174`, `GuideView.swift:35, 75, 138`, `SettingsView.swift:174, 321`, `APIContract.swift:4`, `Models.swift:182`. Voice: `Sources/VoiceShadows/SpeechView.swift:472`, `Sources/VoiceShadows/WorkspaceStore.swift:238`. Edit and Capture: `Sources/ClipShadows/ProjectPackage.swift:20, 56`, `Sources/SnapShadows/App/AppDelegate.swift:334`. Stream: `Sources/StreamShadows/UI/Components/UplinkDiagnostics.swift:148`. Docs: `docs/Guide.md:69`.
- **Evidence:**
  - Traced: text read by each reviewer.
  - Executed (packaged probe; image viewed by UX and Product): Import shows a VideoShadows downloads folder.
- **Reproduction:** Read Import's save location, or hover over Wire's Guide button.
- **Expected:** Shadow Studio and room names.
- **Actual:** Names of apps the customer may never have owned.
- **Customer impact:** An error naming an unknown product confuses people already in trouble.
- **Root cause:** Text carried over in the merge.
- **Recommended correction:** Change display text and new default names only. Show Studio's version in Wire. Each group edits the strings in its own files.
- **The fix must not:** Keep identifiers, existing folders, file formats, migration wording, the API contract version and stored migration fields.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** dbf3f27, 444efe9, eeb832a, f4ed5a1, 3ed3416, 982cb7d, 63aaf93
- **Files changed:** `Engine/videoshadows/bridge.py`, `Resources/runtime/engine.py`, `Resources/runtime/setup.sh`, `Sources/ClipShadows/ProjectPackage.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/StreamShadows/UI/Components/UplinkDiagnostics.swift`, `Sources/StreamShadows/ViewModels/StudioWorkspace.swift`, `Sources/VideoShadows/VideoShadowsApp.swift`, `Sources/VideoShadowsCore/EngineClient.swift`, `Sources/VideoShadowsCore/Models.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Sources/VoiceShadows/EngineWorker.swift`, `Sources/VoiceShadows/SpeechView.swift`, `Sources/VoiceShadows/StudioSession.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Sources/WireShadows/FeedList.swift`, `Sources/WireShadows/FeedListView.swift`, `Sources/WireShadows/HermesClient.swift`, `Sources/WireShadows/ReadingDigest.swift`, `Engine/tests/test_names.py`, `Tests/VideoShadowsUITests/ProductNameTests.swift`
- **Regression tests:** ProductNameTests (scans every room); test_names.py; oldProductNamesAreNotShown (one in Wire, one in Edit).
- **Verification method:** Scan displayed text for the six old names, with an allowlist for import and migration wording.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-049 · P3 · A 35 MB library ships that nothing uses

- **Reviewers and original IDs:** Performance (PERF-S2). Source: PERF-S2.
- **Severity:** P3. P3, unchanged. Reliability upheld it as safe.
- **Category:** Installed size
- **Description:** `libonnxruntime.1.32.0.dylib` is collected but not loaded.
- **Files and lines:** `Engine/packaging/engine.spec:22-25`
- **Evidence:**
  - Measured (bundle): 35.1 MB, or 9.6 MB compressed.
  - Executed (Performance): speech detection ran on a copy with the file removed.
  - Measured (Reliability): the Python module links only to system libraries.
- **Reproduction:** Look for the file in the bundled engine.
- **Expected:** Only files the engine loads.
- **Actual:** The file ships.
- **Customer impact:** About 4% of every download.
- **Root cause:** Packaging collects everything in the package.
- **Recommended correction:** Exclude only `onnxruntime/capi/libonnxruntime.*.dylib` in `needed()`, before signing.
- **The fix must not:** Never delete it from a signed app. Keep the Python module, the voice-detection model and the licence notices.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** f20266a
- **Files changed:** `Engine/packaging/engine.spec`, `scripts/verify-engine.py`
- **Regression tests:** scripts/verify-engine.py.
- **Verification method:** The packaged-engine check fails if the file is present, and speech detection still runs. Repeat after each onnxruntime upgrade.
- **Fix group:** Build and packaging
- **Independent verifier:** CTO
- **Final result:** Pending

### SS-050 · P3 · Import does not prevent idle sleep during downloads

- **Reviewers and original IDs:** Reliability (SRE-S5). Source: SRE-S5.
- **Severity:** P3. P3, unchanged. QA upheld it and widened the scope.
- **Category:** Lifecycle
- **Description:** Neither the queue nor Quick Download holds a sleep activity.
- **Files and lines:** `Sources/VideoShadowsUI/AppModel.swift:564, 651-654`
- **Evidence:**
  - Traced: a search found none in Import or its engine.
- **Reproduction:** Start a long queue and leave the Mac idle.
- **Expected:** The queue finishes.
- **Actual:** It can pause when the Mac sleeps. Retries may recover it.
- **Customer impact:** Long downloads can stall.
- **Root cause:** The protection used by Stream and Capture is absent.
- **Recommended correction:** Hold an idle-sleep activity while either kind of download runs. Share one helper with SS-051.
- **The fix must not:** A fix in `runQueue` alone would miss Quick Download. End the activity on cancellation and engine exit.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 8af2385
- **Files changed:** `Sources/VideoShadowsUI/AppModel.swift`, `Tests/VideoShadowsUITests/ImportJobTests.swift`
- **Regression tests:** ImportJobTests (two kinds of job, seven endings each).
- **Verification method:** Inject the activity, start and fail each kind of download, and require equal begin and end counts.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-051 · P3 · Edit export allows idle sleep

- **Reviewers and original IDs:** QA (cross-examination). Source: QA cross-examination (no ID).
- **Severity:** P3. P3, raised in cross-examination. No other reviewer examined it.
- **Category:** Lifecycle
- **Description:** No file in Edit takes a sleep activity.
- **Files and lines:** `Sources/ClipShadows/` (whole folder searched)
- **Evidence:**
  - Traced.
- **Reproduction:** Start a long export and leave the Mac idle.
- **Expected:** The Mac stays awake until the export ends.
- **Actual:** Nothing prevents idle sleep.
- **Customer impact:** A long export can be interrupted.
- **Root cause:** The protection used by Stream and Capture is absent.
- **Recommended correction:** Use the same helper as SS-050.
- **The fix must not:** End it on failure and cancel.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 3cc0beb
- **Files changed:** `Sources/ClipShadows/EditorExport.swift`, `Tests/ClipShadowsTests/JobResultTests.swift`
- **Regression tests:** exportsSpeakOnceAndLetTheMacSleepAgain.
- **Verification method:** Equal begin and end counts for export success, failure and cancel.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Reliability
- **Final result:** Pending

### SS-052 · P3 · Edit's stall check counts time asleep

- **Reviewers and original IDs:** QA (cross-examination). Source: QA cross-examination (no ID).
- **Severity:** P3. P3, raised in cross-examination. No other reviewer examined it.
- **Category:** Reliability
- **Description:** The two-minute limit uses a clock that runs during sleep, so a healthy export can end on wake.
- **Files and lines:** `Sources/ClipShadows/SampleReads.swift:74, 104-116`
- **Evidence:**
  - Traced: it is a race and will not happen on every wake.
- **Reproduction:** Sleep for more than two minutes during an export.
- **Expected:** The export continues.
- **Actual:** It can end with "The encoder stopped responding."
- **Customer impact:** A healthy export is lost.
- **Root cause:** `ContinuousClock` includes sleep.
- **Recommended correction:** Use a clock that pauses during sleep.
- **The fix must not:** Keep the two-minute limit for real stalls.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** a1ff0f1
- **Files changed:** `Sources/ClipShadows/SampleReads.swift`, `Tests/ClipShadowsTests/PoolTests.swift`
- **Regression tests:** theStallClockPausesDuringSleep, timeAsleepIsNotAStall.
- **Verification method:** Inject the clock into `ReaderWatch`, advance suspended time and require no cancellation.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Performance
- **Final result:** Pending

### SS-053 · P3 · ⌘⌫ does nothing in the capture preview

- **Reviewers and original IDs:** Accessibility (A11Y-S4). Source: A11Y-S4.
- **Severity:** P3. P3, unchanged.
- **Category:** Keyboard
- **Description:** The button accepts only 0x08. A real Delete key sends 0x7F.
- **Files and lines:** `Sources/SnapShadows/Features/Preview/PreviewWindow.swift:316`
- **Evidence:**
  - Executed (fixture with the same declaration, not the product).
- **Reproduction:** Press ⌘⌫ in the preview.
- **Expected:** The confirmation opens, as the tooltip says.
- **Actual:** Nothing.
- **Customer impact:** A documented key is dead. The button itself works.
- **Root cause:** SwiftUI's `.delete` is not the character the Delete key sends.
- **Recommended correction:** Handle the real Delete key in the window, or use a menu command.
- **The fix must not:** It must yield while text is being edited. Keep the confirmation.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** f4ed5a1
- **Files changed:** `Sources/SnapShadows/Features/Preview/PreviewWindow.swift`, `Tests/SnapShadowsTests/AccessTests.swift`
- **Regression tests:** testCommandDeleteAsksBeforeMovingThePreviewToTheTrash.
- **Verification method:** Send the real key event to the hosted preview.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** UX
- **Final result:** Pending

### SS-054 · P3 · The capture card closes before a VoiceOver user can reach it

- **Reviewers and original IDs:** Accessibility (A11Y-S5). Source: A11Y-S5.
- **Severity:** P3. P3, unchanged.
- **Category:** Timing
- **Description:** It closes after 8 seconds. Hover and keyboard focus pause it, but a VoiceOver cursor does not.
- **Files and lines:** `Sources/SnapShadows/Features/Preview/QuickPreview.swift:124`
- **Evidence:**
  - Traced.
- **Reproduction:** Take a capture with VoiceOver on.
- **Expected:** Enough time to reach the card.
- **Actual:** 8 seconds.
- **Customer impact:** The same actions remain in the popover.
- **Root cause:** The panel is non-activating and outside window cycling.
- **Recommended correction:** Keep the card open while VoiceOver is running, or make the time adjustable.
- **The fix must not:** Keep the existing pauses for hover, focus and delete confirmation.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** f4ed5a1
- **Files changed:** `Sources/SnapShadows/Features/Preview/QuickPreview.swift`, `Tests/SnapShadowsTests/AccessTests.swift`
- **Regression tests:** testCaptureCardWaitsForVoiceOver.
- **Verification method:** Inject the VoiceOver state and require that no dismissal is scheduled.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support
- **Final result:** Pending

### SS-055 · P3 · Moving a capture region does not speak its position

- **Reviewers and original IDs:** Accessibility (A11Y-S6). Source: A11Y-S6.
- **Severity:** P3. P3, unchanged.
- **Category:** Accessibility values
- **Description:** The value holds only the size, so a move posts the same text.
- **Files and lines:** `Sources/SnapShadows/Features/Selection/SelectionOverlay.swift:130`
- **Evidence:**
  - Traced.
- **Reproduction:** Move the region with an arrow key.
- **Expected:** The new position is in the value.
- **Actual:** The value does not change.
- **Customer impact:** A blind user cannot tell where the region is.
- **Root cause:** Position is not in the value.
- **Recommended correction:** Include left and top position after a move.
- **The fix must not:** Keep the size.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** ebf9739
- **Files changed:** `Sources/SnapShadows/Features/Selection/SelectionOverlay.swift`, `Tests/SnapShadowsTests/SelectionOverlayTests.swift`
- **Regression tests:** testMovingTheRegionSpeaksItsNewPositionAndKeepsItsSize.
- **Verification method:** Move by an arrow key and require that the value changes.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA
- **Final result:** Pending

### SS-056 · P3 · Three Wire text colours are just below the contrast limit

- **Reviewers and original IDs:** Accessibility. Source: A11Y concern 4.
- **Severity:** P3. Concern in Round 1. Accessibility confirmed it as P3 in cross-examination.
- **Category:** Contrast
- **Description:** Success, danger and warning inks fail on some Wire backgrounds.
- **Files and lines:** `Sources/WireShadows/Theme.swift:40-51`
- **Evidence:**
  - Measured (computed): success 4.40 on white and 4.25 on paper, danger 4.09 on dark cards, warning 4.40 on #ECECEC.
- **Reproduction:** Compute the ratios.
- **Expected:** 4.5:1.
- **Actual:** 4.09 to 4.40:1.
- **Customer impact:** Status text is slightly hard to read.
- **Root cause:** Wire keeps its own inks.
- **Recommended correction:** Point these three names at the shared inks.
- **The fix must not:** No other Wire colour needs to change.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 9be320f
- **Files changed:** `Sources/WireShadows/StoryInspector.swift`, `Sources/WireShadows/Theme.swift`
- **Regression tests:** statusColoursReadOnEveryWireBackground, theInspectorPlaceholderReads.
- **Verification method:** The shared ink contrast test, on Wire's real backgrounds.
- **Fix group:** Wire
- **Independent verifier:** UX
- **Final result:** Pending

### SS-057 · P3 · The setup guide leaves out large downloads and tools

- **Reviewers and original IDs:** Product (CPO-S4). Source: CPO-S4.
- **Severity:** P3. P3, unchanged. Upheld by Support.
- **Category:** Expectations
- **Description:** The Guide does not mention uv, Terminal, the download of up to about 5 GB, the JavaScript tool for some sites or Python for Wire recovery.
- **Files and lines:** `docs/Guide.md:5-14`; compare `Sources/VoiceShadows/StudioSettings.swift:173-201` and `Sources/VideoShadowsUI/SettingsView.swift:234, 254`
- **Evidence:**
  - Traced: Guide compared with settings.
- **Reproduction:** Read "Set up a preview", then open those settings.
- **Expected:** The cost is stated first.
- **Actual:** People find it inside each room.
- **Customer impact:** Unexpected downloads and abandoned setup.
- **Root cause:** The setup text covers FFmpeg only.
- **Recommended correction:** Add a short table of features, tools and download sizes, linked to real steps.
- **The fix must not:** If SS-021 removes the Python need, do not list it.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** cf096fc, 63aaf93, 41acb81
- **Files changed:** `docs/Guide.md`, `scripts/tests/test_documents.py`
- **Regression tests:** test_documents, including test_guide_lists_the_tools_that_settings_ask_for.
- **Verification method:** A documentation check for every external tool named in settings.
- **Fix group:** Documentation
- **Independent verifier:** QA
- **Final result:** Pending

### SS-058 · P3 · The voice setup script uses the old app's folder and name

- **Reviewers and original IDs:** Product (CPO-S6), Chief (CARO-S8). Source: CPO-S6, CARO-S8.
- **Severity:** P3. P3 from both, unchanged. Support and the Chief called them duplicates.
- **Category:** Voice setup
- **Description:** A script run by hand installs to `VoiceShadows/Runtime`. Studio looks in `Shadowstudio/Voice/Runtime`. The closing message says "Return to VoiceShadows".
- **Files and lines:** `Resources/runtime/setup.sh:10-13, 120-121`; lookup at `Sources/VoiceShadows/StudioLocations.swift:51, 71, 89`
- **Evidence:**
  - Traced: script read, not run. The command copied from the app passes the right folder.
- **Reproduction:** Read the bundled script's default folder.
- **Expected:** Studio's folder and name.
- **Actual:** The old app's.
- **Customer impact:** A run by hand can put up to about 5 GB where Studio will not find it.
- **Root cause:** The script was not updated.
- **Recommended correction:** Change the default folder and the closing messages.
- **The fix must not:** Do not change the lookup in the app or the command that passes the folder.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** eeb832a
- **Files changed:** `Resources/runtime/engine.py`, `Resources/runtime/setup.sh`, `Tests/VoiceShadowsTests/SetupScriptTests.swift`
- **Regression tests:** bundledSetupScriptUsesStudiosRuntimeFolder.
- **Verification method:** Compare the script's bundled default with the app's runtime location.
- **Fix group:** Voice
- **Independent verifier:** Reliability
- **Final result:** Pending
- **Note:** Support said the folder at line 13 must stay unless the app's lookup changes. The source shows the lookup already differs, so the folder must change.

### SS-059 · P3 · Wire's Help shortcut does nothing

- **Reviewers and original IDs:** Product (CPO-S7). Source: CPO-S7.
- **Severity:** P3. P3, unchanged. Upheld by UX and Support.
- **Category:** Discoverability
- **Description:** Wire's guide lists ⌘/, but only Edit has that command.
- **Files and lines:** `Sources/WireShadows/GuideView.swift:98`; `Sources/ClipShadows/EditorCommands.swift:132`; `Sources/Shadowstudio/Workspace.swift:338-342`
- **Evidence:**
  - Traced: not pressed in a running app.
- **Reproduction:** Press ⌘/ in Wire.
- **Expected:** Help opens.
- **Actual:** Nothing.
- **Customer impact:** People seeking help follow an instruction that fails.
- **Root cause:** The old command was removed and the guide was not updated.
- **Recommended correction:** Bind it to the Wire guide in Wire's own commands. UX says this is safe, because commands are swapped by room.
- **The fix must not:** Do not leave two bindings in Edit. UX prefers this to removing the row.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** d1bff68, f665608
- **Files changed:** `Sources/WireShadows/App.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/GuideView.swift`, `Sources/WireShadows/StoryInspector.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`
- **Regression tests:** everyListedShortcutHasACommand.
- **Verification method:** Check every listed Wire shortcut against its active commands.
- **Fix group:** Wire
- **Independent verifier:** QA
- **Final result:** Pending

### SS-060 · P3 · "Wire Help" opens an empty window before Wire is opened

- **Reviewers and original IDs:** Chief (CARO-S7). Source: CARO-S7.
- **Severity:** P3. P3, unchanged.
- **Category:** Navigation
- **Description:** The window's content is empty until Wire loads.
- **Files and lines:** `Sources/Shadowstudio/Workspace.swift:278`
- **Evidence:**
  - Executed (replica app, not the product): macOS lists such a window in the Window menu.
  - Traced: the empty content in Studio.
- **Reproduction:** On a fresh launch choose Window › Wire Help.
- **Expected:** The guide.
- **Actual:** An empty window.
- **Customer impact:** Help looks broken.
- **Root cause:** The content is optional and depends on Wire.
- **Recommended correction:** Load the guide without Wire, or hide the item until it is usable.
- **The fix must not:** Do not leave the menu item leading to an empty window.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 69b0247
- **Files changed:** `Sources/Shadowstudio/Workspace.swift`, `Sources/WireShadows/App.swift`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression tests:** wireHelpHasContentBeforeWireOpens.
- **Verification method:** Open it from the menu on a fresh launch.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Product
- **Final result:** Pending

### SS-061 · P3 · Some Edit errors give no next step

- **Reviewers and original IDs:** Support (CX-S7). Source: CX-S7.
- **Severity:** P3. P3, unchanged.
- **Category:** Errors
- **Description:** Messages such as "Cannot configure the video writer." stop at the problem.
- **Files and lines:** `Sources/ClipShadows/AudioAnalysis.swift:40, 87, 100`; `Sources/ClipShadows/HardwareExporter.swift:226, 256, 286, 313, 342, 347, 393`; `Sources/ClipShadows/ProjectLibrary.swift:63-92`
- **Evidence:**
  - Traced: text read.
- **Reproduction:** Read the listed messages.
- **Expected:** What happened and what to do.
- **Actual:** Only what happened.
- **Customer impact:** People do not know what to try.
- **Root cause:** Uneven wording; nearby messages already meet the standard.
- **Recommended correction:** Add one action to each group: try another format, check space, or open the previous save.
- **The fix must not:** Do not give advice that does not fit the cause.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** f5e84cb, a4b39de
- **Files changed:** `Sources/ClipShadows/AudioAnalysis.swift`, `Sources/ClipShadows/CompositionBuilder.swift`, `Sources/ClipShadows/EditorImport.swift`, `Sources/ClipShadows/EditorSmartTools.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/HardwareExporter.swift`, `Sources/ClipShadows/ImportBatch.swift`, `Sources/ClipShadows/Models.swift`, `Sources/ClipShadows/ProjectLibrary.swift`, `Sources/ClipShadows/ProjectPackage.swift`, `Sources/ClipShadows/SampleProject.swift`, `Sources/ClipShadows/SmartAutoTools.swift`, `Sources/ClipShadows/StagingLedger.swift`, `Sources/ClipShadows/VideoCompositor.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Regression tests:** WordingTests: everyErrorSaysWhatToDo, damagedProjectsAndPackagesNameTheRightRecovery.
- **Verification method:** Require a next step in every error of these types.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Product
- **Final result:** Pending

### SS-062 · P3 · The Import engine keeps unused Qt and Linux code

- **Reviewers and original IDs:** CTO (cross-examination). Source: CTO cross-examination (no ID).
- **Severity:** P3. P3, raised in cross-examination. No other reviewer examined it.
- **Category:** Dead code
- **Description:** An audio function has no caller, and diagnostics look for PySide6.
- **Files and lines:** `Engine/videoshadows/runtime.py:171, 280-286`
- **Evidence:**
  - Traced.
- **Reproduction:** Search for callers of the audio function.
- **Expected:** No unused code.
- **Actual:** It is still there.
- **Customer impact:** Misleading diagnostics and extra code.
- **Root cause:** Left over from the separate app.
- **Recommended correction:** Remove the function and the PySide6 check.
- **The fix must not:** Do not change the API contract version or stored migration fields without checking who reads them.
- **Correction status:** Partly done, by design. The completed part awaits independent verification.
- **Correction commits:** b666a67
- **Files changed:** `Engine/videoshadows/runtime.py`, `Engine/tests/test_report.py`
- **Regression tests:** DiagnosticsTests.
- **Verification method:** No test was named. Records suggestion: the ported engine tests pass and diagnostics do not name PySide6.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

### SS-063 · P4 · The resampling test checks unused code

- **Reviewers and original IDs:** Principal Engineer (PSE-S3). Source: PSE-S3.
- **Severity:** P4. P4, unchanged. Upheld by CTO and Performance. The Chief called it a tidy-up only.
- **Category:** Hygiene
- **Description:** `resampleStereo` has no production caller. Only the test uses it.
- **Files and lines:** `Sources/StreamShadows/Services/AudioMixer.swift:702`; `Tests/StreamShadowsTests/StreamShadowsTests.swift:300`
- **Evidence:**
  - Traced: caller search.
- **Reproduction:** Search for callers.
- **Expected:** The test covers the production resampler.
- **Actual:** It covers unused code.
- **Customer impact:** The production resampler is not covered by that test.
- **Root cause:** The mixer uses `StereoStreamResampler` instead.
- **Recommended correction:** Point the test at `StereoStreamResampler`, then delete the function.
- **The fix must not:** Move the test before deleting.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** bb6bed8
- **Files changed:** `Sources/StreamShadows/Services/AudioMixer.swift`, `Tests/StreamShadowsTests/StreamShadowsTests.swift`
- **Regression tests:** testAudioResampling44100To48000.
- **Verification method:** The moved test.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** CTO
- **Final result:** Pending

### SS-064 · P2 · Edit timeline does not scroll back to the playhead at the app's design version

- **Reviewers and original IDs:** None. Found in the correction phase, when the interface tests first ran at design version 15.0 (work on SS-028).
- **Severity:** P2, set by the coordinator.
- **Category:** Broken behaviour
- **Description:** In some cases the timeline ignores a request to show the playhead again. This is an app fault, not a test fault.
- **Files and lines:** `Sources/ClipShadows/TimelineView.swift`
- **Evidence:**
  - Executed: three interface tests failed at design version 15.0. All three passed at 27.0.
  - Executed (small separate program): a repeated scroll request is ignored at 15.0 and followed at 27.0.
- **Reproduction:** In Edit, go to the end. Widen the window, narrow it again, then go to the end.
- **Expected:** The timeline shows the playhead.
- **Actual:** The timeline does not move.
- **Customer impact:** The customer loses sight of the playhead after a resize.
- **Root cause:** At 15.0, SwiftUI ignores a scroll request equal to the last one unless the person scrolled in between. A resize does not count as the person scrolling.
- **Recommended correction:** Make each repeated request differ, so that it is always followed.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 2159f65
- **Files changed:** `Sources/ClipShadows/TimelineView.swift`, `Tests/ClipShadowsTests/InterfaceTests.swift`
- **Regression tests:** goingToTheEndAfterAResizeRevealsThePlayhead; also repeatingTimecodeAfterPanningRevealsTheSameFrame and zoomedTimelineFollowsLongJumps.
- **Verification method:** Run `scripts/test-interface.sh`, which uses design version 15.0. Repeat the reproduction by hand.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Performance
- **Final result:** Pending

### SS-065 · P2 · Import preview images are cut off at 4,000 characters

- **Reviewers and original IDs:** None. Found in the correction phase.
- **Severity:** P2, set by the coordinator.
- **Category:** Broken feature
- **Description:** Import sends a preview image to the app as text. Every text value is cut at 4,000 characters, so a larger image arrives incomplete.
- **Files and lines:** `Engine/videoshadows/bridge.py`
- **Evidence:**
  - Executed (loopback server, real engine): 3,000 of 300,000 bytes arrived, and the last pixel was wrong.
- **Reproduction:** Inspect a page whose preview image is larger than about 3,000 bytes.
- **Expected:** The whole image.
- **Actual:** Only the first part of the image data.
- **Customer impact:** Preview images are damaged or missing.
- **Root cause:** One length limit for all text also applied to image data.
- **Recommended correction:** Exempt only the image, and give it its own limit.
- **The fix must not:** No reviewer set a limit. The engineer kept the 4,000 limit for errors, titles and logs.
- **Correction status:** Corrected, awaiting independent verification.
- **Correction commits:** 9090bc1, 4c3c138
- **Files changed:** `Engine/videoshadows/bridge.py`, `Engine/tests/test_preview.py`, `Tests/VideoShadowsUITests/ImportPreviewTests.swift`, `Tests/VideoShadowsUITests/LibraryRestoreTests.swift`
- **Regression tests:** Engine/tests/test_preview.py; aPreviewArrivesWholeAndDecodes.
- **Verification method:** Send images on both sides of the 2 MB limit through the real engine and decode them in the app.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Final result:** Pending

## 4. Enhancements

These do not block release.

| ID | Raised by | Item |
|---|---|---|
| E-1 | CTO | Check how often Import needs the bundled browser. Its Playwright folder is 365 MB. |
| E-2 | CTO | Split `RTMPStreamer`, `StreamViewModel` and the Voice `WorkspaceStore` along existing seams when they next change. The Principal Engineer and the Chief see no benefit in splitting for size alone. |
| E-3 | Principal Engineer | Use typed values for Wire story data at the group-repair and editorial boundaries, when that code next changes. |
| E-4 | CISO | Hide all of Wire's bridge token by default. It shows the last six characters. |
| E-5 | CISO | Delete clipboard-only screenshots when the preview closes. Settings already discloses the temporary files. |
| E-6 | CISO | Pass agent prompts through standard input where supported. The current exposure is disclosed. |
| E-7 | QA | Accept minutes and decimal seconds together in Go to Timecode, such as `1:30.5`. |
| E-8 | UX | One app-wide appearance setting, with an optional dark Edit. |
| E-9 | UX, Support | One Settings window with a section per room. Product rated it P4. |
| E-10 | UX | Show one message in an empty Wire, not three empty panels. |
| E-11 | UX | Use a grid in Capture, which leaves most of a wide window blank. |
| E-12 | Performance | Strip local symbols from the main program and keep a separate symbol file. It would shrink from 40.9 to 14.5 MB. |
| E-13 | Performance | Leave out the browser package's 3 MB video tool and 4 MB viewer, if a test confirms they are unused. |
| E-14 | Reliability | Use one shared interrupted-work pattern across Voice, Capture and Stream. |
| E-15 | Accessibility | Let the room rail follow a larger text size. It is fixed at 11 pt. |
| E-16 | Accessibility | Announce the countdown before a recording. |
| E-17 | Accessibility | Announce "Copied selection" and "Saved" in Crop, using the announcer from SS-010. |
| E-18 | Product | Lead the README with the capture, edit and share workflow. The Chief calls README order a matter of taste. |
| E-19 | Product, Support | Offer a guided installation for FFmpeg from one place, and a guided installer for the voice engine. |
| E-20 | Product | Add an optional update check once public builds exist. |
| E-21 | Product | Publish a notarized build. README states that none is offered. The gate in SS-025 applies first. |
| E-22 | Product | Bundle a short offline guide that matches the installed version. |
| E-23 | Support | Give Remove on a watched source an undo (`Sources/VideoShadowsUI/SettingsView.swift:188`). |
| E-24 | Support | Use simpler words in Wire's backup text, such as "other apps" for "consumers and other writers". |
| E-25 | Support | When Quit is refused, name the exact task and link to it. |
| E-26 | Chief | Add a Back Up Library action that needs no Terminal. |
| E-27 | Chief | Publish the 616 MB app size and its main contributors, so growth is noticed. |
| E-28 | Support; re-rated P4 by UX and the Chief | Turn on "Review preflight before going live" by default. It is a separate decision. It adds a step to every start, affects existing users who never touched the switch, and breaks a passing test. |

## 5. Preferences

Matters of taste or direction. None is a defect.

| ID | Raised by | Item |
|---|---|---|
| P-1 | CTO | Drop the 15% source reduction target. The Chief agrees that line counts are taste. |
| P-2 | CTO | Stop using the original repositories as build inputs. Keep them as history. The build part is SS-026. |
| P-3 | UX | Wire calls the setting "Theme". The other rooms say "Appearance". |
| P-4 | UX | Purple marks the rail while selections use the Mac's accent. The Chief calls this taste. |
| P-5 | UX; re-rated P4 by Product and the Chief | ⌘K means Quick Actions in Stream, Mark All as Read in Wire and Crop in a capture preview. Product says not to move Wire's without a customer reason. |
| P-6 | Product | Decide how much of Wire belongs in a creator's studio. |
| P-7 | Performance | Considered and rejected by the reviewer: changing the Import engine's half-second check, and moving Voice library saves off the main thread. |
| P-8 | Reliability | Force casts in Wire were reviewed. No reachable crash was found. |

## 6. Unverified concerns

Nobody has confirmed these. They must not be counted as defects or as passes.

| ID | Raised by | Item |
|---|---|---|
| U-1 | CTO; ruled on by the Chief | GPL obligations for x264 and x265 need a qualified review. Whether they can ship at all is open. See SS-025. |
| U-2 | CTO | Wire is the only module outside Swift 6 mode and has 13 `@unchecked Sendable` uses. No race was found. |
| U-3 | CTO | No supported range of FFmpeg versions is defined for Stream. |
| U-4 | CTO | The bundled Chromium ages between releases and has no separate update path. |
| U-5 | Principal Engineer | Not all 51 `@unchecked Sendable` types were checked. A Thread Sanitizer run over Stream and Capture tests would settle it. |
| U-6 | Principal Engineer (cross-examination) | macOS may gate behaviour other than control style on the SDK stamp. The effects are not listed. |
| U-7 | CISO | Public pages can list media links to local-network addresses. Import does not filter them, but the user must queue the item. |
| U-8 | CISO | The engine's unsigned executable memory entitlement may be wider than needed. Test each nested program with JIT alone. |
| U-9 | CISO | Keychain items ask for device-only protection but do not select the data protection keychain, so it may not apply. The CISO later confirmed they are not marked for iCloud sync. |
| U-10 | QA | Typing slowly in a caption or photo duration field may create several undo steps. |
| U-11 | QA | Replacing an installed copy was not exercised. The two signed-update tests did not run. |
| U-12 | Performance; Accessibility for the slider | The effect of SS-011's fix on VoiceOver adjustment, and its full gain in a release build, are not measured. |
| U-13 | Performance | A mixed-media soak dropped 565 frames. 342 fell in three of 229 cycles, with no upward trend. Load is suspected, not proved. Repeat with nothing else running. |
| U-14 | Performance | Capture and Voice take about 0.3 seconds to open. The cause was not profiled. Measure again after SS-011. |
| U-15 | Accessibility, Support | Whether plain timeline keys (Space, I, O, J, K, L, N, Delete, arrows) and ⌥← and ⌥→ are taken while someone types. If so, it is worse than SS-008. Test in the running editor. |
| U-16 | Accessibility | Timeline clips do not take keyboard focus. Moments search and Mark Clip Range are working alternatives. |
| U-17 | Reliability | Voice does not check free space before or during recording. Write errors stop the take and are shown. |
| U-18 | Reliability | Voice can report "Saved take" even if the index save failed. Which message people see was not checked. |
| U-19 | Reliability | Two running copies could overwrite each other's Voice index. No change check was found. |
| U-20 | Reliability | Capture's microphone recording path may be less recoverable after a crash than its other path. |
| U-21 | Product | Whether customers can reach the online help, release notes, releases and issues pages. |
| U-22 | Product, Support | Online help follows the main branch and needs the internet. It may not match the installed build. |
| U-23 | Product | Wire's guide lists ⌘N for reopening Studio. Whether the system supplies it is unknown. **Settled in correction:** Wire never had the shortcut. The false row was removed under SS-059. |
| U-24 | Support | Quit with a schedule offers only Keep Open and names several causes in one sentence (`Sources/Shadowstudio/Workspace.swift:152`). |
| U-25 | Chief | Active imports are not among the reasons to stop a quit. Resume may cover this. Test with a local server. |
| U-26 | Chief | The Player window may be empty if macOS restores it before Import loads. |
| U-27 | UX, Product, Chief | Whether SS-006 appears in a visible window. If it does, it becomes P1. **Settled in correction:** it does. SS-006 is now P1. |
| U-28 | Records check | The installed app's file name. See the note in SS-002. **Settled in correction:** `Shadow Studio.app`. |

## 7. Evidence gaps the reviewers recorded

- Not run, from the test matrix: signed-update replacement (two tests), full-disk export, a volume that detaches during export, Edit crash recovery, Voice import fuzzing, the extended handoff test, real speech generation, ordinary RSS and Atom parsing, and uninstall.
- Not viewed or measured: a settled light and dark capture of every room, populated Wire, Import and Voice libraries, Settings windows as drawn, real toolbars, motion and hover, Edit with hundreds of clips, a very large Wire library, and battery use.
- Not read in full: the Principal Engineer did not read the Import engine, `CaptureManager`, `VideoToolboxEncoder`, `TimelineView`, `AgentBridge`, half of `FrameCompositor` or most views. Reliability did not fully cover live-publisher internals, Edit's rendering code, Wire's migration coordinator or the Voice engine worker.
- Not checked: hosted CI state, online help and release pages, known vulnerabilities in third-party packages, and build 24 while running.
- Requested additions: extend the unnamed-control audit to sheets and settings windows, and compare the Guide's named controls with the source.
- The Support report's ten one-star reviews are invented examples. They are not evidence.

Out of scope by the owner's decision: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review by a person, and first-time human users.

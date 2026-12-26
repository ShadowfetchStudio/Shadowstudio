# Shadow Studio · 25 December 2026 · Chair · Catherine Blackwood

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

## Catherine Blackwood · Independent final assessment of Shadow Studio

**80/100 · VERIFICATION INCOMPLETE. Release veto.** I inspected the diff from 6d3c8c9 to caae47c, both rounds from ten peers, the challenges, register, carry-forward evidence and execution records. I made no implementation changes and ran no tests. The weighted score rose from 75.30 to 88.80. Every reviewer still falls below 95. Neither the weighted result nor this independent judgment meets 97. The hosted crash and the distribution artifact check remain material even if the scores rise.

| Fixed chair criterion | Initial | Revised | Basis for change |
|---|---:|---:|---|
| Implementation correctness | 20/30 | 25/30 | Real fixture accepted, setup text accurate and helper preflight stricter. Hosted crash unresolved. |
| Recovery and data protection | 15/25 | 21/25 | Decoder budget, staged replacement, reader ownership and local network recovery tested. Power loss, permission changes and extended stress remain open. |
| Regression protection | 12/20 | 18/20 | Baseline failures and corrected package, engine, script, Swift and focused cases inspected. Hosted parity and opt-ins missing. |
| Release reproducibility | 4/15 | 10/15 | Frozen helper, ad hoc app and notice diagnostics verified locally. Final distribution build, upgrade and provenance remain open. |
| Demonstrated end-user workflows | 0/10 | 6/10 | Five synthetic transfers for new and returning profiles plus packaged navigation. Physical recording, real-model and assistive journeys remain open. |

### Chair challenges and rulings

1. **Sterling.** Accept SS25-04 and 15 for the reported inputs. scripts/bundle.py:69–88,198–213,242–251 now rejects malformed records while preserving independent notice errors. The earlier caveat about a package array passing cache freshness was superseded by caae47c and second/ss-01-metadata.log. A nonempty executable and plausible metadata alone cannot establish loadability.
2. **Hayes.** Accept the synchronized listener stop and bounded staging. SS25-14 needs careful attribution. ss-baseline:256–259 shows a missing-file error at the asynchronous install call. The old deferred cleanup used try?, so the log cannot establish that one removal propagated the exception. The revised code eliminates the redundant removal and the failing case now passes. Exact trigger remains unproven.
3. **Morgan.** SS25-07 corrects the description of the existing credential backend. No change to the storage backend or proof of device-only behavior. Test denied reads, signed upgrade, deletion and lock state with isolated credentials. The support-report warning preserves a need for review before sharing.
4. **Lawson.** Keep SS25-03 P1 open. Sources/ClipShadows/SampleReads.swift:38–66 protects reader lifetime. ss-samples-before2:119 and ss-samples show a failing then passing ownership assertion. The five ss-live-reads-1 through 5 runs each passed the same nine cases. The held-output test substitutes its own read. Require the hosted ClipShadowsTests workload from job 160097552935 on the candidate, retain crash diagnostics and stress native reads during cancellation. The cause of the original signal 11 is still unknown.
5. **Laurent.** The compact Import image confirms a valid first action, repeated in the inspector. That duplication is polish. No empty-state image proves transitions after filtering or error. Confirm moving preview frames, synchronized captions and sound in a composited window. A black captured preview alone establishes no playback defect.
6. **Chen.** The 119 ms packaged Edit return meets 300 ms in ss-probe. The historical 95.554 ms and current 119.924 ms medians come from different runs with uncontrolled load. Avoid claiming improvement. Include child processes, full decoded-array memory, frame delivery, audio sync and energy in matched candidate measurements.
7. **Brooks.** Accept SS25-02 for cached and uncached preflight and sampled depletion. Engine/videoshadows/media_tools.py:347–398 and runtime.py:425–450 poll during decode. A competing writer can consume space between polls. Check actual interrupted decoding, previous transcript preservation, stale staging after process death and the Metal path. P1 was justified by the former lack of any reserve on cached jobs.
8. **Foster.** The contextual labels and relink advice are supported by helper tests and source wiring. The packaged audit checks missing labels selectively. Verify real rotor labels and focus as alerts refresh, keyboard-only completion, high contrast, larger text, Reduce Motion and error announcements. One Snap accessibility case explicitly skipped in ss-interface.
9. **Bennett.** Accept the manual setup correction. Injected URL handling proves a handoff, and detecting an executable only proves discoverability. Rehearse a clean machine with neither tool, FFmpeg alone, both tools and stale custom paths through successful local recording and Import.
10. **Mitchell.** The report and Wire guidance are improved. Verify the Backups topic from a damaged library, then restore a disposable copy. Check cancelled and denied diagnostic saves. A generic Help probe cannot certify those paths.

### Evidence and outstanding gates

- Counts from scratch/board25/logs/ss-suite1, exit zero, are 498 XCTest entries with 475 passes and 23 skips, plus 701 Swift Testing entries with 675 pass lines and 26 skips. That is **1,150 passed and 49 skipped**. ss-scripts4 passed 82 and ss-engine2 passed 199. Subsets, interface checks and repeats are separate evidence. The earlier baseline installer failure remains in the record.
- ss-verifybase stopped on missing wave. Even with wave, its MP3 input was incompatible. The corrected host conversion to mono float PCM and production import path at scripts/verify-engine.py:20–42,68–75,93–99 are justified. ss-verify1 detected speech in a 97.2-second sample and none in silence and opened the local browser page. ss-frozen1 ran one unmodified frozen import workflow. Verify actual offline model transcription, cancellation and long-file memory with a permitted model. Speech detection alone cannot establish these.
- ss-workflows covers five scripted transfers to Edit for each of the fresh and returning profiles. ss-timeline-regular exercised 37 accessibility presses and 12 interrupted drags. ss-timeline-captions exercised 1,000 cuts with 1,000 captions. Require a media-device rehearsal, sustained standalone and concurrent recording, a private independent receiver through disconnect and reconnect, low storage, sleep, recovery and decoded output verification. Repeat on supported OS and hardware with matching loads.
- Keep prior SS-025 P2 separate from this round. The removal path has local evidence in Engine/packaging/engine.spec:21–41 and ss-bundle4. The latter rechecks an ad hoc debug app containing local paths. A basename scan cannot establish complete component provenance. Recheck notices, dependencies and the full intended distribution artifact after removal. Require exact-commit hosted jobs including follow-up on SS-127, verified Help destinations, signed and notarized first start, upgrade and rollback. A prior owner-use decision cannot authorize distribution.

### Final reconciliation · caae47c

**80/100 · VERIFICATION INCOMPLETE. Release veto stands.** Recovery and data protection rises one point for ss-receiver120. The Release run lasted 352.356 seconds and recovered from all four injected faults on one local route. The other delivered 10,512 frames with no restart and a longest gap of 46 ms. The simultaneous recording decoded without errors. This resolves local synthetic receiver recovery. Remote continuity, physical capture, retry exhaustion and multi-hour endurance remain unverified.

Each of five ss-live-reads runs passed the same nine cases. Eight ss-install-repeat runs each passed the original installer success case. These repetitions support the local fixes without changing primary counts or establishing the original installer trigger. Of 15 new findings, 14 have completed local verification. Keep SS25-03 P1 open pending the candidate hosted rerun and native-read crash evidence. Prior SS-025 P2 still requires the intended artifact and full distribution recheck. The prior P3 conditions, real-model transcription, assistive use, compatibility, signed upgrade and rollback checks remain outstanding.

## Independent intake

# Catherine Blackwood · Chief Adversarial Review Officer · Shadow Studio

1. **Executive summary.** At 6d3c8c9 the transition to external FFmpeg leaves the packaged speech verification path incompatible with its own fixture. The Stream setup promise and temporary disk controls also need correction.
2. **Initial score, 51/100.** Fixed chair rubric for both rounds, separate from the weighted score. Implementation correctness 20/30 (shared tool detection and explicit paths, setup mismatch), recovery and data protection 15/25 (staging and digest safeguards, PCM space exposure), regression protection 12/20 (component tests, integration gap), release reproducibility 4/15 (packaging checks defined, incompatible verifier input), demonstrated end-user workflows 0/10 (pending). Full credit requires correct boundary behavior, safe failure and restart, independent regression execution, reproducible candidate builds and actual user-path evidence respectively. All mandatory gates also apply.
3. **Areas inspected.** Swift package, Stream setup, external tool resolution and installer, Import transcription, engine packaging and verification. Focused static inspection before seeing peer assessments.
4. **Evidence.** Package.swift:4–23 targets macOS 15 and separates tools. Sources/StudioKit/FFmpegInstaller.swift:41–76,238–260 resolves tools and checks a digest before rename. Engine/packaging/engine.spec:20–41 excludes av and specified media libraries. The file utility identifies Tests/VoiceShadowsTests/fixtures/librivox_sample_128kb.mp3 as ID3 and MPEG Layer III, mono 44.1 kHz.
5. **Confirmed deficiencies, source evidence.**
   - SS-CB1 P2 release verification. scripts/verify-engine.py:27–37,88–91 passes that MP3 directly to wave.open, which expects WAV. Even if imports succeed, the documented check in README.md:69 cannot reach both speech and browser assertions. This establishes a defective check, not an application build failure.
   - SS-CB2 P2 setup. Sources/StreamShadows/UI/Components/InspectorSidebar.swift:684–702 offers on-demand installation. Sources/StreamShadows/ViewModels/StreamViewModel.swift:1319–1324 opens the downloads site. The installer at 1282 has no caller in Sources. README.md:75 and docs/Guide.md:9 imply managed installation is available.
   - SS-CB3 P2 reliability. Engine/videoshadows/media_tools.py:331,344–367 discards probe duration and stages 64,000 bytes/second of decoded audio even for a cached model, with no check for that file or the 512 MiB reserve. An hour requires 230,400,000 bytes. The alternate backend at 392–395 checks its own lower rate.
6. **Concerns.** Verify actual packaged imports. The verifier imports faster_whisper.vad before checking av absence at scripts/verify-engine.py:20–23, whereas production takes a compatibility path at media_tools.py:337–342. Check cancellation near installer commit and restart before exposing it.
7. **Corrections.** Prepare valid mono PCM WAV in scratch and exercise the production dependency path. Label the website action accurately and explain manual setup for both tools. Use duration and free space to protect the reserve before PCM decode, including offline mode, and bound unknown duration.
8. **Required tests.** Run packaged speech, silence and browser checks offline on a scratch copy. Exercise missing, custom and managed tools, manual setup and refresh. Test low space with cached and uncached models, cancellation, insufficient or unknown duration and staging cleanup. Repeat Swift and Python suites, debug build, measure.py, probe.sh, bundle checks, synthetic recording/recovery, import and export, keyboard, VoiceOver, compact light/dark and privacy checks.
9. **Unverified coverage.** Chair executed no tests in this pass. Runtime imports, tool availability, local-only receiver continuity, six-tool workflows, supported hardware, accessibility and signed distribution evidence pending. No inference from previous releases.
10. **Initial release recommendation.** VERIFICATION INCOMPLETE. Veto release while confirmed P2 findings or mandatory checks remain open.

---

## Earlier board record

# Chief Adversarial Review: Shadow Studio

Reviewer 11, Catherine Blackwood. First independent review of base 7e8ded5 (app code b14c0a5, build 24). No other reviewer's findings were read.

## 1. Executive summary

**Score: 63/100. Reject for release in this state.**

Six apps were merged into one. The merge changed the app's identity, but parts of Wire still use the old one. As a result, Wire notifications can never work in the shipped app, its backup instructions point at another app's library, and Wire and Voice overwrite each other's appearance.

These share a cause with the empty entitlements that went unnoticed for five days. Tests and probes run under a different identity from the one customers get. The probe also passes while its own picture shows Wire half dark and half light with unreadable text.

## 2. Scoring criteria and initial score

These criteria are locked for later rounds. "Shipped configuration" originally included confirming device permission on a clean Mac. That part was removed under the owner's change, and its weight went to identity checks possible here.

| Criterion | Weight | Score | Why |
| --- | ---: | ---: | --- |
| Core workflow completes and recovers | 25 | 16 | Capture to Edit, reopen and quit passed the probe. Wire alerts (S1) and Wire backup (S2) are broken. |
| Integrity between rooms | 20 | 13 | Transfers are carefully settled at quit. Settings collide (S3), and opening a package leaves the user in the wrong room (S5). |
| Tests that would catch real failures | 20 | 12 | Strong for Stream, Edit and Voice. Wire is barely covered, and the visual gate accepts a wrong picture (S4, S6). |
| Documentation matches behaviour | 10 | 6 | The README is candid on release status. Backup guides and the appearance claim are wrong. |
| Shipped configuration is what was tested | 10 | 4 | No test runs with the shipped identity or checks a signed bundle's entitlements. |
| Measured performance | 10 | 9 | Ready in about 0.16 s and quit in about 0.1 s, five of five. |
| Rendered interface evidence | 5 | 3 | Edit, Stream, Voice, Capture and Import look sound. Wire in compact light does not. |
| **Total** | **100** | **63** | |

## 3. Areas inspected

- App shell: room switching, transfers, quit, secondary windows, appearance and the built-in probe.
- Wire: paths, notifications, settings, engine start, backup and recovery guides.
- Preference names across all rooms, Voice settings, Clip package opening and the voice engine setup script.
- Build, probe and workflow scripts, CI, release tests, README, Guide and the shipped build 24 bundle.

## 4. Evidence collected

- **Shipped build 24, inspected without launching.** Its identity is `studio.shadowfetch.shadowstudio`. It now carries the microphone and camera entitlements. The old Wire identity is also present in the binary.
- **Snippet using the real path source.** The app reports the Studio identity, so the notification guard is false.
- **Snippet using the real appearance type** in a throwaway app. It reproduced the collision in S3.
- **Probe viewed twice.** The baseline run and my own run both exited 0. Both produced the same faulty Wire image.
- **Images viewed:** Edit, Import (dark compact), Voice, Stream, Capture and Wire (light compact), and Wire (dark).
- **Baseline.** Build, package and probe passed. Five release launches took 0.156-0.165 s to be ready. The full suite ran separately on the same commit. The totals I saw showed no failures.
- **Replica app** confirming that macOS lists a secondary window scene in the Window menu.

## 5. Confirmed deficiencies

| ID | Severity | Category | Location | Defect |
| --- | --- | --- | --- | --- |
| CARO-S1 | P1 | Broken feature | `WireShadows/LocalNotifications.swift:76-77, 116-117`; `Paths.swift:6-11` | Wire notifications can never be enabled or delivered in the shipped app |
| CARO-S2 | P1 | Data protection | `Resources/APPLICATION_RECOVERY.md:7-10, 35, 43-46` and four other guides | In-app backup instructions name the wrong app, library and preferences |
| CARO-S3 | P2 | Settings integrity | `WireShadows/SettingsStore.swift:162, 198`; `Engine.swift:171`; `VoiceShadows/VoiceShadowsApp.swift:72` | Wire and Voice overwrite each other's appearance |
| CARO-S4 | P2 | Rendering, false pass | `Shadowstudio/StudioProbe.swift:326-358, 547-582` | Wire draws dark with an unreadable light inspector while the probe reports success |
| CARO-S5 | P2 | Workflow | `ClipShadows/ClipShadowsApp.swift:180-184` | Opening a package from Finder does not show Edit, and hides errors |
| CARO-S6 | P2 | Test coverage | `Tests/WireShadowsTests/` | Wire has 333 test lines for 13,133 source lines, and none cover notices |
| CARO-S7 | P3 | Navigation | `Shadowstudio/Workspace.swift:278` | "Wire Help" opens an empty window before Wire has been opened |
| CARO-S8 | P3 | Identity leftovers | `Resources/runtime/setup.sh:13` | Setup run by hand installs the voice engine where the app will not look |

Source paths are under `Sources/` unless stated.

### CARO-S1. Wire notifications cannot work

- **Reproduction.** Compare the guard with the shipped identity. The guard needs `ai.shadowfetch.wireshadows`. The app is `studio.shadowfetch.shadowstudio`. Evaluated with the real source, the result is false.
- **Expected.** Turning on notifications asks macOS for permission, then delivers alerts.
- **Actual, by complete trace.** The request returns false without a macOS prompt. The switch returns to off. The message sends the user to System Settings, which cannot help. Nothing is posted, and clicks are never routed.
- **Impact.** An advertised feature is dead for every customer, with misleading advice.
- **Root cause.** The guard dates from the separate Wire app and was not updated in the 17 December merge.
- **Smallest complete correction.** Keep one production identity in one shared place and compare with that. Keep the test-profile protection. Then make the notification delegate handle every room, because installing it as written would suppress other rooms' notices while the app is in front.
- **Regression test.** Assert that the guard accepts the identity in the packaged Info.plist and rejects a test profile. Test notice routing for all rooms.

### CARO-S2. Backup instructions protect the wrong library

- **Reproduction.** Open Backup Instructions from Wire settings and compare the paths. The guide uses the `WireShadows.app` resources, the `WireShadows` library and the old preferences name. The app uses `Shadowstudio/Wire` and the Studio identity. The snippet confirmed that the locations differ.
- **Expected.** The commands back up the library in use.
- **Actual.** The app and library paths do not exist on a normal installation, so the commands fail. If the old Wire app is still installed, they would archive and verify the **old** library.
- **Limit of evidence.** I did not run the commands against a real profile.
- **Impact.** Settings tells customers to follow these steps to protect their data. The worst case is a verified backup of the wrong data.
- **Also affected.** `RESEARCH_RECOVERY.md:19-20`, `HISTORY_RETENTION.md:27-28`, `OPERATIONS.md:69`, `CONSUMER_RECOVERY.md:72`, and the shipped privacy text.
- **Correction.** Replace app, library and preferences names in every bundled guide. Keep old names only where they describe migration. Better, add a Back Up Library action that needs no Terminal.
- **Regression test.** Extract the commands from the bundled guide, run them against a synthetic library, and check that the archive contains it. Reject old identity strings outside a named migration list.

### CARO-S3. Wire and Voice share one appearance setting

- **Reproduction output.** Voice set to Dark stores `Dark`, and Wire then loads System. When Wire saves, it stores `system`, and Voice immediately reads System. Wire set to Dark leaves Voice on System.
- **Expected.** The README says each room follows its own appearance preference.
- **Actual.** Both rooms use the name `appearance` in the same preferences, with different capitalisation. Neither can read the other's value.
- **Impact.** Wire saves its settings whenever it starts, so opening Wire resets a Dark or Light choice in Voice. A change in Voice discards Wire's choice at the next launch.
- **Why it was missed.** The probe gives Wire a separate preferences domain. Customers do not have one.
- **Correction.** Give each room its own name and migrate the old value once, accepting either capitalisation.
- **Regression test.** Both rooms on one shared preferences store, saving in both orders and relaunching.

### CARO-S4. The probe passes on an unreadable Wire window

- **Reproduction.** Run the packaged probe and open `Wire-light-compact.png`. It happened in both runs.
- **Expected.** A light Wire room.
- **Actual.** The sidebar, list and reader are dark. The inspector is light grey with white text that cannot be read. The log says the Wire window is light, and the probe exits 0. Stream and Capture, captured next, are correct.
- **Impact.** The room did not redraw correctly at least 450 ms after a change from a dark room. Whether a customer sees it, and for how long, still needs an on-screen check. The gate that should answer that question reports success.
- **Root cause.** The probe checks only the window's declared appearance, never the pixels. The rendering cause in Wire is not yet established.
- **Correction.** Diagnose the redraw when moving from Import (dark) to Wire (System on a light Mac). Add pixel checks for background and text contrast to the probe.
- **Regression test.** Every pair of rooms with different appearances, sampled after switching.

### CARO-S5. Opening a package leaves the user elsewhere

- **Evidence.** Complete trace. The open handler loads the package but never selects Edit. Edit stays mounted and invisible, so its success and error messages are not seen.
- **Expected.** The app shows Edit with the project or the error.
- **Impact.** Nothing seems to happen. The active project has changed, so the next transfer goes into a project the user has not seen.
- **Correction.** Select Edit before opening, and surface failures at app level.
- **Regression test.** Open valid and damaged packages while Wire is in front.

### CARO-S6. Wire is the least tested room

- **Evidence.** Source and test lines: Wire 13,133 and 333, Edit 9,823 and 7,361, Stream 17,946 and 13,094, Voice 6,141 and 4,287, Capture 6,096 and 2,937.
- **Impact.** The combined pass count does not speak for Wire. S1, S2 and S3 all live there.
- **Correction.** Cover notices, settings persistence, backup, migration and engine start. Report counts per room.

### CARO-S7. Empty Wire Help window

- **Evidence.** The window's content is optional and is empty until Wire loads. macOS adds its menu item regardless.
- **Correction.** Load the guide without Wire, or hide the item until it is usable.
- **Regression test.** Open it from the menu on a fresh launch.

### CARO-S8. Old folder in the voice setup script

- **Evidence.** The script's default folder and closing message still name VoiceShadows. The in-app command always passes the right folder, so only a manual run is affected.
- **Correction.** Update the default and the message.

## 6. Concerns needing verification

- **Quit during downloads.** Active imports are not among the reasons to stop a quit. The engine is shut down without asking. Resume may cover this, but it needs a test with a local server.
- **Restored player window.** The Player scene may be empty if macOS restores it before Import loads.
- **Release packaging** lives outside this repository. Local builds are signed without the shipped entitlements, so the empty-entitlements fault could recur.

## 7. Preferences and P4 enhancements

- Remove the remaining separate-app names from customer text, including Wire's privacy wording.
- Publish the 616 MB app size and its main contributors, so growth is noticed.

## 8. Required tests

1. A built and signed bundle checked for identity, entitlements and hardened runtime, and launched in an isolated profile.
2. An identity scan over code and bundled guides that fails on old names outside migration.
3. Notification permission, delivery and routing with a fake notification centre.
4. The backup guide executed against a synthetic Wire library.
5. All rooms sharing one preferences store, as shipped.
6. Pixel-checked appearance changes between every room.
7. Package opening from each room, and quit during a local download.

## 9. Unverified areas

- On-screen behaviour of the S4 fault.
- Any test totals for the full suite beyond the summary lines I read.
- **Out of scope by owner's decision:** real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review, first-time users.

**Boundary ruling.** The owner's change removes only that list. Entitlements in a signed file, permission wording, synthetic media, loopback streaming, notification logic, accessibility labels and rendered contrast remain testable here. I reject any review that uses the change to skip them. S1 to S4 were all found without a device, account or second Mac.

## 10. Initial release recommendation

**Blocked.** Correct S1 and S2 before release, with S3 and S4 in the same round. Fix the shared cause as well: one production identity, and a test that runs what customers receive. Correcting the individual lines alone will leave the next merge fault undetected.

## 11. Final review, provisional

*Replaced by section 12. Kept as it was written, before GitHub's Mac job passed.*

Commit 9c7859a, 23 December 2026. **Score: 96.5/100**, up from 63. **Verdict, provisional: VERIFICATION INCOMPLETE.** The gate, the rulings on severities and open items, and the conditions are in `20-FINAL-RELEASE-DECISION.md`. Sections 1 to 10 describe Round 1 and are unchanged.

### Score

Round 1 criteria, unchanged. Round 1 total: 63.

| Area | Points | Round 1 | Now | Why points are missing | What returns them |
|---|---:|---:|---:|---|---|
| The core workflow tells the truth, completes and recovers | 25 | 16 | 24.5 | 0.5: SS-125 can still push Import's inspector out of the window | A correction |
| Rooms agree with each other | 20 | 13 | 20 | None | |
| Tests would catch a real failure | 20 | 12 | 19 | 0.5: no complete GitHub pass exists. 0.5: 47 tests are skipped in the full run, and Edit was not tested on a full disk | A passing Mac job returns the first half |
| Documents match behaviour | 10 | 6 | 9.5 | 0.5: Help opens a security page that is not there until the branch is merged | The merge |
| What ships is what was tested | 10 | 4 | 9 | 0.5: the step that builds and checks the app has never run on GitHub. 0.5: no package has had a real signature from the new script | The Mac job, then a rehearsal of the release |
| Measured performance | 10 | 9 | 9.5 | 0.5: the return to Capture was not timed again, and a slow microphone clock can still cause short dropouts | A new measurement |
| Pictures of the real interface | 5 | 3 | 5 | None | |
| **Total** | **100** | **63** | **96.5** | | |

No deduction is for anything the owner removed from scope. The licence question costs no points here, because the gate already counts it.

### What I tested myself

| Correction | What I did | Result |
|---|---|---|
| SS-004 and SS-090, damaged Import library | Damaged the library, started the engine, restored a backup | Pass. The message was clear, the backup's item came back, and the damaged file was kept |
| SS-005, growing sound delay | Ran the real mixer with a late delivery, and with a fast clock for one and three hours | Pass. After a late delivery it ends at 60 ms, where it was 220. With a fast clock it ends at 80 ms, where it was 240 and 500 |
| SS-001, saved keys and app identity | Offered the wrong identity, a private home and an unnamed program | Pass. All were refused. I did not read a release package |
| SS-007, one room changing another's appearance | Set Voice dark, then saved Wire light, and the reverse | Pass. Each kept its own |
| SS-002, the guide's removal commands | Ran them without a library, and ran the project's eight guide tests | Pass. They stop with a clear message |
| SS-006, Wire in light mode | Viewed the picture of a small light window | Pass. Fully light and readable |
| **The two I doubted: SS-116 and SS-023** | A 66,000-character hostile title, and seven lines containing secrets | Pass. Import finished in 0.99 seconds and kept answering. No secret was in the report |

I also read the test that failed on `bcfc1a0`, and its change. It now waits for the finished search and still checks the same results. I accept it.

## 12. Final decision

Product as in `e2528bf`, with GitHub's pass on `da980fc`, 23 December 2026. **Score: 97.0/100. Verdict: CONDITIONALLY APPROVED, for the owner's own use only.** The gate, the conditions and the full rulings are in `20-FINAL-RELEASE-DECISION.md`.

### What changed since section 11

| Area | Section 11 | Now | Why |
|---|---:|---:|---|
| Tests would catch a real failure | 19 | 19 | The first complete GitHub pass returns 0.5. SS-127, the unexplained hang, takes 0.5 |
| What ships is what was tested | 9 | 9.5 | The app package was built, signed with a test signature and checked on GitHub for the first time |
| All other areas | 68.5 | 68.5 | No change |
| **Total** | **96.5** | **97.0** | |

### What I checked for this decision

| Check | Result |
|---|---|
| GitHub's run 51295954091 | Both jobs passed on `da980fc`. I read the log's results, skips and warnings. No test failed. The timing of the live encoders was not proven there |
| This Mac's full check of `e2528bf` | Every recorded step passed, including the encoder timing. The owner's folders were unchanged |
| The changes from `9c7859a` to `a46d52a` | Two sentences about support reports, the Guide's known issues, the release notes, one comment and the workflow |
| SS-126 | The test waits for results and checks the same outcome. It passed twice in GitHub's run |
| SS-127 | The log shows the silence and the test program still running at the end. The code that QA suspects only creates and sets up Apple's file panel. I could not find the cause |
| SS-128 | I ran the old and new lines in eight combinations. The old ones failed a good run. The new ones passed every good run and failed every bad one |
| The security page that Help opens | Still not there |

### Rulings

- **SS-126:** P3, closed. **SS-127:** P3, open, not blocking. **SS-128:** P4, closed.
- **SS-025:** a confirmed open P2 that waits for the owner's decision. It blocks giving the app to anyone else.
- **`da980fc`'s pass** is enough for this verdict. A release needs a pass on its own exact commit.

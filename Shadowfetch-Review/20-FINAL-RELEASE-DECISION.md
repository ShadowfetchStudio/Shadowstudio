# Shadow Studio · 25 December 2026 · final release decision

## 1 · Verdict

**VERIFICATION INCOMPLETE**. The chair vetoes release. These results apply to the local source at `caae47c`, with review documentation recorded separately.

## 2 · Executive summary

The packaged checker can now evaluate actual speech and silence and the engine budgets disk space for decoding. The installer protects the old tool during oversized transfers. A regression test demonstrated premature reader release and passed after the fix. The precise relationship to the hosted signal 11 remains unproven.

The last [written Crucible report](../.ai-learning/CRUCIBLE_R31.md) is R31, 90/100 conditional on a separate rubric. R32 left an executable probe record in `scratch/crucible-r32/shadowstudio/probe/probe.8N5RIc/log` and release build 24 at ac2999f. Main is one verifier change later. In [GitHub Actions](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/51786439165) rooms passed. The [Mac job](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/51786439165/job/160097552935) failed with signal 11 during a ClipShadows sample read and the packaged checker could not import wave. The hosted environment ran macOS 27.0.1.

The published archive `Shadowstudio-0.1.0-24.zip` matched both the posted SHA-256 and GitHub asset digest `fd3f18aa2d5b227aa02d1d1cf339fcb47d945f876d572101a8d03bc44493e8a7`. Deep strict code-signature verification passed for team MJ53Q33F9P. These checks identify the downloaded original only. The candidate is local. No update, installation over a user copy, external submission or publication took place.

## 3–5 · Original, current and individual assessments

| Check | Baseline | Candidate |
|---|---|---|
| Source | `6d3c8c9` | `caae47c` |
| Weighted | 75.30 | 88.80 |
| Chair | 51 | 80 |
| Primary Mac tests | 1,191 listed, 1,141 passed, 49 skipped, 1 failed | 1,199 listed, 1,150 passed, 49 skipped, 0 failed |
| Packaged verifier | Missing wave | Browser, speech and silence passed |
| Additional suites | See record 16 | 199 engine and 82 script tests passed |

| Domain | Reviewer | Weight | Initial | Recheck | Change |
|---|---|---:|---:|---:|---:|
| [CTO](02-CTO-REVIEW.md) | Victoria Sterling | 10% | 83 | 91 | +8 |
| [Engineering](03-PRINCIPAL-ENGINEER-REVIEW.md) | Alexander Hayes | 15% | 70 | 92 | +22 |
| [CISO](04-CISO-REVIEW.md) | Evelyn Morgan | 15% | 66 | 83 | +17 |
| [QA](05-QA-REVIEW.md) | Rebecca Lawson | 15% | 70 | 88 | +18 |
| [UX](06-UX-UI-REVIEW.md) | Isabella Laurent | 10% | 90 | 94 | +4 |
| [Performance](07-PERFORMANCE-REVIEW.md) | Marcus Chen | 10% | 70 | 83 | +13 |
| [Reliability](08-RELIABILITY-REVIEW.md) | Nathan Brooks | 10% | 76 | 87 | +11 |
| [Accessibility](09-ACCESSIBILITY-REVIEW.md) | Amelia Foster | 5% | 82 | 91 | +9 |
| [Product](10-PRODUCT-REVIEW.md) | Charlotte Bennett | 5% | 86 | 94 | +8 |
| [Support](11-CUSTOMER-SUPPORT-REVIEW.md) | Sophia Mitchell | 5% | 82 | 92 | +10 |
| [Chair](12-CHIEF-ADVERSARIAL-REVIEW.md) | Catherine Blackwood | Separate | 51 | 80 | +29 |
| **Weighted score** | Ten domains | 100% | **75.30** | **88.80** | **+13.50** |


All ten domain scores must reach 95, the weighted score and chair must each reach 97, and every mandatory safety and test gate must pass. The current domain minimum is 83. All ten scores are below 95. The weighted score misses by 8.20. The chair has independent veto power. No averaging or historical release can waive outstanding checks. Eleven AI reviewers assessed each project. The first ten use the published weights. The chair scores independently. Each linked report preserves the criteria, evidence and reasons for the change. The prior Crucible score and [Product Excellence](../.ai-learning/BOARD_2026-12-25.md) are independent judgments.

## 6–9 · Confirmed, corrected, verified and outstanding

**15 newly confirmed** (P0 0, P1 3, P2 7, P3 5). Corrections implemented for 15. Independent verification supports 14 completed corrections within the scope in [record 13](13-DEFECT-REGISTER.md). One additional implementation change passed locally while the associated hosted crash remains open. Reader lifetime and the hosted crash count once. New open P0 0, P1 1 (SS25-03), P2 0, P3 0. No P4 proposal counted as a defect.

Carry forward SS-025 P2 for intended distribution. A clean ad hoc binary-name scan is supporting evidence only. The previous board also retained five P3 dispositions covering SS-127, SS-125, SS-114, SS-113 and SS-062, including the last by design. See [record 19](19-REMAINING-IMPROVEMENTS.md). Historical counts stay separate from new findings.

Each finding has steps, owning code, impact and scope of the correction in [13](13-DEFECT-REGISTER.md). See [15](15-CORRECTION-LOG.md) for commits and independent verifiers. Enhancements stay outside the defect count.

## 10 · Complete test results

[Record 16](16-REGRESSION-REPORT.md) lists each suite, failure, rerun, explicit skip and measurement. The [test matrix](14-TEST-MATRIX.md) separates test design from completed work. Repeats and additional control styles are excluded from the primary count. The hosted status above applies to the original GitHub revision.

No candidate hosted Mac rerun, complete real-model transcription, actual external receiver or physical input endurance trial, VoiceOver session, minimum OS upgrade, or intended signed package and distribution clearance for SS-025.

## 11 · Performance comparison

### Performance and repeated workflows

One new and one returning transfer per room per version. Milliseconds below measure the transfer, excluding preparation. The same synthetic scripts were run under concurrent load, so each cell is one observation. The application requires one deliberate handoff per row and no external file picker in the fixture. Scripted calls do not measure human completion time.

| To Edit | Baseline new | Recheck new | Baseline returning | Recheck returning |
|---|---:|---:|---:|---:|
| Saved still | 11.97 | 13.98 | 7.97 | 10.87 |
| Voice take | 34.87 | 28.23 | 20.83 | 22.63 |
| Recording | 4.80 | 5.29 | 4.48 | 5.34 |
| Imported clip | 3.51 | 4.90 | 3.53 | 4.15 |
| Headline as caption | 3.54 | 1.37 | 1.21 | 2.39 |

All ten transfers persisted on each revision. The R32 room probe previously took 51.44 s. This run took 52.61 s. The release encoder test delivered 150 of 150 frames without drops on each path. Timing changes do not establish causality. Older hardware, battery and long-duration performance remain unverified.

#### Concurrent recording and receiver continuity

The optional Release run `ss-receiver120` passed in 352.356 seconds. The 120-second minimum permits an entire fault cycle to finish. A synthetic 720p30 slate went to two local RTMP listeners through VideoToolbox. One path was impaired and the other measured independently. Recovery after removing the fault took 0.0 seconds at the reported precision for throttling, 0.5 seconds after reset, 0.6 seconds after a stall and 11.4 seconds after refused connections. The unaffected receiver delivered 10,512 frames with no restart and a longest gap of 0.046 seconds. The simultaneous recording had zero reported video or audio-block drops and decoded with exit zero and no errors. No external broadcast took place. The reconnect-window exhaustion branch, a remote receiver, physical capture devices and multi-hour endurance remain unverified.


## 12 · User experience

The media setup control describes opening the website and the manual installation steps. Empty Wire and Import views give specific starting instructions. Help points to Wire recovery. Diagnostic exports explain their limits.

## 13 · Accessibility

Wire controls explain their targets and Clip controls expose meaningful help. Six rooms at two widths had no unnamed or clipped controls in the sampled scans. Automated actions on the timeline do not establish a usable spoken sequence in each room.

## 14 · Defensive controls and privacy

The diagnostic warning now describes residual personal vocabulary. The login Keychain notes distinguish implementation from a protection-class promise. Neither change alters stored credentials. The download limit and temporary-file handling protect the prior tool when a transfer fails.

## 15 · Engineering

The serial read worker retains its reader independently of the waiting caller. Speech decoding uses a measured scratch budget with a 512 MiB reserve. Packaging rejects empty helpers and malformed package records while retaining independent license diagnoses. Room ownership and deliberate Workspace handoffs are unchanged.

## 16 · Modified files

Tracked changes relative to `6d3c8c9`, including the documentation update. Evidence, compiled products and synthetic inputs are outside Git.

- `.ai-learning/BOARD_2026-12-25.md`
- `.ai-learning/SESSION_HANDOFF.md`
- `Engine/tests/test_library.py`
- `Engine/videoshadows/media_tools.py`
- `README.md`
- `SECURITY.md`
- `Shadowfetch-Review/00-MASTER-DASHBOARD.md`
- `Shadowfetch-Review/01-PROJECT-OVERVIEW.md`
- `Shadowfetch-Review/02-CTO-REVIEW.md`
- `Shadowfetch-Review/03-PRINCIPAL-ENGINEER-REVIEW.md`
- `Shadowfetch-Review/04-CISO-REVIEW.md`
- `Shadowfetch-Review/05-QA-REVIEW.md`
- `Shadowfetch-Review/06-UX-UI-REVIEW.md`
- `Shadowfetch-Review/07-PERFORMANCE-REVIEW.md`
- `Shadowfetch-Review/08-RELIABILITY-REVIEW.md`
- `Shadowfetch-Review/09-ACCESSIBILITY-REVIEW.md`
- `Shadowfetch-Review/10-PRODUCT-REVIEW.md`
- `Shadowfetch-Review/11-CUSTOMER-SUPPORT-REVIEW.md`
- `Shadowfetch-Review/12-CHIEF-ADVERSARIAL-REVIEW.md`
- `Shadowfetch-Review/13-DEFECT-REGISTER.md`
- `Shadowfetch-Review/14-TEST-MATRIX.md`
- `Shadowfetch-Review/15-CORRECTION-LOG.md`
- `Shadowfetch-Review/16-REGRESSION-REPORT.md`
- `Shadowfetch-Review/17-BEFORE-AFTER-SCORES.md`
- `Shadowfetch-Review/18-CROSS-EXAMINATION.md`
- `Shadowfetch-Review/19-REMAINING-IMPROVEMENTS.md`
- `Shadowfetch-Review/20-FINAL-RELEASE-DECISION.md`
- `Shadowfetch-Review/21-SESSION-CONTINUITY.md`
- `Sources/ClipShadows/LibraryPane.swift`
- `Sources/ClipShadows/SampleReads.swift`
- `Sources/Shadowstudio/SupportReport.swift`
- `Sources/StreamShadows/Services/KeychainStore.swift`
- `Sources/StreamShadows/Services/StudioDiagnostics.swift`
- `Sources/StreamShadows/UI/Components/InspectorSidebar.swift`
- `Sources/StreamShadows/ViewModels/StreamViewModel.swift`
- `Sources/StudioKit/FFmpegInstaller.swift`
- `Sources/VideoShadowsUI/AppModel.swift`
- `Sources/VideoShadowsUI/DiscoverView.swift`
- `Sources/VideoShadowsUI/InspectorView.swift`
- `Sources/VideoShadowsUI/SettingsView.swift`
- `Sources/WireShadows/AlertsView.swift`
- `Sources/WireShadows/ContentView.swift`
- `Sources/WireShadows/SettingsStore.swift`
- `Sources/WireShadows/StorageStore.swift`
- `Sources/WireShadows/StoryInspector.swift`
- `Sources/WireShadows/StoryStore.swift`
- `Tests/ClipShadowsTests/InterfaceTests.swift`
- `Tests/ClipShadowsTests/PoolTests.swift`
- `Tests/ShadowstudioTests/ShellTests.swift`
- `Tests/StreamShadowsTests/SettingsDiscoveryTests.swift`
- `Tests/StudioKitTests/FFmpegInstallerTests.swift`
- `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`
- `Tests/WireShadowsTests/WireContrastTests.swift`
- `Tests/WireShadowsTests/WireRoomTests.swift`
- `docs/Guide.md`
- `scripts/bundle.py`
- `scripts/tests/test_bundle.py`
- `scripts/tests/test_documents.py`
- `scripts/tests/test_engine_reuse.py`
- `scripts/tests/test_speech_fixture.py`
- `scripts/verify-engine.py`

## 17 · Limitations

No candidate hosted Mac rerun, complete real-model transcription, actual external receiver or physical input endurance trial, VoiceOver session, minimum OS upgrade, or intended signed package and distribution clearance for SS-025. No evidence here certifies every accessible file, hardware combination or interaction. No test in an isolated home proves preservation of all live accounts. Prior decisions in this document are historical.

## 18 · Recommended work

1. Keep SS25-03 open. Repeat the failing hosted Mac job on the candidate. Stress concurrent native readers, timeouts and cancellation on the hosted configuration. Preserve crash diagnostics if it recurs. The local owner-retention fixture tests a mechanism, not the identity of the hosted crash.
2. Recheck SS-025 on the exact distribution artifact. Inventory actual shipped libraries, notices, dependencies and external tools. Confirm the distribution decision, signed upgrade and first use with no tool installed. Do not redistribute the ad hoc debug copy.
3. Run a permitted full transcription offline with a locally available model and forced low disk space. Check process death and cleanup. Exercise physical microphone, camera, screen permission changes and capture continuity through a separately monitored private receiver.
4. Repeat the five handoffs with first-time and returning users, keyboard and VoiceOver across supported OS versions. Verify wire action context, filter recovery, unavailable source help, high contrast, reduced motion and localized labels.
5. Revisit prior hung-run and remaining P3 evidence. Repeat the full Crucible cycle and seek a new board decision for the exact candidate.

## 19 · Chief Adversarial Review Officer’s statement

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

### Coordinator’s execution record

| Check | Baseline | Candidate |
|---|---|---|
| Source | `6d3c8c9` | `caae47c` |
| Weighted | 75.30 | 88.80 |
| Chair | 51 | 80 |
| Primary Mac tests | 1,191 listed, 1,141 passed, 49 skipped, 1 failed | 1,199 listed, 1,150 passed, 49 skipped, 0 failed |
| Packaged verifier | Missing wave | Browser, speech and silence passed |
| Additional suites | See record 16 | 199 engine and 82 script tests passed |

Checkpoints in the chair’s report are retained as written. The [execution report](16-REGRESSION-REPORT.md) records later evidence. No successful subset clears the missing gates.

## 20 · Review location

The board record is in `projects/shadowstudio-board25/Shadowfetch-Review/` under the AI-Workspace root, documents 00–21. Start at [the dashboard](00-MASTER-DASHBOARD.md) and [continuity notes](21-SESSION-CONTINUITY.md). Local raw evidence is in `scratch/board25/logs/ss-*`. The review tree stays outside application resources.

---

## Earlier board record

# Final release decision · Shadow Studio

Catherine Blackwood, Chief Adversarial Review Officer. 23 December 2026. Final, for the product as it is in `e2528bf`. `da980fc`, `a46d52a` and the later commits change only GitHub's workflow and the review records. This replaces the provisional decision for `9c7859a`.

## Verdict

**CONDITIONALLY APPROVED**

- **Approved for:** the owner's own use, on the owner's own Mac, under the conditions below.
- **Not approved for:** giving the app to anyone else, free or paid, in any form.

One condition of the gate is not met. SS-025, the licence question for x264, x265 and FFmpeg, is a confirmed open P2. While it is open, the verdict can't be "approved for release", whatever the scores are.

This decision does not authorise publishing, merging, submitting to Apple or installing. Those need the owner's own go-ahead.

## The gate

| Condition | State | Result |
|---|---|---|
| Every reviewer at least 95 | The lowest are 95 (CTO, Product) | Met |
| Weighted score at least 97 | 97.775 | Met |
| Chief at least 97 | 97.0 | Met, with no margin |
| No open P0, P1 or confirmed P2 | SS-025 is open | **Not met** |
| All builds and tests pass | Every step passed on this Mac for `e2528bf`, and in both GitHub jobs for `da980fc` | Met |
| Corrections evidenced and verified by someone else | Yes. SS-071 was checked by reading only | Met with a gap |
| Remaining P3s documented and justified | SS-062, SS-113, SS-114, SS-125 and SS-127 | Met |

I calculated the weighted score with the weights in file 17: CTO 95, Principal Engineer 99, CISO 99, QA 97.5, UX 99, Performance 96, Reliability 98.5, Accessibility 99, Product 95, Support 98.

## My score

The criteria are those of Round 1, unchanged.

| Area | Points | Round 1 | Draft | Final | Why points are missing |
|---|---:|---:|---:|---:|---|
| The core workflow tells the truth, completes and recovers | 25 | 16 | 24.5 | 24.5 | 0.5: SS-125 can still push Import's inspector out of the window |
| Rooms agree with each other | 20 | 13 | 20 | 20 | None |
| Tests would catch a real failure | 20 | 12 | 19 | 19 | 0.5: the full run skips 49 tests, and Edit was not tested on a full disk. 0.5: SS-127, a hang that nobody has explained |
| Documents match behaviour | 10 | 6 | 9.5 | 9.5 | 0.5: Help opens a security page that is not there until the branch is merged. I checked again, and it is still missing |
| What ships is what was tested | 10 | 4 | 9 | 9.5 | 0.5: no package has had a real signature from the new script, and the release package has never been opened |
| Measured performance | 10 | 9 | 9.5 | 9.5 | 0.5: the return to Capture was not timed again, and a slow microphone clock can still cause short dropouts |
| Pictures of the real interface | 5 | 3 | 5 | 5 | None |
| **Total** | **100** | **63** | **96.5** | **97.0** | |

My draft said that a passing Mac job would bring 97.5. The pass returned both half points. I then took one half point for SS-127, which happened after the draft. No deduction is for anything the owner removed from scope. The licence question costs no points, because the gate already counts it.

## Rulings on the three newest defects

| Defect | Severity | State | Blocks? |
|---|---|---|---|
| SS-126, a keyboard test that did not wait for its results | P3, confirmed | Closed. I read the change, and it still checks the same results. The test then passed twice in GitHub's run | No |
| SS-127, StudioKit's tests hung once on GitHub | P3, confirmed | **Open, cause unknown** | No, with the limits below |
| SS-128, GitHub's watcher could fail a good run | P4, lowered from P3 | Closed. I ran the old and new lines, with the watcher still waiting and already finished, and with passing and failing tests. The old lines failed a good run. The new ones did not, and they still failed every bad run | No |

**On SS-127.** I agree with QA. The group normally takes about a minute, printed nothing for 28 minutes, and was still running when the job was stopped. The same group passed in GitHub's next run and in this Mac's full check. Nothing points at Studio's own code, but nothing excludes it. One good run does not explain a hang, so nobody may call it corrected.

- It does not block, because a hang fails the job and can't pass unseen.
- It becomes P2, and blocks, if a sample shows Studio's own code waiting, or if the app itself hangs when it opens a file panel.
- If it happens again, read the sample before starting another run.
- It closes when the cause is found and corrected. After ten passing runs in a row it may be closed as "not reproduced".

## SS-025

**It is an owner's decision and a confirmed open P2. The first does not cancel the second.** The gate asks for no open P2 and makes no exception for decisions, so I make none.

The notices are corrected, and the package names each part with its licence. The packaging script itself still prints that the review is open. What remains can't be settled by engineering or by this board. SS-025 closes in one of two ways:

- A qualified person confirms in writing how the app may be distributed, and the app follows those terms.
- The affected parts are removed or replaced, and the full check passes again.

It does not limit the owner's own use.

## Is GitHub's pass on `da980fc` enough?

**Yes, for this conditional approval.** I compared the commits. After `da980fc`, `a46d52a` changes one line that stops the watcher, and everything else is review records. The app, its tests and its scripts are the same. I tested the changed line myself.

**No, for a release to other people.** A release is built from a later commit, with a new build number. Both jobs must pass on that exact commit. If `a46d52a` is pushed, its run must be read too. A failure caused by the product suspends this approval.

**What the pass does not prove:** the timing of the live encoders, because GitHub's Mac supplied too few pictures, and the tests that were skipped there. This Mac's check covers the encoder timing. A skipped test is not a pass.

## Conditions

**For the owner's own use:**

1. Before replacing the installed app, keep a copy of it, of its libraries and of its settings. The release package was checked but never opened, and no run used the owner's real library.
2. Do not open the review's leftover test copies.
3. Make a test recording before an important one, as the Guide advises.
4. If the app hangs or loses anything, stop using it and report it. This approval is then suspended.

**For APPROVED FOR RELEASE, in addition:**

1. SS-025 closes in one of the two ways above.
2. Both GitHub jobs pass on the exact commit that is released.
3. The final package has the real signing identity and Apple's approval. Its signature, permissions and first start are then checked.
4. The security page that Help opens is available, and so is the Guide with its known issues.
5. SS-127 has not returned, or its cause is known and is not in the product.
6. Files 00, 13, 16, 17, 19 and 21 carry these rulings.
7. I confirm the verdict again. My score has no margin, so one new fault can take it below the gate.

If the product code changes, the full local check must also pass again.

## Severities settled earlier

| Defect | Ruling | Reason |
|---|---|---|
| SS-005 | P2 | Sound could fall behind and stay behind. The remaining slow-clock case, O-20, is P4 |
| SS-085 | P2 | A test run did replace the owner's settings. Customers were not affected |
| SS-099 | P2 | It stopped GitHub's checks |
| SS-100 | P2 | Test copies could change real work in every room |
| SS-116 | P2 | One web page could stop Import from answering |
| SS-098, 101, 102, 103, 105, 110, 113, 114, 115, 117, 118, 119, 120, 121, 123, 124, 125 | P3 | Limited, recoverable, or only for development |
| SS-104, 106, 107, 108, 109, 111, 112, 122 | P4 | Small, and only for development or rare use |

These rest on the register and, where file 12 lists them, on my own tests. SS-098 and SS-123 are no longer checked by reading only: in GitHub's run the script tests passed, and so did the check of the finished app package.

## May the open items stay?

| Item | Ruling |
|---|---|
| SS-125 | **Yes.** It needs four steps in order, there is a way out, and nothing is lost. The Guide now lists it |
| SS-114 | **Yes, while the app keeps design version 15.0.** The page tests must pass in the new design on macOS 27.0.1 before that number is raised. The packaging script now says so |
| SS-127 | **Yes, open,** with the limits above |
| SS-113 | **Yes, as housekeeping.** Remove the test copies after the last check. The two copies of build 24 stay until the owner decides |
| SS-062 | **Yes.** The unused code is harmless and kept on purpose |
| P-5 and O-2, three meanings of Command-K | **Yes, as P4** |
| The other P4s in file 19 | **Yes.** O-55 must stay in the known issues: Import's own report can still show a sign-in name and password in two unusual written forms. The app and the Guide now tell people to read a report before sharing it |

## What this decision covers

It covers only what was checked: one Mac with macOS 27.3, GitHub's Mac with 27.0.1, and test media and test libraries. The owner removed these from scope, so they are **not** covered and cost no points: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, removing a drive, power loss, a spoken VoiceOver review by a person, and first-time human users. This matters most for Stream and Voice.

I ran no builds for this final decision. I read this Mac's summary, GitHub's log, the changes and QA's report, and tested the watcher's lines. My earlier tests of the product are in file 12.

## Statement

In Round 1 this was the weaker of the two products. Rooms changed each other's settings, sound drifted, a damaged library had no way back, and the tests did not describe the app that would ship. I tested those faults again, and they were gone. The release check I was waiting for has now passed in every step.

I approve this app for the person who owns it. I do not approve it for anyone else, because nobody qualified has said that it may be distributed. That is the only fault above P3 that I know of. No score can answer it, and I will not let a good score hide it.

One hang is still unexplained. I accept that it stays open. I do not accept that it be forgotten.

## History

| Date | Commit | Score | Verdict |
|---|---|---:|---|
| 22 December 2026 | `7e8ded5` | 63 | Blocked |
| 23 December 2026, provisional | `9c7859a` | 96.5 | VERIFICATION INCOMPLETE. GitHub's Mac job was still running. It later stopped at its time limit (SS-127) |
| 23 December 2026, final | `e2528bf`, with GitHub's pass on `da980fc` | 97.0 | CONDITIONALLY APPROVED, for the owner's own use only |

## 26 December 2026 UTC · Local continuation through `16fc468f`

**VERIFICATION INCOMPLETE • PRODUCTION PAUSED**

SS25-03 and SS-025 still block release. Hosted run `51786439165` covered `6d3c8c9`, before the December 25 fixes. Rooms passed. Mac job `160097552935` recorded a reader crash and a separate packaged verifier failure importing `wave`. No matching hosted evidence exists for this continuation. See `registers/CI.md` in the separate campaign package.

The older 0.1.0-24 archive and the later ad hoc test bundle cannot qualify this source. File safety, complete package and interface tests, skip reconciliation, receiver continuity, assistive workflows, clean upgrade and qualified distribution review remain incomplete.

The required three consecutive clean runs, eight continuous hours and eleven independent reports on one frozen source and artifact remain outstanding. No release or production action is authorized.

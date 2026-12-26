# Shadow Studio · 25 December 2026 · cross-examination

Ten independent domain reviews and the independent chair intake preceded the exchange. The table summarizes challenges. The reviewer reports provide individual replies and evidence.

| Challenge | Objection |
|---|---|
| Sterling → Hayes | The server double close does not explain every installer failure. Isolate a successful atomic rename and cleanup. |
| Hayes → Sterling | Rebuilding empty helpers is warranted. A file-mode guard does not establish loadability. Keep the packaged check. |
| Lawson → Brooks | A disk estimate cannot cover a filesystem filling after probing. Simulate pressure during decode and verify cleanup. |
| Brooks → Chen | Limit staging independently from its checksum. Preserve the old executable on interruption. |
| Chen → Hayes | A 64 KiB buffer limits memory only. An exact-length failure should stop before publication. |
| Laurent → Bennett | A website launch and an install are different outcomes. Use actual setup steps and review empty readers. |
| Bennett → Laurent | Empty prompts are polish unless the next action is blocked. Keep their severity distinct from missing import functionality. |
| Foster → Laurent | A clear row does not disambiguate isolated controls in the VoiceOver rotor. Check each action's target. |
| Mitchell → Bennett | State what diagnostics preserve and how to access Wire recovery from that room. |
| Morgan → platform decisions | Preserve service and account compatibility. Do not infer actual lock-state behavior from a mocked dictionary. |

### Resolution by evidence

The packaged checker can now evaluate actual speech and silence and the engine budgets disk space for decoding. The installer protects the old tool during oversized transfers. A regression test demonstrated premature reader release and passed after the fix. The precise relationship to the hosted signal 11 remains unproven. The diagnostic warning now describes residual personal vocabulary. The login Keychain notes distinguish implementation from a protection-class promise. Neither change alters stored credentials. The download limit and temporary-file handling protect the prior tool when a transfer fails.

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

### Independent ruling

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

---

## Earlier board record

# Shadow Studio · Cross-examination record

This records each material disagreement in Phase 3. The Chief's rulings are applied. Round 1 scores were not changed. Defect numbers refer to `13-DEFECT-REGISTER.md`.

**Open or partly open:** X-4, X-10, X-13, X-14, X-17.

## 1. Disagreements

### X-1 · Severity of the Import restore defect

- **Claim:** Reliability and Support rated it P2. QA upheld P2 but said it was understated.
- **Challenge:** QA: the app cannot reach Restore with a damaged library, because every request starts the engine and fails first.
- **Evidence:** `EngineClient.swift:413-421`. QA ran the raw bridge: `hello` failed and restore then worked (executed). The app path is traced.
- **Resolution:** Chief: P1, one item. Reliability's reproduction is corrected in SS-004.

### X-2 · Severity of the SDK stamp

- **Claim:** CTO: P2.
- **Challenge:** Principal Engineer: P3. Every control still laid out and nothing is broken.
- **Evidence:** Both measured the same sizes: 52 against 66 points for the title bar.
- **Resolution:** Chief: P3. Record and assert 15.0. Do not move to 27.0 in this cycle. SS-031.

### X-3 · Which images show the shipped look

- **Claim:** Principal Engineer: test images do not prove the shipped look.
- **Challenge:** Chief: true for in-runner tests, but Studio's probe pictures come from the packaged app.
- **Evidence:** Runners are stamped 27.0 and the app 15.0 (measured).
- **Resolution:** Chief: P2 as a test fault. Studio's probe evidence stands. SS-028.

### X-4 · How to fix the audio backlog

- **Claim:** Principal Engineer: trim within about one second. The delay must return to 80 ms within 2 seconds.
- **Challenge:** Performance: that window causes dropouts. CTO had upheld the one-second approach.
- **Evidence:** Prototype on the real mixer: silent blocks went from 5 to 797 in 10 minutes (executed).
- **Resolution:** Chief: Principal's acceptance test is wrong. Her replacement is in SS-005. The design is still open: Performance's 10-second prototype gave 16 and 57 silent blocks where the new limit is 15.

### X-5 · Severity of "Go Live"

- **Claim:** Support: P2. UX: P3.
- **Challenge:** UX raised its own rating to P2. Accessibility and Product held P3.
- **Evidence:** Same code trace from all. No accidental broadcast was shown.
- **Resolution:** Chief: the rename is worth doing at P2. SS-015.

### X-6 · Review before going live, on by default

- **Claim:** Support: turn it on for new installations.
- **Challenge:** UX: P4. It would also change existing users and break a passing test.
- **Evidence:** `StudioExperienceTests.swift:718`; `StreamViewModel.swift:1421-1423`.
- **Resolution:** Chief: P4. Listed as an enhancement.

### X-7 · Severity of faint text in Capture

- **Claim:** UX: P3. Product upheld P3.
- **Challenge:** Accessibility: P2, because the text is needed to finish a task.
- **Evidence:** 3.77 to 3.80:1, measured. All agree on the numbers.
- **Resolution:** P2, by coordinator ruling. The Chief did not rule, the text is below the 4.5:1 limit, and the stricter rating applies.

### X-8 · How to test the hardened runtime

- **Claim:** CTO: apply the runtime flag and entitlements to ad hoc bundles.
- **Challenge:** Principal Engineer: the engine would then fail to load its own libraries.
- **Evidence:** A small ad hoc program with the runtime was refused its library (executed).
- **Resolution:** The corrected fix is in SS-024. The CTO has not replied. Nobody objected.

### X-9 · One entitlement file for everything

- **Claim:** CISO's Round 1 fix did not say how to sign nested code.
- **Challenge:** CISO, on her own finding: `--deep` with one file would give the engine device access and remove its JIT permission.
- **Evidence:** Entitlements read from build 24.
- **Resolution:** Sign inside-out with separate files. SS-024.

### X-10 · Removing the slider step

- **Claim:** Performance: remove `step:` and add key handling if needed.
- **Challenge:** Reliability: key handling is required, not optional.
- **Evidence:** One arrow press moved Rotation 1 degree with the step and 18 without (executed).
- **Resolution:** The corrected fix is in SS-011. The VoiceOver effect is OPEN.

### X-11 · The profiler during Edit timing

- **Claim:** Performance reported 517 and 567 ms medians.
- **Challenge:** Reliability: a profiler was attached to one of the two launches, and the report does not say so.
- **Evidence:** The run logs. The separate latency table had no profiler and agrees.
- **Resolution:** The finding stands. The disclosure is recorded in SS-011.

### X-12 · Migrating the appearance setting

- **Claim:** Chief: accept either capitalisation.
- **Challenge:** Accessibility: migrate only lowercase. A capitalised value is Voice's.
- **Evidence:** `SettingsStore.swift:162, 198`; `VoiceShadowsApp.swift:72`.
- **Resolution:** Lowercase only, in SS-007. The Chief did not object.

### X-13 · What the preferences export should cover

- **Claim:** UX: export only Wire's keys, or say plainly what is included.
- **Challenge:** Chief: it must cover all rooms. Support: say that it covers every room.
- **Evidence:** Studio's preferences domain holds every room's settings.
- **Resolution:** Chief's ruling applied in SS-002, with a plain statement. UX's warning about the 512 KiB limit still needs a check.

### X-14 · The fix for the Python need

- **Claim:** Product: ship an interpreter or helper, or back up natively. The notice is only interim.
- **Challenge:** Support: state the need before the user starts.
- **Evidence:** Code trace. The system Python on the review Mac is 3.9.6.
- **Resolution:** OPEN in part. The register keeps Product's full fix, because its test cannot pass with a notice alone. SS-021.

### X-15 · The backup path fix

- **Claim:** A simple change of `library` to `Shadowstudio/Wire`.
- **Challenge:** Support: that breaks the temporary folder command.
- **Evidence:** `mktemp` failed in three shells (executed).
- **Resolution:** The corrected variables are in SS-002. The Chief agreed.

### X-16 · The voice setup folder

- **Claim:** Product and Chief: change the default folder.
- **Challenge:** Support: do not change line 13 unless the app's lookup changes with it.
- **Evidence:** `StudioLocations.swift:51, 71, 89` looks in `Shadowstudio/Voice/Runtime`. The script uses `VoiceShadows/Runtime`.
- **Resolution:** Settled from source: the folder must change. SS-058.

### X-17 · Is the unreadable Wire picture real?

- **Claim:** Accessibility, QA and Support: perhaps a transition frame.
- **Challenge:** UX: still dark after 8 seconds. Chief: seen in two more runs.
- **Evidence:** Accessibility's fixture settled in 0.6 seconds but did not reproduce the shell.
- **Resolution:** Accepted as a defect at P2. OPEN whether it shows in a visible window. If so, P1. SS-006.

### X-18 · Citations for faint Capture text

- **Claim:** UX cited lines 181 and 394.
- **Challenge:** Product: the recovery and permission notes are at 359 and 492.
- **Evidence:** `CapturePopover.swift` read again for this record.
- **Resolution:** Product is right. All four lines are in SS-030.

### X-19 · Voice's inspector shortcut

- **Claim:** UX: Voice's ⌥⌘I toggles an inspector.
- **Challenge:** Product: it opens Clip Details and moves to the Clips tab.
- **Evidence:** `VoiceShadowsApp.swift:155-159`.
- **Resolution:** The source agrees with Product. ⌘K was split off as P4. SS-047.

### X-20 · How to detect orange text

- **Claim:** Accessibility's Round 1 test rejected `.orange` on text by source check.
- **Challenge:** Accessibility, reviewing the same rule elsewhere: a scan cannot tell text from symbols.
- **Evidence:** Correct symbol-only uses exist.
- **Resolution:** Test the inks' ratios and scan only text styles. SS-009.

### X-21 · Scope of the sleep fix

- **Claim:** Reliability: guard the queue.
- **Challenge:** QA: Quick Download uses another path, and Edit export has the same gap.
- **Evidence:** `VideoShadowsUI/AppModel.swift:564`; search of Edit's sources (traced).
- **Resolution:** Both are covered in SS-050 and SS-051.

### X-22 · The referrer concern

- **Claim:** CISO, Round 1: unverified.
- **Challenge:** CISO, cross-examination: a confirmed defect at P3.
- **Evidence:** Complete trace. No request was captured.
- **Resolution:** SS-038.

### X-23 · Were the guides checked?

- **Claim:** Support credited the guides because they exist.
- **Challenge:** Support, on her own work: the credit was overstated. The Chief agreed.
- **Evidence:** The paths inside them are wrong.
- **Resolution:** SS-002. The score was not changed.

### X-24 · How many tests were skipped?

- **Claim:** CISO and Product: one skipped.
- **Challenge:** Reliability and the coordinator: 46 skipped. QA: 22 XCTest skips, plus gated Swift tests.
- **Evidence:** The coordinator's baseline note says exit 0 and 46 skipped.
- **Resolution:** Settled: 46. The lower figures came from partial summary lines.

### X-25 · Splitting large files

- **Claim:** CTO: split three files when they next change.
- **Challenge:** Principal Engineer and Chief: no benefit in splitting for size.
- **Evidence:** None needed.
- **Resolution:** Preference. No defect.

### X-26 · Wrong timecode input

- **Claim:** QA: also reject `0x10`.
- **Challenge:** Chief: not worth fixing now.
- **Evidence:** `0x10` was read as 16 seconds (executed).
- **Resolution:** The comma decimal stays P3. The `0x10` part is optional. SS-043.

## 2. Scores

Round 1 scores stand as recorded. These comments are for later rounds.

| Reviewer and Round 1 score | Challenge | Outcome |
|---|---|---|
| Principal Engineer, 89 | CTO: about 83. The Import engine and several large files were not read, yet correctness got near-full marks. Performance: 89 follows from the evidence. | Chief: WRONG. About 80 to 83 is supportable. |
| CTO, 63 | Principal Engineer: 68 to 70 expected. Data formats and platform were marked too low, and one fault was counted twice. | Chief: slightly harsh. About 66 to 69 is supportable. The verdict does not change. |
| Reliability, 79 | QA: lifecycle at 8 of 10 counts one missing sleep activity, but Edit export lacks one too. The Chief: "no P1" was too easy while restore was unreachable. | No replacement total was given. |
| Performance, 76 | Reliability: follows from the findings. | Agreed. |
| UX, 76 | Product: generous if the Wire defect appears in a visible window. | OPEN until that check. |
| Product, 70 | UX and Support: follows from its own evidence. It does not mention "Go Live". | No change proposed. |
| CISO 76, QA 76, Accessibility 78, Support 78, Chief 63 | No one challenged a total. The Chief said QA, Support and Accessibility treated the Wire picture as transitional without proof, and that Support credited guides without checking their paths. | No replacement totals were given. |

## 3. Merged duplicates

| Kept as | Merged findings |
|---|---|
| SS-002 | CARO-S2, CPO-S1, and the library path part of SEC-S1 |
| SS-004 | SRE-S3, CX-S2 |
| SS-006 | UX-S1, CARO-S4, Accessibility concern 1 |
| SS-007 | UX-S2, CARO-S3 |
| SS-008 | A11Y-S2, CX-S1 |
| SS-015 | CX-S4, UX-S5 |
| SS-019 | QA-S7, CARO-S6 |
| SS-024 | CTO-S4, SEC-S3 |
| SS-032 | SRE-S4 and the Stream part of CTO-S6 |
| SS-046 | UX-S4, CX-S8 |
| SS-048 | UX-S7, CPO-S5, CX-S6 |
| SS-058 | CPO-S6, CARO-S8 |

## 4. Findings with no independent challenge

No other reviewer examined these. That is a gap, not a confirmation.

- P1: SS-001 (Wire notifications) and SS-003 (feed headlines). The Chief upheld her own finding.
- P2: SS-017, SS-018, SS-014, SS-016, SS-010 and SS-029.
- P2, re-checked only by the reviewer who raised them: SS-022 and SS-023.
- P3: most QA, CISO and Accessibility items, SS-060, SS-061, SS-051, SS-052 and SS-062.

## 5. Process notes

- The Chief found that no reviewer used the owner's scope change to skip something testable here. She called the Principal Engineer's unread code the nearest case.
- The Chief says Performance launched an installed app by accident, against the rules, and disclosed it. The Studio performance report does not mention it. The records officer did not find which product it was.

## Shadow Studio · 25 December 2026 · consolidated register

These IDs cover this review. Earlier IDs and dispositions remain below. Reporter and verifier numbers refer to files 02–12 via the reviewer key. Baseline line numbers are relative to the source at intake. The numbered reports retain supporting traces. Test names refer to the evidence index in 16. A documentation fix certifies only its stated scope.

01 Victoria Sterling · 02 Alexander Hayes · 03 Evelyn Morgan · 04 Rebecca Lawson · 05 Isabella Laurent · 06 Marcus Chen · 07 Nathan Brooks · 08 Amelia Foster · 09 Charlotte Bennett · 10 Sophia Mitchell · 11 Catherine Blackwood

### SS25-01 · P1 · Build

- Rebecca Lawson, Alexander Hayes, Catherine Blackwood reviewed `scripts/verify-engine.py:20,88`.
- **Observed behavior, cause and impact** — Frozen verifier imports missing wave then attempts WAV decoding of MP3.
- **Reproduction** — Run verifier on disposable engine copy.
- **Expected** — Complete speech, silence and browser checks.
- **Correction** — Decode host fixture to raw samples and use app import path. Implemented in `8801e2c`.
- **Independent verification** — Rebecca Lawson, Alexander Hayes. ss-verifybase failed. ss-verify1 · one speech region in 97.2 s, silence negative, local browser passed.
- **Disposition** — Locally verified.

### SS25-02 · P1 · Storage

- Nathan Brooks, Alexander Hayes, Catherine Blackwood reviewed `media_tools.py:331`.
- **Observed behavior, cause and impact** — Float decoder lacks space budget and can exhaust volume.
- **Reproduction** — Try one-hour clip with cached model and 64 MiB free.
- **Expected** — Leave 512 MiB reserve.
- **Correction** — Budget duration and recheck during decode. Implemented in `8801e2c`.
- **Independent verification** — Nathan Brooks, Alexander Hayes. ss-engine2 and ss-sre-probe · before and after model initialization, reserve callback and invalid duration.
- **Disposition** — Locally verified.

### SS25-03 · P1 · Reliability

- Rebecca Lawson reviewed `SampleReads.swift:56`.
- **Observed behavior, cause and impact** — Hosted ClipShadowsTests crashed in blocking read, lifetime after stop unproven.
- **Reproduction** — See hosted mac job 160097552935 signal 11.
- **Expected** — Cancel without crash or hang.
- **Correction** — Retain reader through worker completion and stress cancellation. Implemented in `2ab387f`.
- **Independent verification** — Rebecca Lawson. ss-samples-before2 failed, ss-samples passed. Reader lifetime repaired. Hosted signal 11 requires a candidate rerun.
- **Disposition** — Open P1. Lifetime correction verified, hosted crash unresolved.

### SS25-04 · P2 · Build

- Victoria Sterling reviewed `scripts/bundle.py:74`.
- **Observed behavior, cause and impact** — Matching metadata permits empty non-executable Import helper.
- **Reproduction** — Truncate cached executable and rebuild.
- **Expected** — Rebuild invalid helper.
- **Correction** — Check usable file before reuse. Implemented in `8801e2c, caae47c`.
- **Independent verification** — Victoria Sterling. ss-scripts4 · reject empty or non-executable engine. CTO also checked malformed metadata.
- **Disposition** — Locally verified.

### SS25-05 · P2 · Testing

- Alexander Hayes reviewed `FFmpegInstallerTests.swift:29,104`.
- **Observed behavior, cause and impact** — Unsynchronized stop closes the listener twice risking descriptor reuse.
- **Reproduction** — Trace explicit stop and deinit during requests.
- **Expected** — One teardown only.
- **Correction** — Synchronize shutdown and close exactly once. Implemented in `c4deb0e`.
- **Independent verification** — Alexander Hayes. Hayes thread sanitizer and ss-suite1 · six installer cases, repeated stop after transfer.
- **Disposition** — Locally verified.

### SS25-06 · P2 · Setup

- Alexander Hayes, Nathan Brooks, Charlotte Bennett, Sophia Mitchell, Catherine Blackwood reviewed `InspectorSidebar.swift:684, Guide.md:184`.
- **Observed behavior, cause and impact** — Install action opens browser without installing.
- **Reproduction** — Open Stream Output without FFmpeg.
- **Expected** — Match displayed action to outcome.
- **Correction** — Name website action and explain external setup. Implemented in `cd13fc7`.
- **Independent verification** — Charlotte Bennett, Sophia Mitchell. ss-scripts4, Stream tests and help. Website and manual setup named. No automatic install claimed.
- **Disposition** — Locally verified.

### SS25-07 · P2 · Privacy

- Evelyn Morgan reviewed `KeychainStore.swift:69, SettingsStore.swift:321`.
- **Observed behavior, cause and impact** — Default file-based Keychain cannot enforce requested data protection classes.
- **Reproduction** — Compare dictionaries with Apple TN3137.
- **Expected** — Describe actual behavior.
- **Correction** — Keep existing service identities and document limits. Implemented in `cd13fc7`.
- **Independent verification** — Evelyn Morgan. Source comparison and TN3137. Documentation corrected. No credential migration or new protection guarantee.
- **Disposition** — Locally verified.

### SS25-08 · P3 · Empty states

- Isabella Laurent reviewed `ContentView.swift:25–47, StoryInspector.swift:120–130, InspectorView.swift:11–16`.
- **Observed behavior, cause and impact** — No results yet readers prompt for selection.
- **Reproduction** — Open empty Wire and Import.
- **Expected** — Give usable first action.
- **Correction** — Use empty-state guidance. Implemented in `cd13fc7`.
- **Independent verification** — Isabella Laurent. Wire and Import before and after renders plus empty and filtered source cases.
- **Disposition** — Locally verified.

### SS25-09 · P3 · Resource use

- Marcus Chen reviewed `FFmpegInstaller.swift:171`.
- **Observed behavior, cause and impact** — Unchecked aggregate length lets dormant installer consume excessive space.
- **Reproduction** — Use oversized loopback fixture.
- **Expected** — Stop oversized transfer without replacing old copy.
- **Correction** — Enforce size ceiling. Implemented in `c4deb0e`.
- **Independent verification** — Alexander Hayes, Marcus Chen. Declared and chunked limits. Old tool survives oversized transfer. See Hayes transfer evidence.
- **Disposition** — Locally verified.

### SS25-10 · P2 · Accessibility

- Amelia Foster reviewed `AlertsView.swift:52`.
- **Observed behavior, cause and impact** — Repeated actions omit alert or story identity.
- **Reproduction** — Compare names with multiple alerts and hits.
- **Expected** — Identify target in each name.
- **Correction** — Include row metadata. Implemented in `cd13fc7`.
- **Independent verification** — Amelia Foster. WireRoomTests and AlertsView control bindings. Live rotor pending.
- **Disposition** — Locally verified.

### SS25-11 · P3 · Help

- Amelia Foster reviewed `LibraryPane.swift:266`.
- **Observed behavior, cause and impact** — Offline clip advertises append when double-click relinks.
- **Reproduction** — Check missing media.
- **Expected** — Describe actual action.
- **Correction** — Use one state-aware tip. Implemented in `cd13fc7`.
- **Independent verification** — Amelia Foster. Clip InterfaceTests and help bindings for offline and online clips.
- **Disposition** — Locally verified.

### SS25-12 · P3 · Help

- Sophia Mitchell reviewed `StoryStore.swift:64`.
- **Observed behavior, cause and impact** — Backups help path omits Wire Help.
- **Reproduction** — Review damaged-store message.
- **Expected** — Give exact recovery route.
- **Correction** — Name correct topic. Implemented in `cd13fc7`.
- **Independent verification** — Sophia Mitchell. WireRoomTests and Help topic trace.
- **Disposition** — Locally verified.

### SS25-13 · P2 · Privacy

- Sophia Mitchell reviewed `SupportReport.swift:57`.
- **Observed behavior, cause and impact** — Report claims every personal word is masked despite retained vocabulary.
- **Reproduction** — Use unquoted known vocabulary.
- **Expected** — Explain remaining review need.
- **Correction** — Tell user to review before sharing. Implemented in `cd13fc7`.
- **Independent verification** — Evelyn Morgan, Sophia Mitchell. ss-ciso-check and ShellTests · warning persisted in saved report.
- **Disposition** — Locally verified.

### SS25-14 · P2 · Installer

- Rebecca Lawson reviewed `FFmpegInstaller.swift:171, FFmpegInstallerTests.swift:134`.
- **Observed behavior, cause and impact** — The baseline installer test reported a missing staging file during removal. Inspection confirmed redundant cleanup after rename. The old cleanup ignored its error, so the precise source of the propagated error remains unproven.
- **Reproduction** — Run installer success case repeatedly.
- **Expected** — Clean up only owned staging.
- **Correction** — Avoid second cleanup after publish and retest. Implemented in `c4deb0e`.
- **Independent verification** — Alexander Hayes. Baseline missing-file error after publish. ss-suite1 and sanitized fixture passed. Earlier exact system error not deterministic.
- **Disposition** — Locally verified for exclusive staging and cleanup only. Monitor for recurrence.

### SS25-15 · P3 · Build

- Alexander Hayes, Victoria Sterling reviewed `scripts/bundle.py:195`.
- **Observed behavior, cause and impact** — Malformed build records crash package diagnostics instead of reporting failure.
- **Reproduction** — Load null, list or invalid JSON metadata.
- **Expected** — Report a clear bundle problem.
- **Correction** — Check metadata and package types before reading. Implemented in `caae47c`.
- **Independent verification** — Victoria Sterling, Rebecca Lawson. ss-scripts4 and independent malformed-record fixtures. Both bad metadata and independent notice gaps reported.
- **Disposition** — Locally verified.


### Triage boundary

A protection class on the macOS login Keychain is a policy-description issue in this review. No disclosure was observed. Optional enhancements, subjective preferences, and unverified live behaviors are tracked outside the count. Commit membership alone does not establish a repair.

Carry forward SS-025 P2 for intended distribution. A clean ad hoc binary-name scan is supporting evidence only. The previous board also retained five P3 dispositions covering SS-127, SS-125, SS-114, SS-113 and SS-062, including the last by design. See [record 19](19-REMAINING-IMPROVEMENTS.md). Historical counts stay separate from new findings.

---

## Earlier board record

# Shadow Studio · Defect register

Baseline 7e8ded5 (application code b14c0a5, build 24). Merged from the eleven Round 1 reviews, the test matrix and all eleven cross-examinations. The Chief's Phase 3 rulings are applied. The records officer judged nothing new. Notes marked "Records check" report source lines or file names read to settle a conflict.

Updated on 23 December 2026, for `review/ss-shell` at a46d52a. The Round 4 review checked 0ac90d2. Later corrections were checked at the commits named in each entry. **The product was last checked in full at e2528bf.** After it, da980fc and a46d52a change only `.github/workflows/checks.yml`. The Chief has ruled on severities. **The Chief's final decision is in `20-FINAL-RELEASE-DECISION.md`: CONDITIONALLY APPROVED, for the owner's own use on the owner's own Mac, with a score of 97.0.** It does not allow giving the app to anyone else, because SS-025 is open. The full account is in `15-CORRECTION-LOG.md`. The test runs are in `16-REGRESSION-REPORT.md`. What stays open is in `19-REMAINING-IMPROVEMENTS.md`.

**Totals:** 127 defects in 128 entries. SS-023 and SS-088 are one fault with two numbers. Both entries stay. The fault is counted once, under SS-023, at P2, and SS-088 is left out of the table. A script counted the table from the entries below, not from the earlier totals.

| Status | P1 | P2 | P3 | P4 | Total |
|---|---:|---:|---:|---:|---:|
| Verified by running | 5 | 28 | 63 | 10 | 106 |
| Verified by running, with a part checked by reading | 0 | 4 | 9 | 1 | 14 |
| Checked by reading only | 0 | 0 | 1 | 0 | 1 |
| Verified for the app's present design only | 0 | 0 | 1 | 0 | 1 |
| Verified in part, one path open | 0 | 0 | 1 | 0 | 1 |
| Open, cause unknown | 0 | 0 | 1 | 0 | 1 |
| Reopened, not finished | 0 | 0 | 1 | 0 | 1 |
| Open: a confirmed P2 and an owner's decision (SS-025) | 0 | 1 | 0 | 0 | 1 |
| Partly done by design, completed part checked by reading | 0 | 0 | 1 | 0 | 1 |
| **Total** | **5** | **33** | **78** | **11** | **127** |

No defect is rated P0. **Open P0: none. Open P1: none. Open P2: one, SS-025.** SS-025 is both a confirmed open P2 and an owner's decision. Its notices are corrected and verified. Whether the app may be distributed with x264, x265 and FFmpeg is not settled, and calling it a decision does not close it. No other fault above P3 is known.

**Not finished besides SS-025:** SS-113 (P3, housekeeping of the review), SS-114 (P3, settled only for the app's present design), SS-125 (P3, one path open) and SS-127 (P3, a test that hung once on GitHub, cause unknown, not seen in the next run). The Chief ruled that all four may stay, with conditions. SS-127 stays open. The conditions are in `19-REMAINING-IMPROVEMENTS.md`.

**Severities:** the Chief confirmed the ratings of SS-005, SS-085 and SS-098 to SS-125 in the final review. In the final decision the Chief confirmed P3 for SS-126 and SS-127, and lowered SS-128 from P3 to P4. The CISO had rated SS-128 P3, and QA P4.

**The isolation audit.** Six readers looked for every way that a test, a probe, a script or a development copy can reach the owner's real settings, saved keys, folders or launch jobs. A skeptic tried to disprove each finding. A critic looked for what all of them had missed. SS-100 to SS-113 come from this audit. Their severities are the skeptic's, or the coordinator's for the critic's findings. None of SS-099 to SS-112 affects customers of the shipped app. In those entries, "reached on 22 December" says whether it happened that day.

**Later defects that came from the review's own work.** Some Round 2 defects did too, and their entries say so.

- SS-085: a test added during this review saved its settings over those of the installed app on this Mac. The earlier values cannot be recovered.
- SS-095: the correction of SS-069 made a hostile feed slow.
- SS-098: the correction of SS-084 and two tests did not agree about GitHub's runner.
- SS-099: a test added by this review does not compile in release mode.
- SS-107: the test was added by this review (73d6436).
- SS-108: the correction of SS-085 has a side effect in test copies.
- SS-113: the review's own builds left copies of the app that macOS lists.
- SS-115: the test that came with SS-097 asked for more contrast than macOS itself gives.
- SS-116: the correction of SS-023 and SS-088 made Import slow on a hostile title. The first correction of SS-116 could then show hidden text in a report.
- SS-117: the correction of SS-093 missed a quick resume.
- SS-118: the correction of SS-090 made one failure silent.
- SS-122: the test helper of SS-085 could remove a folder that it had not made.
- SS-124: the correction of SS-120 ignored what the customer did afterwards.
- SS-128: the watcher added for SS-127 could fail a good run on GitHub.

**Status words.**

- "Verified by running (Round *n*, *reviewer*)": that reviewer ran the product's code, a test or a check, or measured the result. Round 2 checked 41acb81. Round 3 checked e4dfff0. Round 4 checked 0ac90d2. "After Round 4" means a check of a later correction by a reviewer, on the commit named in the entry. A result does not cover later changes.
- "Isolation check": an independent checker, not one of the eleven reviewers and not the engineer, ran the correction.
- "Checked by reading": the reviewer read the source and did not run the corrected part. Earlier versions of this register said "verified by trace".
- "Corrected, verification pending": the correction is merged. No independent reviewer has checked it.
- "Open for one path": the correction holds for the paths named, and one is not corrected.
- "Reopened": a reviewer found a part that still fails. Another reviewer's pass does not cancel that.

Each entry has a result line for each round, with the evidence and its limits. The results come from the reviewers' verification records and from their reports, `02` to `11`.

**Who checked what:** no correction in this register is without a check. QA checked the last test setup of SS-114 in the final review. Only SS-071 was checked by reading alone. SS-098, SS-123 and SS-126 were read by reviewers, and their tests or checks then passed in GitHub's run on da980fc. The Chief read that log and ruled that it counts. She ran the old and new lines of SS-128 herself. For SS-118 and SS-121, QA checked the correction, not the reviewer who raised the defect. Support, who raised SS-121, has since read that correction and closed it.

**Changes in Round 4 and after it:** Round 4 checked every pending correction, and SS-099 to SS-112. All of them hold. SS-113 was reopened. SS-114 to SS-125 are new. The first correction of SS-116 was reopened twice, and the one of SS-124 once, before they held. SS-126 came last, from GitHub's run on bcfc1a0. SS-127 came from the run on 9c7859a, and SS-128 from the change made because of it.

**Changes after Round 3:** the corrections for SS-023, SS-048, SS-086, SS-088, SS-089, SS-090 and SS-093 were merged in f9703a8, and the test side of SS-085 in 96ec9c0. SS-098 to SS-113 were new.

**Changes in Round 3:** SS-023, SS-039, SS-048 and SS-076 were reopened, all at P3. SS-085 to SS-097 are new.

**Changes in Round 2:** SS-010, SS-022, SS-023 and SS-061 were reopened. SS-048 was incomplete, and SS-041 had not been done. All six were then corrected. SS-066 to SS-084 are new. UX-S11 is part of SS-048. SS-011, SS-012, SS-026, SS-028, SS-032 and SS-040 gained smaller additions. Open small items are in section 9.

**Earlier changes:** SS-006 moved from P2 to P1, because it was reproduced in a visible window. SS-064 and SS-065 were found in the first correction phase. No ID was renumbered.

**Distribution gate:** SS-025, an open P2 and an owner's decision. The app must not be given to anyone else, free or paid, until it closes. It closes when a qualified person confirms in writing how the app may be distributed and the app follows those terms, or when the affected parts are removed or replaced and the full check passes again. It does not block the owner's own use.

**How to read evidence.** *Executed*: someone ran product code, the packaged probe, a fixture or a system call. Fixtures are named as such. *Measured*: a number, or the contents of a built file, was read with a tool. *Traced*: the source was read and nothing was run.

**Verifiers.** For SS-001 to SS-065, the named verifier did not raise the defect and must not fix it. New Round 2 defects go back to the reviewer who raised them, and some also to a second one. No one checks a correction of their own. The reviewers wrote none of the corrections, so their results in every round count as independent.

**Coordinator ruling, SS-030:** P2. The text measures about 3.8:1, below the 4.5:1 limit both products use, and the stricter rating applies when reviewers disagree and the Chief did not rule.

## 1. Summary

| ID | Severity | Title | Source findings | Fix group | Status |
|---|---|---|---|---|---|
| SS-001 | P1 | Wire notifications can never be enabled or delivered | CARO-S1 | Wire | Verified by running (Round 2, QA) |
| SS-002 | P1 | Backup and maintenance guides point at another app's library | CARO-S2, CPO-S1, SEC-S1 (part) | Documentation | Verified by running (Round 2, QA) |
| SS-003 | P1 | Photo details can replace a story's headline and summary | QA-S1 | Wire | Verified by running (Round 2, Principal Engineer) |
| SS-004 | P1 | A restored Import backup cannot be used | SRE-S3, CX-S2 | Import | Verified by running (Round 2, Principal Engineer) |
| SS-005 | P2 | The live audio mixer never removes a backlog | PSE-S1; Performance cross-examination (slow clock) | Stream and StudioKit | Verified by running (Round 2, Reliability) |
| SS-006 | P1 | On a light Mac, Wire stays dark with an unreadable inspector, and the probe passes | UX-S1, CARO-S4; A11Y concern 1, QA and CX concerns | Edit, Capture and shell | Verified by running (Round 2, Principal Engineer) |
| SS-007 | P2 | Wire and Voice overwrite each other's appearance setting | UX-S2, CARO-S3 | Wire | Verified by running (Round 2, QA) |
| SS-008 | P2 | Menu shortcuts take text-editing keys while a caption is being typed | A11Y-S2, CX-S1 | Edit, Capture and shell | Verified by running (Round 2, Principal Engineer) |
| SS-009 | P2 | Problem messages in orange are too faint in light mode | A11Y-S3 | Wire | Verified by running (Round 2, UX) |
| SS-010 | P2 | Finished and failed jobs are not announced in four rooms | A11Y-S1 | Edit, Capture and shell | Verified by running (Rounds 3 and 4, Accessibility), with two parts of Stream and the engine setup buttons checked by reading |
| SS-011 | P2 | Opening Edit freezes the app for about half a second | PERF-S1 | Edit, Capture and shell | Verified by running (Round 2, Reliability). Round 2 addition (speed check): Verified by running (Round 3, Performance) |
| SS-012 | P2 | A Voice take is lost from the app if Studio stops mid-recording | SRE-S1 | Voice | Verified by running (Round 2, Principal Engineer). Round 2 addition (kept passage): Verified by running (Round 3, Reliability) |
| SS-013 | P2 | Voice keeps no previous copy of its index | SRE-S2 | Voice | Verified by running (Round 2, Principal Engineer) |
| SS-014 | P2 | Edit projects and their copied media cannot be deleted | CX-S3 | Edit, Capture and shell | Verified by running (Round 2, Reliability) |
| SS-015 | P2 | "Go Live" opens a room in Edit and starts a broadcast in Stream | CX-S4, UX-S5; Product cross-examination | Edit, Capture and shell | Verified by running (Round 2, Principal Engineer) |
| SS-016 | P2 | No app-wide support report and no uninstall help | CX-S5; SRE documentation note | Edit, Capture and shell | Report privacy: Verified by running (Round 2, CISO). The rest: Verified by running (Round 3, Support), with the removal steps partly checked by reading |
| SS-017 | P2 | Valid feed dates are rejected or read as the year 26 | QA-S2 | Wire | Verified by running (Round 2, Principal Engineer) |
| SS-018 | P2 | Ordinary subtitle files are refused or show markup | QA-S3 | Edit, Capture and shell | Verified by running (Round 2, Support) |
| SS-019 | P2 | Wire's parsing, notices and settings have almost no tests | QA-S7, CARO-S6 | Wire | Verified by running (Round 2, Reliability) |
| SS-020 | P2 | An older Agent News Bot library is never found | CPO-S2 | Wire | Verified by running (Round 2, QA) |
| SS-021 | P2 | Wire backup and import need a separate Python | CPO-S3 | Wire | Verified by running (Round 2, Reliability) |
| SS-022 | P2 | The app states a false network boundary, and its privacy document covers one room | SEC-S1 | Documentation | Verified by running (Round 3, CISO) |
| SS-023 | P2 | Import support reports keep addresses and credentials they promise to remove | SEC-S2 | Import | Verified by running (Round 4, CISO and Performance) |
| SS-024 | P2 | Tested bundles are signed differently from shipped ones, and no committed check covers the result | CTO-S4, SEC-S3; CARO concern | Build and packaging | Verified by running (Round 2, QA) for local signing. Checked by reading (Round 2, QA) for release signing |
| SS-025 | P2 | x264, x265 and FFmpeg ship without notices | CTO-S2 | Build and packaging | Open, a confirmed P2 and an owner's decision: the licence question for x264, x265 and FFmpeg. Notices: Verified by running (Round 2, CISO) |
| SS-026 | P2 | The release engine is built from another project's environment | CTO-S3; SEC-S7 (part) | Build and packaging | Verified by running (Round 2, Reliability). Round 2 addition (clean engine build): Verified by running (Round 3, CTO) |
| SS-027 | P2 | The Import engine has no Python tests here | CTO-S5 | Import | Verified by running (Round 2, QA) |
| SS-028 | P2 | The test runner draws a different control style from the shipped app | Principal Engineer cross-examination (no ID) | Build and packaging | First correction: Checked by reading and by viewing pictures (Round 2, UX). Round 2 addition (two added suites): Verified by running (Round 3, CTO) |
| SS-029 | P2 | Opening a project package does not show Edit | CARO-S5 | Edit, Capture and shell | Verified by running (Round 2, QA) |
| SS-030 | P2 | Small secondary text in Capture is too faint | UX-S3 | Edit, Capture and shell | Verified by running (Round 2, Performance) |
| SS-031 | P3 | The app is stamped with SDK 15.0 by accident | CTO-S1 | Build and packaging | Verified by running (Round 2, Performance) |
| SS-032 | P3 | Unreadable Stream scenes or profiles are silently replaced | SRE-S4, CTO-S6 (Stream part) | Stream and StudioKit | Verified by running (Round 2, Principal Engineer). Round 2 addition (Guide text): Verified by running (Round 3, Principal Engineer) |
| SS-033 | P3 | The Import engine writes to a library from a newer version | CTO-S6 (Import part); SRE concern | Import | Verified by running (Round 2, QA) |
| SS-034 | P3 | Voice drops data written by a newer version | CTO-S6 (Voice part) | Voice | Verified by running (Round 2, Reliability) |
| SS-035 | P3 | CI actions and FFmpeg are not pinned | CTO-S7; CISO enhancement | Build and packaging | Verified by running (Round 2, QA) |
| SS-036 | P3 | Replacing a voice clip on an exFAT drive fails with the wrong advice | PSE-S2 | Voice | Verified by running (Round 2, Reliability) |
| SS-037 | P3 | Import drops the HttpOnly flag from cookies | SEC-S4 | Import | Verified by running (Round 2, Principal Engineer) |
| SS-038 | P3 | Downloads send the full page address to the media host | SEC-S9 (was CISO concern 1) | Import | Verified by running (Round 2, QA) |
| SS-039 | P3 | There is no private way to report a vulnerability | SEC-S5 | Documentation | Verified by running (Round 4, CISO), with the page checked by reading |
| SS-040 | P3 | Removed Import history cannot be erased | SEC-S6 | Import | Verified by running (Round 2, Reliability). Round 2 addition (failure messages): Verified by running (Round 3, Reliability) |
| SS-041 | P3 | Voice packages are installed without hash checks | SEC-S7 | Voice | Verified by running (Round 3, CTO) |
| SS-042 | P3 | Two links in the bundled privacy document are broken | SEC-S8 | Documentation | Verified by running (Round 2, QA) |
| SS-043 | P3 | Go to Timecode rejects a comma decimal | QA-S4 | Edit, Capture and shell | Verified by running (Round 2, Support) |
| SS-044 | P3 | Dated file names use the region's calendar and digits | QA-S5 | Stream and StudioKit | Verified by running (Round 2, Reliability) |
| SS-045 | P3 | Weather cuts off decimals and always uses American units | QA-S6 | Wire | Verified by running (Round 2, Principal Engineer) |
| SS-046 | P3 | Settings in Capture opens a window with one button | UX-S4, CX-S8 | Edit, Capture and shell | Verified by running (Round 2, QA) |
| SS-047 | P3 | The inspector shortcut differs between rooms | UX-S6 (inspector part) | Edit, Capture and shell | Verified by running (Round 2, Support) for Edit. Checked by reading (Round 2, Support) for the other rooms |
| SS-048 | P3 | Old product names and versions appear to customers | UX-S7, CPO-S5, CX-S6; CTO cross-examination (part); CARO preference | Import | Verified by running (Round 4, QA and Product) |
| SS-049 | P3 | A 35 MB library ships that nothing uses | PERF-S2 | Build and packaging | Verified by running (Round 2, CTO) |
| SS-050 | P3 | Import does not prevent idle sleep during downloads | SRE-S5 | Import | Verified by running (Round 2, Principal Engineer) |
| SS-051 | P3 | Edit export allows idle sleep | QA cross-examination (no ID) | Edit, Capture and shell | Verified by running (Round 2, Reliability) |
| SS-052 | P3 | Edit's stall check counts time asleep | QA cross-examination (no ID) | Edit, Capture and shell | Verified by running (Round 2, Performance) |
| SS-053 | P3 | ⌘⌫ does nothing in the capture preview | A11Y-S4 | Edit, Capture and shell | Verified by running (Round 2, UX) |
| SS-054 | P3 | The capture card closes before a VoiceOver user can reach it | A11Y-S5 | Edit, Capture and shell | Verified by running (Round 2, Support) |
| SS-055 | P3 | Moving a capture region does not speak its position | A11Y-S6 | Edit, Capture and shell | Verified by running (Round 2, QA) |
| SS-056 | P3 | Three Wire text colours are just below the contrast limit | A11Y concern 4 | Wire | Verified by running (Round 2, UX) |
| SS-057 | P3 | The setup guide leaves out large downloads and tools | CPO-S4 | Documentation | Verified by running (Round 2, QA) |
| SS-058 | P3 | The voice setup script uses the old app's folder and name | CPO-S6, CARO-S8 | Voice | Verified by running (Round 2, Reliability) |
| SS-059 | P3 | Wire's Help shortcut does nothing | CPO-S7 | Wire | Verified by running (Round 2, QA) |
| SS-060 | P3 | "Wire Help" opens an empty window before Wire is opened | CARO-S7 | Edit, Capture and shell | Verified by running (Round 2, Product) |
| SS-061 | P3 | Some Edit errors give no next step | CX-S7 | Edit, Capture and shell | Verified by running (Round 3, Product and QA) |
| SS-062 | P3 | The Import engine keeps unused Qt and Linux code | CTO cross-examination (no ID) | Import | Partly done, by design. Completed part: Checked by reading (Round 2, Principal Engineer) |
| SS-063 | P4 | The resampling test checks unused code | PSE-S3 | Stream and StudioKit | Verified by running (Round 2, CTO) |
| SS-064 | P2 | Edit timeline does not scroll back to the playhead at the app's design version | Correction phase (no reviewer ID) | Edit, Capture and shell | Verified by running (Round 2, Performance) |
| SS-065 | P2 | Import preview images are cut off at 4,000 characters | Correction phase (no reviewer ID) | Import | Verified by running (Round 2, Principal Engineer) |
| SS-066 | P3 | A build can package an old Import engine | CTO-S8 | Build and packaging | Verified by running (Round 3, CTO) |
| SS-067 | P3 | Two shipped libraries have no licence text, and the check allows it | SEC2-S1 | Build and packaging | Verified by running (Round 3, CTO) |
| SS-068 | P2 | Restore calls a good Import backup damaged | PSE-S4 | Import | Verified by running (Round 3, Principal Engineer) |
| SS-069 | P3 | Some feeds lose their date | PSE-S5 | Wire | Verified by running (Round 3, Principal Engineer) |
| SS-070 | P3 | An earlier Import restore can come back | PSE-S6 | Import | Verified by running (Round 3, Principal Engineer) |
| SS-071 | P3 | Edit's disk-image tests fail in the normal temporary folder | QA-S8 | Edit, Capture and shell | Checked by reading (Rounds 3 and 4, QA) |
| SS-072 | P3 | Instructions on empty pages in Import and Wire are too faint | UX-S8 | Wire | Verified by running (Round 3, UX) |
| SS-073 | P3 | Import shows a green "running" dot beside "Library unavailable" | UX-S9 | Import | Verified by running (Round 3, UX) |
| SS-074 | P3 | Voice's "Clipped" warning is too faint in light mode | UX-S10 | Voice | Verified by running (Round 3, UX), with the recording timer checked by reading |
| SS-075 | P3 | Sleep can end automatic captions | PERF-S3 | Edit, Capture and shell | Verified by running (Round 3, Performance) |
| SS-076 | P3 | Other small text in Capture is too faint | PERF-S4 | Edit, Capture and shell | Verified by running (Round 4, UX and Accessibility) |
| SS-077 | P3 | A second open copy can overwrite Voice changes | SRE-S6 | Voice | Verified by running (Round 3, Principal Engineer and Reliability) |
| SS-078 | P3 | Left and Right on a focused Edit slider move the playhead | A11Y-S7 | Edit, Capture and shell | Verified by running (Round 3, Accessibility) |
| SS-079 | P3 | The README explains the app only after maintenance notes | CPO-S8 | Documentation | Verified by running (Round 3, Product) |
| SS-080 | P3 | A project in the Trash cannot be recognised | CX2-S1 | Edit, Capture and shell | Verified by running (Round 3, Support), with Finder's Put Back checked by reading |
| SS-081 | P3 | The removal steps leave out private copies | CX2-S2 | Documentation | Verified by running (Round 3, CISO and Support) |
| SS-082 | P3 | The Guide's inspector shortcut row leaves out two rooms | CX2-S3 | Documentation | Verified by running (Round 3, Support) |
| SS-083 | P3 | A missing blank line puts subtitle times into a caption | CX2-S4 | Edit, Capture and shell | Verified by running (Round 3, QA and Support) |
| SS-084 | P3 | The packaged Import engine names private folders on the build Mac | Coordinator finding (no reviewer ID) | Build and packaging | Test build: Verified by running (Round 3, CISO and CTO). Release build: Verified by running (Round 4, CTO) |
| SS-085 | P2 | A test run could replace the installed app's Wire settings | Coordinator (no reviewer ID) | Wire | Verified by running (Round 4, CTO, Principal Engineer, CISO, QA and Reliability) |
| SS-086 | P3 | After an incomplete erase, Import turns off the command it recommends | CX3-S1 | Import | Verified by running (Round 4, UX, Reliability, Accessibility and Support) |
| SS-087 | P3 | Wire's "Library unavailable" page does not lead to the instructions it names | CX3-S2 | Wire | Verified by running (Round 4, UX, Accessibility and Support), with the button name checked by reading |
| SS-088 | P3 | An address typed without https:// can keep its path in Import's report | CX3-S3; CISO remainder of SS-023 | Import | Verified by running (Round 4, CISO, Performance and Support). Counted under SS-023 |
| SS-089 | P3 | One link with a name and password hides the rest of a page in Import | SEC3-S1 | Import | Verified by running (Round 4, CISO and Performance) |
| SS-090 | P3 | Import never says that a library with damaged pages is damaged | SRE-S7 | Import | Verified by running (Round 4, Reliability) |
| SS-091 | P3 | Voice's sample script says an old product name | UX-S12 | Voice | Verified by running (Round 4, UX) |
| SS-092 | P3 | Wire's Reading settings state the wrong default | UX-S13 | Wire | Verified by running (Round 4, UX and Product) |
| SS-093 | P2 | Pause Queue in Import does not stay paused | CPO-S9 | Import | Verified by running (Round 4, Principal Engineer, QA, Performance, Reliability, Accessibility and Product) |
| SS-094 | P3 | Wire sends customers to VideoBot, not to Import | CPO-S10 | Wire | Verified by running (Round 4, Product and Support) |
| SS-095 | P3 | A hostile feed can keep Wire busy for over a minute | PSE-S7 | Wire | Verified by running (Round 4, Principal Engineer and Performance) |
| SS-096 | P3 | Voice does not speak that voice files are missing | A11Y-S8 | Voice | Verified by running (Round 4, Accessibility) |
| SS-097 | P4 | The selected-row test never draws a coloured selection | A11Y-S9 | Stream and StudioKit | Verified by running (Round 4, CTO and Accessibility) |
| SS-098 | P3 | Two bundle path tests fail on GitHub's runner | GitHub run on 96ec9c0 (no reviewer ID) | Build and packaging | Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (Round 4, CTO) |
| SS-099 | P2 | A Capture test does not compile in release mode, so GitHub's checks fail | GitHub run on 22352c6 (no reviewer ID) | Edit, Capture and shell | Verified by running (isolation check; Round 4, QA and CTO) |
| SS-100 | P2 | A test or development copy uses the owner's real folders in every room | Isolation audit, confirmed | Edit, Capture and shell | Verified by running (Round 4, Principal Engineer, CISO and Product) |
| SS-101 | P3 | A development run without an app bundle uses the older StreamShadows app's saved keys | Isolation audit, confirmed | Stream and StudioKit | Verified by running (Round 4, CISO) |
| SS-102 | P3 | The app built by the README's steps carries the installed app's identity | Isolation audit, confirmed | Build and packaging | Verified by running (isolation check; Round 4, CTO) |
| SS-103 | P3 | The documented release launch check runs on the owner's real settings | Isolation audit, confirmed | Build and packaging | Verified by running (Round 4, CISO) |
| SS-104 | P4 | All test builds share one settings file, and the probe leaves values in it | Isolation audit, confirmed | Edit, Capture and shell | Verified by running (isolation check), and checked by reading (Round 4, Principal Engineer) |
| SS-105 | P3 | Each probe run leaves two new settings files in the owner's Preferences folder | Isolation audit, confirmed | Edit, Capture and shell | Verified by running (isolation check), and checked by reading (Round 4, Reliability) |
| SS-106 | P4 | The full test run lists the owner's captures folder, and the guard test has gaps | Isolation audit, confirmed; its critic, for two parts | Edit, Capture and shell | Verified by running (Round 4, QA and CTO) |
| SS-107 | P4 | An Import engine test may ask a device on the owner's network for a file | Isolation audit; confirmed in Round 4 | Import | Verified by running (isolation check; Round 4, QA) |
| SS-108 | P4 | In a test copy, Wire's Back Up Agent News Bot reads a made-up settings name | Isolation audit, skeptic | Wire | Verified by running (Round 4, Support) |
| SS-109 | P4 | A Stream test counts the files in the owner's Preferences folder | Isolation audit, skeptic | Stream and StudioKit | Verified by running (Round 4, QA) |
| SS-110 | P3 | Any copy of Import can switch off the owner's background queue | Isolation audit, critic; confirmed in Round 4 | Import | Verified by running (Round 4, CISO and Reliability) |
| SS-111 | P4 | Outside an app bundle, Voice keeps its library in the folder it was started from | Isolation audit, critic; confirmed in Round 4 | Voice | Verified by running (Round 4, Reliability and Product) |
| SS-112 | P4 | Every test build offers itself to Finder as an editor for the owner's project files | Isolation audit, critic; confirmed in Round 4 | Build and packaging | Verified by running (isolation check; Round 4, CTO) |
| SS-113 | P3 | The review's builds left copies of the app that macOS lists as apps | Isolation audit | Coordinator | Reopened (Round 4, Reliability) |
| SS-114 | P3 | On macOS 27.0.1, a test of Import's whole page stops the test program | GitHub run on 5fb5ffe (no reviewer ID) | Import | Verified for the app's present design, 15.0 (Round 4, QA and UX; final review, QA). Open for macOS 27's design |
| SS-115 | P3 | The selected-row test asks for more contrast than macOS's own title has | GitHub run on 5fb5ffe (no reviewer ID) | Stream and StudioKit | Verified by running (Round 4, Accessibility; after Round 4, QA) |
| SS-116 | P2 | A long page title can stop Import from answering | PERF-S5, PERF-S6, SEC5-S1 | Import | Verified by running (after Round 4, Performance, CISO and QA) |
| SS-117 | P3 | Resuming soon after a pause can leave a background download cancelled | PSE-S8 | Import | Verified by running (after Round 4, QA and Performance) |
| SS-118 | P3 | Import does not speak that its library is damaged | A11Y-S10 | Import | Verified by running (after Round 4, QA) |
| SS-119 | P3 | A direct link is saved with a doubled, lowercase name | QA-S9; O-38 | Import | Verified by running (after Round 4, QA and CISO) |
| SS-120 | P3 | Download Now does nothing for scheduled, failed or cancelled items | CPO-S11 | Import | Verified by running (after Round 4, QA) |
| SS-121 | P3 | After a crash, Import promises to retry downloads, but cancels them | CX4-S1 | Import | Verified by running (after Round 4, QA) |
| SS-122 | P4 | The test clean-up can remove a folder that it did not make | SRE-S8 | Stream and StudioKit | Verified by running (after Round 4, QA) |
| SS-123 | P3 | GitHub builds Import's engine with a Python that the bundle check refuses | GitHub runs after Round 4 (no reviewer ID) | Build and packaging | Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (after Round 4, QA) |
| SS-124 | P3 | An item scheduled while chosen items download starts at once | QA-S10 | Import | Verified by running (after Round 4, QA) |
| SS-125 | P3 | Dragging Import's columns in a small window pushes the inspector past the edge | QA-S11 | Import | Partly verified by running (after Round 4, QA). Open for one path |
| SS-126 | P3 | A keyboard test of Find in Timeline does not wait for the search results | GitHub run on bcfc1a0 (no reviewer ID) | Edit, Capture and shell | Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (final review, QA and the Chief) |
| SS-127 | P3 | StudioKit's tests hung once on GitHub until the time limit | GitHub run on 9c7859a (no reviewer ID); rated by QA | Stream and StudioKit | Open, cause unknown |
| SS-128 | P4 | GitHub's watcher for stuck tests can fail a run that passed | SS-CI1 | Build and packaging | Verified by running (final decision, the Chief) |

## 2. Fix groups

Each group owns the listed files. No file has two owners. For SS-098 to SS-128, the group is the owner of the file. It does not say who corrected the defect. SS-113 has no file.

| Group | Files it owns | Defects |
|---|---|---|
| Wire | `Sources/WireShadows/`, `Sources/WireFeedTransport/`, `Tests/WireShadowsTests/`, `Resources/*.py` | SS-001, SS-003, SS-007, SS-009, SS-017, SS-019, SS-020, SS-021, SS-045, SS-056, SS-059, SS-069, SS-072, SS-085, SS-087, SS-092, SS-094, SS-095, SS-108 |
| Voice | `Sources/VoiceShadows/`, `Resources/runtime/`, `Tests/VoiceShadowsTests/` | SS-012, SS-013, SS-034, SS-036, SS-041, SS-058, SS-074, SS-077, SS-091, SS-096, SS-111 |
| Import | `Engine/videoshadows/`, `Engine/pyproject.toml`, new `Engine/tests/`, `Sources/VideoShadows/`, `Sources/VideoShadowsCore/`, `Sources/VideoShadowsUI/`, `Tests/VideoShadowsCoreTests/`, `Tests/VideoShadowsUITests/` | SS-004, SS-023, SS-027, SS-033, SS-037, SS-038, SS-040, SS-048, SS-050, SS-062, SS-065, SS-068, SS-070, SS-073, SS-086, SS-088, SS-089, SS-090, SS-093, SS-107, SS-110, SS-114, SS-116, SS-117, SS-118, SS-119, SS-120, SS-121, SS-124, SS-125 |
| Edit, Capture and shell | `Sources/ClipShadows/`, `Sources/SnapShadows/`, `Sources/Shadowstudio/`, `Tests/ClipShadowsTests/` except `ReleaseTests.swift`, `Tests/SnapShadowsTests/`, `Tests/ShadowstudioTests/` | SS-006, SS-008, SS-010, SS-011, SS-014, SS-015, SS-016, SS-018, SS-029, SS-030, SS-043, SS-046, SS-047, SS-051, SS-052, SS-053, SS-054, SS-055, SS-060, SS-061, SS-064, SS-071, SS-075, SS-076, SS-078, SS-080, SS-083, SS-099, SS-100, SS-104, SS-105, SS-106, SS-126 |
| Stream and StudioKit | `Sources/StreamShadows/`, `Sources/StudioKit/`, `Tests/StreamShadowsTests/`, `Tests/StudioKitTests/` | SS-005, SS-032, SS-044, SS-063, SS-097, SS-101, SS-109, SS-115, SS-122, SS-127 |
| Build and packaging | `scripts/`, `.github/workflows/`, `Package.swift`, `Info.plist`, `Resources/Shadowstudio.entitlements`, `Licenses/`, `Engine/packaging/`, `Engine/third_party.py`, `Engine/requirements-lock.txt`, `Tests/ClipShadowsTests/ReleaseTests.swift` | SS-024, SS-025, SS-026, SS-028, SS-031, SS-035, SS-049, SS-066, SS-067, SS-084, SS-098, SS-102, SS-103, SS-112, SS-123, SS-128 |
| Documentation | `README.md`, `docs/`, `Resources/*.md`, new `SECURITY.md` | SS-002, SS-022, SS-039, SS-042, SS-057, SS-079, SS-081, SS-082 |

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
| The seven files named in SS-100 | The group that owns each file | SS-100 | They belong to five groups. Edit, Capture and shell holds the entry. |

## 3. Defects

Round 4 confirmed SS-107, SS-110, SS-111 and SS-112, which were unproven before. In the entries up to SS-113, the note "Reached on 22 December" is from the isolation audit.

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** 48c1fa5
- **Files changed:** `Sources/WireShadows/LocalNotifications.swift`, `Sources/WireShadows/Paths.swift`, `Tests/WireShadowsTests/WireNoticeTests.swift`
- **Regression tests:** WireNoticeTests: onlyTheShippedAppMayNotify, aFollowedStoryUpdateReachesNotificationCenter, everyRoomsNoticeShowsAndOnlyWiresOpensWire.
- **Verification method:** Assert that the guard accepts the identity in the packaged Info.plist and rejects a test profile. Test permission, delivery and routing for all rooms with a fake notification centre.
- **Fix group:** Wire
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: the notice tests, with a stand-in for Notification Center. No real notice was sent.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** 5e67574
- **Files changed:** `Resources/AGENT_HANDOFF.md`, `Resources/API_CONTRACT.md`, `Resources/APPLICATION_RECOVERY.md`, `Resources/CONSUMER_RECOVERY.md`, `Resources/DATA_RIGHTS.md`, `Resources/HISTORY_RETENTION.md`, `Resources/OPERATIONS.md`, `Resources/RESEARCH_LIBRARY.md`, `Resources/RESEARCH_RECOVERY.md`, `Resources/SAVED_SEARCH_ALERTS.md`, `Resources/SOURCE_HEALTH.md`, `Resources/maintenance.py`, `scripts/tests/__init__.py`, `scripts/tests/test_guides.py`, `scripts/tests/wire_library.py`
- **Regression tests:** scripts/tests/test_guides.py.
- **Verification method:** Extract each snippet and run it against a synthetic library in a temporary home. Require the archive to contain that library. Reject old identity strings outside a named migration list.
- **Fix group:** Documentation
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: the printed backup, preview and prune commands in sh and zsh, in a synthetic home beside a decoy library. The decoy was untouched. The `defaults` command was a stand-in. Product ran the guide tests. They pass.
- **Final result:** Verified by running (Round 2, QA).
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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 5ccde0c
- **Files changed:** `Sources/WireShadows/RSSClient.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`
- **Regression tests:** WireFeedTests: photoDetailsNeverReplaceTheStory, aStoryWithOnlyAPhotoTitleIsNotAStory, atomFeedsWorkWithAndWithoutAPrefix, aStoredStoryKeepsItsOwnWordsAndDate.
- **Verification method:** Store a feed with media elements before and after the story's own fields. Require the story's own title and summary.
- **Fix group:** Wire
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: the feed tests, and the real parser with the reviewer's own feeds. The correction caused one regression, now SS-069. QA also marks it fixed.
- **Final result:** Verified by running (Round 2, Principal Engineer).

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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 215e003, 8ec7026
- **Files changed:** `Engine/videoshadows/background.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/cli.py`, `Engine/videoshadows/maintenance.py`, `Sources/VideoShadowsCore/Models.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Engine/tests/test_restore.py`, `Tests/VideoShadowsCoreTests/EngineClientTests.swift`, `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`, `Tests/VideoShadowsUITests/LibraryRestoreTests.swift`
- **Regression tests:** Engine/tests/test_restore.py; LibraryRestoreTests; damagedLibraryStillAllowsRestore; aDamagedLibraryCanBeReplacedByAnEmptyOne.
- **Verification method:** Start `EngineClient` on a damaged database, request a restore and require success. It fails today at `hello`. Then back up one item, start empty, restore, switch, relaunch, and require the item and settings.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: the restore tests, with the real engine client. Two neighbouring defects were found, now SS-068 and SS-070.
- **Final result:** Verified by running (Round 2, Principal Engineer).
- **Note:** Reliability's written reproduction (damage, then restore in the app, success reported) cannot happen in the app. Support's reproduction with an empty library stands.

### SS-005 · P2 · The live audio mixer never removes a backlog

- **Reviewers and original IDs:** Principal Engineer (PSE-S1). Performance added the slow-clock case in cross-examination. Source: PSE-S1; Performance cross-examination (slow clock).
- **Severity:** P2. P2, unchanged. Upheld by CTO, Performance and the Chief. The slow-clock case was P3 and is merged here because it has the same root cause. In the final review the Chief confirmed P2, and rated what remains of the slow-clock case P4 (O-20).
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
- **Correction status:** Verified by running (Round 2, Reliability).
- **Correction commits:** 911af3d, 75e568f
- **Files changed:** `Sources/StreamShadows/Services/AudioMixer.swift`, `Sources/StreamShadows/Services/BacklogTrim.swift`, `Tests/StreamShadowsTests/AudioBacklogTests.swift`
- **Regression tests:** AudioBacklogTests.
- **Verification method:** The Chief's acceptance test, simulated clock, microphone and system audio. (a) One 200 ms late delivery: added delay at most 110 ms within 20 seconds. (b) Clock 50 ppm fast for 60 minutes: at most 110 ms. (c) Clock 50 ppm slow: no more silent blocks than today. (d) 120 ms late every 3 seconds for 10 minutes: no more silent blocks than today. (e) The same every 15 and every 40 seconds: at most 15 silent blocks. (f) The chosen microphone delay is unchanged. This replaces the original limit of 80 ms within 2 seconds.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: 8 mixer tests, and 22 patterns through the old and new mixer on a simulated clock. Nobody has listened to the result. The Principal Engineer, who raised it, also verified it.
- **Final result:** Verified by running (Round 2, Reliability).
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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 96f84af, b44814d
- **Files changed:** `Sources/Shadowstudio/StudioProbe.swift`, `Sources/Shadowstudio/StudioSurface.swift`, `Sources/Shadowstudio/Workspace.swift`, `Sources/WireShadows/App.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/LaunchView.swift`, `Sources/WireShadows/MacAppearance.swift`, `Sources/WireShadows/SettingsView.swift`, `Tests/ShadowstudioTests/RoomAppearanceTests.swift`, `Tests/WireShadowsTests/WireAppearanceTests.swift`
- **Regression tests:** RoomAppearanceTests; wireIsFullyLightOnALightMacAfterADarkRoom; packaged probe (8 appearance checks).
- **Verification method:** Every pair of a dark room followed by a System room, sampled at 0.5, 2 and 5 seconds, with pixel checks. Repeat in a visible test window.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: the appearance tests, which measure drawn pixels, and the packaged probe. All six rooms draw correctly after Edit. Not shown: the open inspector during a live system change. UX repeated its own check in the packaged app and marks it fixed.
- **Final result:** Verified by running (Round 2, Principal Engineer).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** 440cec7
- **Files changed:** `Resources/migrate.py`, `Sources/WireShadows/SettingsStore.swift`, `Tests/WireShadowsTests/NewsStoreTests.swift`
- **Regression tests:** wireAndVoiceKeepTheirOwnAppearance, anEarlierWireChoiceIsKept, anApplicationBackupKeepsWiresAppearance.
- **Verification method:** Run both rooms on one shared store, save in both orders, relaunch, and require each value unchanged.
- **Fix group:** Wire
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: the three appearance tests. UX agrees by trace.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 8a1f851
- **Files changed:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/TypingKeys.swift`, `Tests/ClipShadowsTests/HostedWindow.swift`, `Tests/ClipShadowsTests/TypingKeyTests.swift`
- **Regression tests:** TypingKeyTests.
- **Verification method:** Focus Caption text in the packaged probe, send ⌘⌫, ⌘← and ⌘→, and require the caption count and playhead unchanged. Include marker name, timecode and Photo duration fields.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: 4 tests that send real key events with a competing menu. Accessibility verified it in the real Edit view.
- **Final result:** Verified by running (Round 2, Principal Engineer).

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
- **Correction status:** Verified by running (Round 2, UX).
- **Correction commits:** 9479514, 96ed94d, 3535978
- **Files changed:** `Sources/VideoShadowsUI/Components.swift`, `Sources/VideoShadowsUI/DiscoverView.swift`, `Sources/VideoShadowsUI/InspectorView.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Sources/WireShadows/BackupView.swift`, `Sources/WireShadows/CoverageView.swift`, `Sources/WireShadows/EditorialBriefView.swift`, `Sources/WireShadows/FeedEditorView.swift`, `Sources/WireShadows/FeedListView.swift`, `Sources/WireShadows/GroupRepairView.swift`, `Sources/WireShadows/LaunchView.swift`, `Sources/WireShadows/LibraryView.swift`, `Sources/WireShadows/OperatorControlsView.swift`, `Sources/WireShadows/SettingsView.swift`, `Sources/WireShadows/SourceManagerView.swift`, `Sources/WireShadows/StoryReaderView.swift`, `Tests/VideoShadowsUITests/ImportTextTests.swift`, `Tests/WireShadowsTests/WireContrastTests.swift`
- **Regression tests:** vividColoursAreOnlyForSymbolsAndWashes (Wire); problemWordsUseReadableInks (Import); sharedInksReadOnEveryRoomBackground (StudioKit).
- **Verification method:** Contrast test over the shared inks in both appearances, on their real backgrounds. Scan only `Text` and `Label` styles.
- **Fix group:** Wire
- **Independent verifier:** UX
- **Round 2 result:** Checked at 41acb81. Executed: the shared ink, Wire colour and Import text tests. Traced: a search of every room for orange and red words. One missed neighbour, in red, is now SS-074.
- **Final result:** Verified by running (Round 2, UX).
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
- **Correction status:** Verified by running (Rounds 3 and 4, Accessibility), with two parts of Stream and the engine setup buttons checked by reading.
- **Correction commits:** b4c0238, 8af2385, f4ed5a1, 3cc0beb
- **Files changed:** `Sources/ClipShadows/EditorExport.swift`, `Sources/ClipShadows/EditorImport.swift`, `Sources/ClipShadows/EditorSmartTools.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/ProjectTrash.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/SnapShadows/Features/Preview/QuickPreview.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/ImportAnnouncements.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/ClipShadowsTests/JobResultTests.swift`, `Tests/SnapShadowsTests/AccessTests.swift`, `Tests/VideoShadowsUITests/ImportJobTests.swift`, `Tests/VoiceShadowsTests/AnnouncementTests.swift`
- **Regression tests:** AnnouncementTests (Voice); ImportJobTests (Import); testEveryFinishedAndFailedCaptureIsAnnouncedOnce (Capture); JobResultTests (Edit).
- **Round 2:** Reopened in Round 2 by Accessibility, at P2: a failed save was silent in Edit and Voice.
- **Round 2 commits:** 45cae52, 25c8a7e, 91a9e50
- **Round 2 files:** `Sources/ClipShadows/`: ClipArrangement.swift, ClipShadowsApp.swift, EditorExport.swift, EditorPackage.swift, EditorPlayback.swift, EditorSmartTools.swift, EditorStore.swift, ExportReceipt.swift, Moments.swift, WorkspaceSheets.swift; `Sources/StreamShadows/UI/Components/`: LibraryView.swift; `Sources/StreamShadows/ViewModels/`: PublishingSession.swift, RecordingSession.swift, StreamViewModel.swift; `Sources/VoiceShadows/`: StudioLifecycle.swift, StudioSession.swift, VoiceEditor.swift, VoiceShadowsApp.swift, WorkspaceStore.swift; `Tests/ClipShadowsTests/`: JobResultTests.swift; `Tests/StreamShadowsTests/`: StudioExperienceTests.swift; `Tests/VoiceShadowsTests/`: AnnouncementTests.swift
- **Round 2 tests:** aFailedSaveSpeaksOnceUntilASaveWorks, otherProblemsSpeakOnce, noProblemIsShownWithoutBeingSpoken, aProblemAtLaunchIsSpokenWhenEditAppears; aFailedSaveIsSpokenOnceUntilSavingWorksAgain, refusedActionsAreSpoken; testRefusalsAndMessagesAreSpokenOnce.
- **Round 3:** Not reopened. The correction for SS-096 also speaks Voice's other silent messages.
- **Round 3 commits:** 6b6cac3
- **Round 3 files:** `Sources/VoiceShadows/DraftAutosave.swift`, `Sources/VoiceShadows/StudioLifecycle.swift`, `Sources/VoiceShadows/StudioSession.swift`, `Sources/VoiceShadows/StudioSettings.swift`, `Sources/VoiceShadows/VoiceEditor.swift`, `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/VoiceShadowsTests/OpeningNewsTests.swift`
- **Round 3 tests:** OpeningNewsTests, including everyBannerIsSpoken.
- **Verification method:** Inject a recording announcer. Require one message per success and per failure in each room.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Accessibility. UX in Round 2
- **Round 2 result:** UX verified the finished and failed job announcements. Accessibility then reopened it, so it is not counted as verified.
- **Round 3 result:** Checked at e4dfff0. Accessibility verified it. Executed in Edit and Voice: a failed save was spoken once for each failure, and refusals were spoken. Stream's refused starts were tested. Traced: Stream's Library errors and the order of its damaged-take warning. Nobody listened with VoiceOver. An older gap in Voice is now SS-096.
- **Round 4 result:** Checked at 0ac90d2. Accessibility verified the Round 3 addition. Executed, in Voice: an unreadable library, unreadable audio, a changed microphone, a draft that cannot be saved and a cancelled transcription each speak once. Traced: the engine setup buttons. Nobody listened with VoiceOver.
- **Final result:** Verified by running (Rounds 3 and 4, Accessibility), with two parts of Stream and the engine setup buttons checked by reading.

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
- **Correction status:** Verified by running (Round 2, Reliability). Round 2 addition (speed check): Verified by running (Round 3, Performance).
- **Correction commits:** fefcf36, 6bd6589
- **Files changed:** `Sources/ClipShadows/InspectorPane.swift`, `Tests/ClipShadowsTests/AdjustmentTests.swift`
- **Regression tests:** AdjustmentTests, including slidersHaveNoTickMarks.
- **Round 2:** Not reopened. A speed check was added, because Performance took a point for its absence.
- **Round 2 commits:** c0d337b
- **Round 2 files:** `README.md`, `scripts/edit-return.sh`, `scripts/probe.sh`, `scripts/tests/test_edit_return.py`
- **Round 2 tests:** scripts/tests/test_edit_return.py (4).
- **Verification method:** `editloop:20` fails above an agreed limit (Performance suggests a 150 ms median), same build type, no profiler. One arrow press on Rotation and Speed moves one step. One drag is one undo. Test Threshold and Min. pause in silence removal. Check the size and direction of the accessibility adjustment.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Measured in the test build: opening Edit took a median of 558 ms before, and 94 to 111 ms after. Executed: the adjustment tests. A real key press with Keyboard Navigation on was not tried. Accessibility verified the freeze and the VoiceOver step. It found that Left and Right did not move the slider. That is now SS-078.
- **Round 3 result:** Checked at e4dfff0. Performance verified the speed check. Executed on two apps: the Round 1 app failed twice, at 872 and 903 ms. The current app passed at 225 ms. The Mac was very busy, so these figures show that the check works. They are not speed results. A slowdown that stays under 300 ms still passes.
- **Final result:** Verified by running (Round 2, Reliability). Round 2 addition (speed check): Verified by running (Round 3, Performance).
- **Note:** The VoiceOver effect of removing `step:` is not settled. Reliability's snippet could not reach the slider's accessibility element. **Round 2:** settled. Accessibility found that one VoiceOver step moves the slider exactly one step.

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
- **Correction status:** Verified by running (Round 2, Principal Engineer). Round 2 addition (kept passage): Verified by running (Round 3, Reliability).
- **Correction commits:** d8f8fa9, 7d4303e
- **Files changed:** `Sources/VoiceShadows/InputCapture.swift`, `Sources/VoiceShadows/Models.swift`, `Sources/VoiceShadows/TakeRecovery.swift`, `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `docs/Guide.md`, `Tests/VoiceShadowsTests/TakeRecoveryTests.swift`, `scripts/tests/test_documents.py`
- **Regression tests:** TakeRecoveryTests (5); test_voice_recovery_names_what_the_app_offers.
- **Round 2:** Not reopened. A recovered take now keeps its passage, because Reliability took half a point for the loss.
- **Round 2 commits:** 4e43d16
- **Round 2 files:** `Sources/VoiceShadows/AudioServices.swift`, `Sources/VoiceShadows/TakeRecovery.swift`, `Sources/VoiceShadows/VoiceEditor.swift`, `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `docs/Guide.md`, `Tests/VoiceShadowsTests/TakeRecoveryTests.swift`
- **Round 2 tests:** aRecoveredTakeKeepsThePassage.
- **Verification method:** Open a library holding a small WAV with unfinished sizes. Require a recoverable take with at least 95% of its frames.
- **Fix group:** Voice
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: 5 recovery tests. The original recording is never changed.
- **Round 3 result:** Checked at e4dfff0. Reliability verified the kept passage. Executed: a real recorder was killed after 20 s of sound. The next launch listed 19.97 s with its passage and a request to check the words. The original was unchanged.
- **Final result:** Verified by running (Round 2, Principal Engineer). Round 2 addition (kept passage): Verified by running (Round 3, Reliability).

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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 226c196, 7d4303e
- **Files changed:** `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `docs/Guide.md`, `Tests/VoiceShadowsTests/LibraryIndexTests.swift`, `scripts/tests/test_documents.py`
- **Regression tests:** LibraryIndexTests.
- **Verification method:** Save twice, damage `library.json`, reopen, and require the offer and the first save's contents.
- **Fix group:** Voice
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: 6 index tests.
- **Final result:** Verified by running (Round 2, Principal Engineer).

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
- **Correction status:** Verified by running (Round 2, Reliability).
- **Correction commits:** 722c972
- **Files changed:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/ProjectLibrary.swift`, `Sources/ClipShadows/ProjectTrash.swift`, `Sources/ClipShadows/TrashPrompts.swift`, `Sources/ClipShadows/WorkspaceSheets.swift`, `Tests/ClipShadowsTests/ProjectTrashTests.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Regression tests:** ProjectTrashTests (6).
- **Verification method:** Two projects share a file. Trashing one keeps it. Trashing both offers it for removal. Include undo from the Trash and a full disk.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: the project Trash tests, and the reviewer's own hostile test on the real editor code. No original could be moved. The real Trash and Finder's Put Back were not used.
- **Final result:** Verified by running (Round 2, Reliability).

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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 69b0247
- **Files changed:** `Sources/Shadowstudio/StudioProbe.swift`, `Sources/Shadowstudio/StudioSurface.swift`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression tests:** editOffersStreamWithoutSayingGoLive; packaged probe.
- **Verification method:** Assert that no control outside Stream is titled "Go Live", including while a broadcast is live.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: the shell tests. The packaged probe now fails if any other room says "Go Live". UX and Product also find it corrected.
- **Final result:** Verified by running (Round 2, Principal Engineer).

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
- **Correction status:** Report privacy: Verified by running (Round 2, CISO). The rest: Verified by running (Round 3, Support), with the removal steps partly checked by reading.
- **Correction commits:** 08252fc
- **Files changed:** `Sources/ClipShadows/SupportStatus.swift`, `Sources/Shadowstudio/StudioProbe.swift`, `Sources/Shadowstudio/SupportReport.swift`, `Sources/Shadowstudio/Workspace.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/StreamShadows/SupportStatus.swift`, `Sources/VoiceShadows/SupportStatus.swift`, `Sources/WireShadows/SupportStatus.swift`, `docs/Guide.md`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression tests:** ShellTests: supportReportCoversEveryRoomAndHidesPrivateText, supportReportIsWrittenOnlyToTheChosenFile, supportLogIsBoundedAndSkipsRepeats, roomBannersReachTheReport.
- **Verification method:** Create a report with a fake key and web address in the logs. Require neither in the file.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** CISO
- **Round 2 result:** Checked at 41acb81. Covers only the privacy of the app-wide report. Executed: the shell tests, and 14 of the reviewer's own messages through the real masking code. One small gap is O-28. The save panel was not driven. Support gave no verdict on this defect. It ran the report test, which passed, and checked the removal steps. It found missing leftovers, now SS-081.
- **Round 3 result:** Checked at e4dfff0. Support verified everything beyond report privacy. Executed: the shell tests. Every room is in the report, and only the chosen file is written. Traced: the folder names in the removal steps. The save panel was not driven.
- **Final result:** Report privacy: Verified by running (Round 2, CISO). The rest: Verified by running (Round 3, Support), with the removal steps partly checked by reading.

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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 5ccde0c
- **Files changed:** `Sources/WireShadows/Models.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`
- **Regression tests:** validDatesAreRead, shortYearsAndPlainDays, invalidDatesStayUndated.
- **Verification method:** A table of every accepted form, plus invalid forms that must stay undated.
- **Fix group:** Wire
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: 26 valid and 20 invalid dates in the tests, and 29 of the reviewer's own. Some zone names stay undated, as before (O-27). QA also marks it fixed.
- **Final result:** Verified by running (Round 2, Principal Engineer).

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
- **Correction status:** Verified by running (Round 2, Support).
- **Correction commits:** 86090bb
- **Files changed:** `Sources/ClipShadows/EditorSubtitles.swift`, `Sources/ClipShadows/SubtitleFile.swift`, `Tests/ClipShadowsTests/SubtitleTests.swift`
- **Regression tests:** SubtitleTests.
- **Verification method:** An automatic-caption file, an SRT with an empty cue, and a file with tags and entities.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support
- **Round 2 result:** Checked at 41acb81. Executed: the subtitle tests, and the old and new parsers on the reviewer's own files. A cue with an empty line inside it, or of zero length, is still refused. QA also marks it fixed.
- **Final result:** Verified by running (Round 2, Support).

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
- **Correction status:** Verified by running (Round 2, Reliability).
- **Correction commits:** f665608, 48c1fa5, 5ccde0c, b44814d, b011533, 9479514
- **Files changed:** `Tests/WireShadowsTests/WireAppearanceTests.swift`, `Tests/WireShadowsTests/WireBackupTests.swift`, `Tests/WireShadowsTests/WireContrastTests.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`, `Tests/WireShadowsTests/WireNoticeTests.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`
- **Regression tests:** Six new suites, 32 tests: feeds 10, notices 6, settings, names, dates, shortcuts and weather 8, backup 4, appearance 1, contrast 3.
- **Verification method:** The new suite itself, run without network access.
- **Fix group:** Wire
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: all 45 Wire tests, with one opt-in test skipped. They use no network. QA also marks it fixed.
- **Final result:** Verified by running (Round 2, Reliability).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** 4976538
- **Files changed:** `Sources/WireShadows/Paths.swift`
- **Regression tests:** theOlderLibraryIsFoundWhereAgentNewsBotKeptIt.
- **Verification method:** Check the default and overridden paths, with a fixture in the original location.
- **Fix group:** Wire
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: the older-library test, including an empty override. Product ran the test. It passes.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, Reliability).
- **Correction commits:** b011533, 41acb81
- **Files changed:** `Engine/videoshadows/enginehost.py`, `Resources/RESEARCH_RECOVERY.md`, `Sources/WireShadows/BackupView.swift`, `Sources/WireShadows/GuideView.swift`, `Sources/WireShadows/MigrationCoordinator.swift`, `Sources/WireShadows/SettingsView.swift`, `docs/Guide.md`, `Tests/WireShadowsTests/WireBackupTests.swift`
- **Regression tests:** WireBackupTests, including backupAndRestoreUseTheBundledEngine.
- **Verification method:** Back up and restore a fixture with no external Python available.
- **Fix group:** Wire
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: the backup and restore test, with the packaged engine's own Python. The packaged helper also started with no Python on the path. Product ran the same test but did not confirm which engine copy it used.
- **Final result:** Verified by running (Round 2, Reliability).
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
- **Correction status:** Verified by running (Round 3, CISO).
- **Correction commits:** cf096fc, 3535978, 82ea51d
- **Files changed:** `README.md`, `Resources/PRIVACY.md`, `Resources/WirePrivacy.md`, `Sources/StudioKit/StudioSupport.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `docs/Guide.md`, `Tests/StudioKitTests/SupportTests.swift`, `Tests/VideoShadowsUITests/ImportTextTests.swift`, `scripts/tests/test_documents.py`
- **Regression tests:** test_privacy_covers_every_room, test_import_does_not_speak_for_the_whole_app; supportLinksBelongToTheMergedApplication; thePrivacyStatementCoversImportOnly.
- **Round 2:** Reopened in Round 2 by the CISO, who rated the remainder P3: the document did not say that Import can contact sites while the app is closed. Product found no false statement in its own check.
- **Round 2 commits:** e65422f
- **Round 2 files:** `Resources/PRIVACY.md`, `scripts/tests/test_documents.py`
- **Round 2 tests:** test_privacy_says_import_can_run_while_closed.
- **Verification method:** Require a section per room and reject the old sentence.
- **Fix group:** Documentation
- **Independent verifier:** Product
- **Round 2 result:** Product verified it. The CISO reopened it, so it is not counted as verified.
- **Round 3 result:** Checked at e4dfff0. The CISO verified it. Executed: the document tests. Traced: the Import row matches the background queue's code. The packaged copy is identical. Product also verified the text, but found one phrase incomplete. That is part of SS-093.
- **Final result:** Verified by running (Round 3, CISO).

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
- **Correction status:** Verified by running (Round 4, CISO and Performance).
- **Correction commits:** 642fec9
- **Files changed:** `Engine/videoshadows/bridge.py`, `Engine/videoshadows/runtime.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Engine/tests/test_report.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression tests:** Engine/tests/test_report.py; supportReportIsShownBeforeItIsSaved.
- **Round 2:** Reopened in Round 2 by Support and the CISO: an apostrophe in an address left the rest of the path and the query in the report.
- **Round 2 commits:** 749a9f5
- **Round 2 files:** `Engine/videoshadows/bridge.py`, `Engine/videoshadows/discovery.py`, `Engine/videoshadows/downloader.py`, `Engine/videoshadows/models.py`, `Engine/videoshadows/runtime.py`, `Engine/tests/test_report.py`
- **Round 2 tests:** Engine/tests/test_report.py, including test_no_character_in_an_address_ends_it_early and test_a_real_inspection_does_not_reach_the_report_or_the_log.
- **Round 3:** An address typed without a scheme is now recognised and cut to its host. That covers a name with a password, a host with a path, port or query, and bare IP addresses. The Import engineer's branch was merged in f9703a8.
- **Round 3 commits:** 1ffc02b (merged in f9703a8)
- **Round 3 files:** `Engine/tests/test_report.py`, `Engine/videoshadows/runtime.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Round 3 tests:** 4 new tests in Engine/tests/test_report.py, including test_an_address_without_a_scheme_keeps_only_its_host_in_the_report; aTypedAddressIsNotInTheReport.
- **Verification method:** Export the examples above and require that none survives.
- **Fix group:** Import
- **Independent verifier:** CISO and Performance, with Support for SS-088. Support in Round 2
- **Round 2 result:** Support and the CISO reopened it.
- **Round 3 result:** Checked at e4dfff0. The CISO reopened it, at P3. Executed: 205,095 of the CISO's own lines went through the real report function, and no address in a realistic form leaked. One case remains. An address typed with a name or password, but without `https://`, keeps its site and path. The name, password and query are removed. Support verified the Round 2 cause by running it, and raised the same remaining case as CX3-S3, now SS-088.
- **Round 4 result:** Checked at 0ac90d2. The CISO and Performance verified it. Executed (CISO): the 205,095 lines of Round 3 again, with 60 leaks, all of one contrived shape; 77,280 new lines without a scheme; and 10,780 typed addresses, of which none reached the report. Executed (Performance): an address without a scheme is cut to its host, and ordinary words stay. Performance also found that the new patterns were slow on some long input. That is SS-116.
- **Final result:** Verified by running (Round 4, CISO and Performance).
- **Note:** SS-088 describes the same remaining fault. Both numbers stay. The totals count the fault once, here, at P2.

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
- **Correction status:** Verified by running (Round 2, QA) for local signing. Checked by reading (Round 2, QA) for release signing.
- **Correction commits:** 1e616a0, 659f4bb
- **Files changed:** `.github/workflows/checks.yml`, `README.md`, `Resources/Engine.entitlements`, `scripts/build.sh`, `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression tests:** scripts/tests/test_bundle.py (10).
- **Verification method:** Run the check on a correct bundle and on one without entitlements. Then start the bundle's engine and complete the handshake.
- **Fix group:** Build and packaging
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed for local signing: the packaged app passes the bundle check. A copy signed without entitlements fails, and so does one with a changed engine file. Traced for release signing: it needs a real identity, so only its commands are tested.
- **Final result:** Verified by running (Round 2, QA) for local signing. Checked by reading (Round 2, QA) for release signing.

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
- **Correction status:** Open, a confirmed P2 and an owner's decision: the licence question for x264, x265 and FFmpeg. Notices: Verified by running (Round 2, CISO).
- **Round 2:** The two missing licence texts are now SS-067. Only the licence decision stays open here.
- **Correction commits:** f20266a, 1e616a0
- **Files changed:** `Engine/third_party.py`, `Licenses/Native/index.json`, `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression tests:** test_engine_contents; test_a_missing_notice_text_fails.
- **Verification method:** Fail packaging when a native library has no approved notice entry.
- **Fix group:** Build and packaging
- **Independent verifier:** CISO
- **Round 2 result:** Checked at 41acb81. Covers the notices for x264, x265 and FFmpeg only. Executed: the bundle check on the packaged app, and 10 bundle tests. Two other libraries had no licence text. That is now SS-067.
- **Final result:** Open, a confirmed P2 and an owner's decision: the licence question for x264, x265 and FFmpeg. Notices: Verified by running (Round 2, CISO).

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
- **Correction status:** Verified by running (Round 2, Reliability). Round 2 addition (clean engine build): Verified by running (Round 3, CTO).
- **Correction commits:** f20266a
- **Files changed:** `Engine/build-tools-lock.txt`, `Engine/environment.py`, `Engine/packaging/engine.spec`, `scripts/build-engine.sh`, `scripts/tests/test_engine_environment.py`
- **Regression tests:** test_engine_environment.
- **Round 2:** Not reopened. An engine was built from a clean, hash-checked environment.
- **Round 2 commits:** None
- **Round 2 files:** None
- **Round 2 tests:** scripts/verify-engine.py.
- **Verification method:** Change one package version and require the engine build to fail.
- **Fix group:** Build and packaging
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: one changed runtime version and one changed build tool version each stopped the build. The check compares versions, not file contents.
- **Round 3 result:** Checked at e4dfff0. The CTO verified the clean build. Executed: an engine built offline, in a new environment, from both hash-checked locks. It has the same 1,683 files as the engine in the checked app. No library or program differs. A changed hash was refused.
- **Final result:** Verified by running (Round 2, Reliability). Round 2 addition (clean engine build): Verified by running (Round 3, CTO).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** e00ccb2, 3d5af6c, 63aaf93
- **Files changed:** `.github/workflows/checks.yml`, `Engine/tests/support.py`, `Engine/tests/test_bridge.py`, `Engine/tests/test_cli.py`, `Engine/tests/test_discovery.py`, `Engine/tests/test_download.py`, `Engine/tests/test_library.py`, `Engine/tests/test_migration.py`, `Engine/tests/test_report.py`, `Engine/tests/test_storage.py`
- **Regression tests:** Engine/tests/ (131 tests with those of other defects).
- **Verification method:** The ported suite, run in CI.
- **Fix group:** Import
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Traced: the merged log shows 131 engine tests with none skipped. Executed: 17 storage and network tests. The CI step has not run on GitHub.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** First correction: Checked by reading and by viewing pictures (Round 2, UX). Round 2 addition (two added suites): Verified by running (Round 3, CTO).
- **Correction commits:** aa91af0, 978df6d
- **Files changed:** `.github/workflows/checks.yml`, `README.md`, `Sources/StreamShadows/UI/Components/InspectorSidebar.swift`, `scripts/test-interface.sh`, `Tests/StreamShadowsTests/StudioSnapshotTests.swift`
- **Regression tests:** scripts/test-interface.sh; StudioSnapshotTests.
- **Round 2:** Not reopened. Two Edit suites now also run at design version 15.0, a gap that Accessibility reported.
- **Round 2 commits:** c1d9342
- **Round 2 files:** `scripts/test-interface.sh`
- **Round 2 tests:** scripts/test-interface.sh.
- **Verification method:** Assert the host's stamp before accepting interface test results.
- **Fix group:** Build and packaging
- **Independent verifier:** UX
- **Round 2 result:** Checked at 41acb81. Traced: the test script. All 28 new Stream images were viewed beside the old ones and accepted.
- **Round 3 result:** Checked at e4dfff0. The CTO verified the two added suites. Executed: their 11 tests, in the ordinary runner. Traced: the script runs both suites, and the coordinator's log shows them passing at design version 15.0. The CTO did not repeat that run.
- **Final result:** First correction: Checked by reading and by viewing pictures (Round 2, UX). Round 2 addition (two added suites): Verified by running (Round 3, CTO).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** 0094c2e
- **Files changed:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/Shadowstudio/StudioSurface.swift`, `Sources/Shadowstudio/Workspace.swift`, `Tests/ShadowstudioTests/PackageOpenTests.swift`
- **Regression tests:** PackageOpenTests.
- **Verification method:** Open valid and damaged packages while Wire is in front, then from each other room.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: a valid and a damaged package, opened from Edit, Wire and Stream, and with a busy editor.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, Performance).
- **Correction commits:** f4ed5a1
- **Files changed:** `Sources/SnapShadows/Features/MenuBar/CapturePopover.swift`, `Tests/SnapShadowsTests/AccessTests.swift`
- **Regression tests:** testSmallTextInCaptureIsReadable (drawn pixels).
- **Verification method:** Extend the existing readout contrast test to Capture.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Performance
- **Round 2 result:** Checked at 41acb81. Covers the listed text. Measured in the light compact picture: 5.09:1 and 5.48:1, from about 3.04:1. Missed text is now SS-076. UX and Accessibility also find it corrected.
- **Final result:** Verified by running (Round 2, Performance).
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
- **Correction status:** Verified by running (Round 2, Performance).
- **Correction commits:** 1e616a0
- **Files changed:** `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression tests:** test_another_design_version_fails.
- **Verification method:** Assert the stamp on the finished bundle.
- **Fix group:** Build and packaging
- **Independent verifier:** Performance
- **Round 2 result:** Checked at 41acb81. Measured: the packaged program states minimum 15.0 and SDK 15.0. The separate release tool must run the same check.
- **Final result:** Verified by running (Round 2, Performance).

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
- **Correction status:** Verified by running (Round 2, Principal Engineer). Round 2 addition (Guide text): Verified by running (Round 3, Principal Engineer).
- **Correction commits:** 1cbde41
- **Files changed:** `Sources/StreamShadows/ViewModels/StreamViewModel.swift`, `Tests/StreamShadowsTests/UnreadableListTests.swift`
- **Regression tests:** UnreadableListTests (4).
- **Round 2:** Not reopened. The Guide now explains the message.
- **Round 2 commits:** e65422f
- **Round 2 files:** `docs/Guide.md`, `scripts/tests/test_documents.py`
- **Round 2 tests:** test_stream_message_about_unreadable_scenes_is_explained.
- **Verification method:** One valid and one unknown scene: load, edit, and require the valid scene and the saved original bytes.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: 4 tests. The original data is kept once and the customer is told.
- **Round 3 result:** Checked at e4dfff0. The Principal Engineer verified the Guide text. Executed: the script tests. Traced: each sentence matches the code. Reliability agrees, by reading only.
- **Final result:** Verified by running (Round 2, Principal Engineer). Round 2 addition (Guide text): Verified by running (Round 3, Principal Engineer).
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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** 3db3621
- **Files changed:** `Engine/videoshadows/storage.py`, `Engine/tests/__init__.py`, `Engine/tests/support.py`, `Engine/tests/test_storage.py`
- **Regression tests:** Engine/tests/test_storage.py.
- **Verification method:** Open a newer fixture and compare its bytes afterwards.
- **Fix group:** Import
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: the storage tests. A newer library is refused and left unchanged.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, Reliability).
- **Correction commits:** 226c196
- **Files changed:** `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/VoiceShadowsTests/LibraryIndexTests.swift`
- **Regression tests:** aNewerIndexIsNeverChanged, savedIndexesCarryAVersion.
- **Verification method:** Open a newer fixture and compare its bytes afterwards.
- **Fix group:** Voice
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: two index tests. Libraries without a version still open.
- **Final result:** Verified by running (Round 2, Reliability).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** 659f4bb
- **Files changed:** `.github/workflows/checks.yml`, `scripts/tests/test_workflows.py`
- **Regression tests:** scripts/tests/test_workflows.py.
- **Verification method:** Reject unpinned actions with a small check.
- **Fix group:** Build and packaging
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: the workflow tests. The hashes were not compared with their tags on GitHub.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, Reliability).
- **Correction commits:** b78eca3
- **Files changed:** `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/VoiceShadowsTests/VoiceExportIntegrityTests.swift`
- **Regression tests:** unsupportedReplacementExplainsWhatToDo.
- **Verification method:** Return the unsupported result through the existing `swap` test hook. Check the message and the untouched original.
- **Fix group:** Voice
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: the replacement test, for its three cases. The Principal Engineer, who raised it, also verified it.
- **Final result:** Verified by running (Round 2, Reliability).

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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 8f65313, bb2da09
- **Files changed:** `Engine/videoshadows/downloader.py`, `Engine/videoshadows/runtime.py`, `Engine/tests/test_network.py`
- **Regression tests:** test_network.py CookieTests.
- **Verification method:** Convert cookies with and without it.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Traced: both directions. Executed: the network tests.
- **Final result:** Verified by running (Round 2, Principal Engineer).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** bb2da09
- **Files changed:** `Engine/videoshadows/downloader.py`, `Engine/tests/test_network.py`
- **Regression tests:** test_network.py, with loopback servers.
- **Verification method:** Two loopback hosts, a marker query and a redirect. The marker must never reach the media host.
- **Fix group:** Import
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: referrer tests with a local server for both download paths. The step from HTTPS to HTTP is covered by a rule test, not a server. The CISO, who raised it, also verified it. The downloader's own redirect from HTTPS to HTTP may still send the site's origin.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 4, CISO), with the page checked by reading.
- **Correction commits:** cf096fc, 7ff7053
- **Files changed:** `SECURITY.md`, `Sources/Shadowstudio/Workspace.swift`, `Sources/StudioKit/StudioSupport.swift`, `Tests/StudioKitTests/SupportTests.swift`, `scripts/tests/test_documents.py`
- **Regression tests:** test_security_reports_have_a_private_route; supportLinksBelongToTheMergedApplication.
- **Round 3:** Help now opens `SECURITY.md`. The page starts with the rule about public issues, then the route that works today, then the private form. The page shows only after the file is on the main branch on GitHub.
- **Round 3 commits:** 780e270
- **Round 3 files:** `SECURITY.md`, `Sources/StudioKit/StudioSupport.swift`, `Tests/StudioKitTests/SupportTests.swift`, `docs/Guide.md`, `scripts/tests/test_documents.py`
- **Round 3 tests:** SupportTests; scripts/tests/test_documents.py.
- **Verification method:** Check the file and the Help link.
- **Fix group:** Documentation
- **Independent verifier:** CISO. Support in Round 2
- **Round 2 result:** Checked at 41acb81. Traced: the policy, the Help item and the links agree. Whether GitHub accepts private reports is unknown (O-26). The CISO, who raised it, also verified it by trace.
- **Round 3 result:** Checked at e4dfff0. The CISO reopened it, at P3, on a new fact from the coordinator. Private vulnerability reporting is switched off for this project. The policy still gave a safe fallback, but its first instruction and the Help item led to a page that cannot take a report. What that page shows a customer was not checked. This replaces the Round 2 result.
- **Round 4 result:** Checked at 0ac90d2. The CISO verified it. Executed: SupportTests. Traced: the page warns first, then gives a route that works while the private form is off. The page is not on the main branch yet, so Help has no page to open until the owner merges this branch. The CISO holds 1 point for that.
- **Final result:** Verified by running (Round 4, CISO), with the page checked by reading.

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
- **Correction status:** Verified by running (Round 2, Reliability). Round 2 addition (failure messages): Verified by running (Round 3, Reliability).
- **Correction commits:** 3cec9b0
- **Files changed:** `Engine/videoshadows/bridge.py`, `Engine/videoshadows/maintenance.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Engine/tests/test_erase.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression tests:** Engine/tests/test_erase.py; removedItemsCanBeErased.
- **Round 2:** Not reopened. A full disk is no longer reported as a busy library.
- **Round 2 commits:** eedeb7b
- **Round 2 files:** `Engine/videoshadows/storage.py`, `Engine/tests/test_erase.py`
- **Round 2 tests:** test_what_stopped_an_erase_is_named.
- **Verification method:** Erase, then search the database for a marker address.
- **Fix group:** Import
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: 28 engine tests, and the reviewer's own erase of 400 items. No trace stayed in the library files.
- **Round 3 result:** Checked at e4dfff0. Reliability verified the messages. Executed: nine simulated failures, three causes at three steps. Each message named the right cause and said correctly whether items had been deleted. No real full disk was used. Support found that the next step in these messages could not be followed. That is now SS-086.
- **Final result:** Verified by running (Round 2, Reliability). Round 2 addition (failure messages): Verified by running (Round 3, Reliability).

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
- **Correction status:** Verified by running (Round 3, CTO).
- **Correction commits:** None
- **Files changed:** None
- **Regression tests:** None.
- **Round 2:** Not done in the first correction phase, because it needed a download. The owner approved it, and it was done in Round 2. The engineer did not run a real install. The coordinator did. Executed (coordinator's run): 50 packages were installed from their hashes and imported, and altered hashes were refused. The voice model was not downloaded.
- **Round 2 commits:** 08aeaba, 1252982
- **Round 2 files:** `Resources/runtime/requirements.in`, `Resources/runtime/requirements.txt`, `Resources/runtime/setup.sh`, `docs/Guide.md`, `Tests/VoiceShadowsTests/SetupScriptTests.swift`
- **Round 2 tests:** everyVoicePackageIsPinnedWithAHash, setupInstallsOnlyHashedWheels.
- **Verification method:** Setup must fail when a hash is missing or wrong.
- **Fix group:** Voice
- **Independent verifier:** CTO
- **Round 2 result:** The CTO marked it not done. It was corrected later.
- **Round 3 result:** Checked at e4dfff0. The CTO verified it. Executed: all 50 packages were installed offline from a local cache, with the setup script's own flags. The main speech packages import. A changed hash was refused. The CISO also verified it: with the real installer, an altered or missing hash was refused. Neither reviewer downloaded anything or used the voice model.
- **Final result:** Verified by running (Round 3, CTO).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** cf096fc
- **Files changed:** `Resources/PRIVACY.md`, `Resources/WirePrivacy.md`, `scripts/tests/test_documents.py`
- **Regression tests:** test_bundled_links_open_beside_the_document.
- **Verification method:** Resolve every relative link in the finished bundle.
- **Fix group:** Documentation
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: all 21 relative links in the packaged app's guides open.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, Support).
- **Correction commits:** 58e1a3a
- **Files changed:** `Sources/ClipShadows/Models.swift`, `Tests/ClipShadowsTests/TimelineTests.swift`
- **Regression tests:** timecodeFollowsTheRegion.
- **Verification method:** `4,5` and `4.5` under English and German settings. QA also asks to reject `0x10` and `1e3`.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support
- **Round 2 result:** Checked at 41acb81. Executed: the region test, and the merged parser alone. QA also marks it fixed.
- **Final result:** Verified by running (Round 2, Support).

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
- **Correction status:** Verified by running (Round 2, Reliability).
- **Correction commits:** 8110f37, c6f49d3
- **Files changed:** `Sources/StreamShadows/Services/LocalRecorder.swift`, `Sources/WireShadows/ResearchPackage.swift`, `Tests/StreamShadowsTests/StreamShadowsTests.swift`
- **Regression tests:** testRecordingNamesDoNotFollowTheRegion (Stream); datedFolderNamesAreTheSameEverywhere (Wire).
- **Verification method:** Create a name under Thai and Arabic settings and require the English result.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: the recording and research folder name tests. QA also marks it fixed.
- **Final result:** Verified by running (Round 2, Reliability).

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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 368c22b
- **Files changed:** `Sources/WireShadows/WeatherClient.swift`
- **Regression tests:** weatherRoundsAndUsesTheRegionsUnits.
- **Verification method:** 69.9, -0.6 and a metric region.
- **Fix group:** Wire
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: the weather test. Traced: the United Kingdom case. The live service was not called. QA also marks it fixed.
- **Final result:** Verified by running (Round 2, Principal Engineer).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** 69b0247
- **Files changed:** `Sources/Shadowstudio/StudioSurface.swift`, `Sources/Shadowstudio/Workspace.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression tests:** captureSettingsOpenDirectly, sharedSettingsWindowClosesWhenTheRoomBecomesCapture.
- **Verification method:** Open Settings from each room and require that room's controls.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: both Settings tests. UX, who raised it, ran the test and marks it fixed.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, Support) for Edit. Checked by reading (Round 2, Support) for the other rooms.
- **Correction commits:** c0ccabb, d1bff68
- **Files changed:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/WorkspaceSheets.swift`, `Sources/WireShadows/App.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/GuideView.swift`, `Sources/WireShadows/StoryInspector.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Regression tests:** inspectorShortcutMatchesTheOtherRooms, aHiddenEditorLeavesTheInspectorKeyToOtherRooms (Edit); everyListedShortcutHasACommand (Wire).
- **Verification method:** Require the same key for each room's inspector command.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support
- **Round 2 result:** Checked at 41acb81. Executed for Edit: its shortcut tests. Traced for Import, Wire, Voice and Stream. The Guide's table left out two rooms. That is now SS-082. UX, who raised it, marks the inspector part fixed, by trace. Command-K is O-2.
- **Final result:** Verified by running (Round 2, Support) for Edit. Checked by reading (Round 2, Support) for the other rooms.
- **Note:** UX counted Voice as a matching inspector toggle. Product said Voice's command opens Clip Details and moves to the Clips tab. The source agrees with Product.

### SS-048 · P3 · Old product names and versions appear to customers

- **Reviewers and original IDs:** Round 2 alias: UX-S11. UX (UX-S7), Product (CPO-S5), Support (CX-S6). The CTO added Wire's old version in cross-examination. The Chief listed old names as a preference. Source: UX-S7, CPO-S5, CX-S6; CTO cross-examination (part); CARO preference.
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
- **Correction status:** Verified by running (Round 4, QA and Product).
- **Correction commits:** dbf3f27, 444efe9, eeb832a, f4ed5a1, 3ed3416, 982cb7d, 63aaf93
- **Files changed:** `Engine/videoshadows/bridge.py`, `Resources/runtime/engine.py`, `Resources/runtime/setup.sh`, `Sources/ClipShadows/ProjectPackage.swift`, `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/StreamShadows/UI/Components/UplinkDiagnostics.swift`, `Sources/StreamShadows/ViewModels/StudioWorkspace.swift`, `Sources/VideoShadows/VideoShadowsApp.swift`, `Sources/VideoShadowsCore/EngineClient.swift`, `Sources/VideoShadowsCore/Models.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Sources/VoiceShadows/EngineWorker.swift`, `Sources/VoiceShadows/SpeechView.swift`, `Sources/VoiceShadows/StudioSession.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Sources/WireShadows/FeedList.swift`, `Sources/WireShadows/FeedListView.swift`, `Sources/WireShadows/HermesClient.swift`, `Sources/WireShadows/ReadingDigest.swift`, `Engine/tests/test_names.py`, `Tests/VideoShadowsUITests/ProductNameTests.swift`
- **Regression tests:** ProductNameTests (scans every room); test_names.py; oldProductNamesAreNotShown (one in Wire, one in Edit).
- **Round 2:** Found incomplete in Round 2 by UX (UX-S11) and Product: new recordings still used the old name. The Principal Engineer had listed that prefix as an existing file name.
- **Round 2 commits:** 2a60929
- **Round 2 files:** `CHANGELOG.md`, `Sources/StreamShadows/Services/LocalRecorder.swift`, `Sources/StreamShadows/Services/RecordingLibrary.swift`, `Sources/StreamShadows/UI/Components/LibraryView.swift`, `Tests/StreamShadowsTests/StreamShadowsTests.swift`, `Tests/StreamShadowsTests/Studio3Tests.swift`, `Tests/VideoShadowsUITests/ProductNameTests.swift`
- **Round 2 tests:** ProductNameTests; new cases in StreamShadowsTests and Studio3Tests.
- **Round 3:** Two parts, both merged. 27d870d: the name scan now reads text blocks, and three lines in Wire's agent skill use the current name. 8cc616d, merged in f9703a8: new downloads and clips go into `Shadow Studio <id>`, and older folders are still found.
- **Round 3 commits:** 27d870d; 8cc616d (merged in f9703a8)
- **Round 3 files:** `Resources/SKILL.md`, `Sources/VoiceShadows/Models.swift`, `Sources/WireShadows/Engine.swift`, `Tests/VideoShadowsUITests/ProductNameTests.swift`, `Engine/tests/test_download.py`, `Engine/tests/test_library.py`, `Engine/tests/test_names.py`, `Engine/videoshadows/library.py`, `Engine/videoshadows/media_tools.py`, `Engine/videoshadows/runtime.py`, `Tests/VideoShadowsUITests/Fixtures.swift`
- **Round 3 tests:** ProductNameTests, including theAgentSkillUsesCurrentNames; Engine/tests/test_names.py, including test_new_files_and_folders_use_the_current_name.
- **Verification method:** Scan displayed text for the six old names, with an allowlist for import and migration wording.
- **Fix group:** Import
- **Independent verifier:** QA and Product. The Principal Engineer in Round 2
- **Round 2 result:** The Principal Engineer verified it. UX and Product found a missed part, so it is not counted as verified.
- **Round 3 result:** Checked at e4dfff0. QA reopened it, at P3. Executed: a download and a clip made with the packaged engine went into folders named `VideoShadows-` and a code. No scan noticed. UX and Product verified the names of new recordings and replays. UX also found the old name in Voice's sample script. That is SS-091.
- **Round 4 result:** Checked at 0ac90d2. QA and Product verified it. Executed (QA): a new download and a new clip went into folders named `Shadow Studio` and a code. Executed (Product): the name tests. Traced: folders with both older names are still found. The doubled file ending is SS-119.
- **Final result:** Verified by running (Round 4, QA and Product).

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
- **Correction status:** Verified by running (Round 2, CTO).
- **Correction commits:** f20266a
- **Files changed:** `Engine/packaging/engine.spec`, `scripts/verify-engine.py`
- **Regression tests:** scripts/verify-engine.py.
- **Verification method:** The packaged-engine check fails if the file is present, and speech detection still runs. Repeat after each onnxruntime upgrade.
- **Fix group:** Build and packaging
- **Independent verifier:** CTO
- **Round 2 result:** Checked at 41acb81. Executed: the engine check. It finds speech in a sample and none in silence. The bundle check fails when the library is put back.
- **Final result:** Verified by running (Round 2, CTO).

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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 8af2385
- **Files changed:** `Sources/VideoShadowsUI/AppModel.swift`, `Tests/VideoShadowsUITests/ImportJobTests.swift`
- **Regression tests:** ImportJobTests (two kinds of job, seven endings each).
- **Verification method:** Inject the activity, start and fail each kind of download, and require equal begin and end counts.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: 14 combinations of job and ending, and a real failing job.
- **Final result:** Verified by running (Round 2, Principal Engineer).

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
- **Correction status:** Verified by running (Round 2, Reliability).
- **Correction commits:** 3cc0beb
- **Files changed:** `Sources/ClipShadows/EditorExport.swift`, `Tests/ClipShadowsTests/JobResultTests.swift`
- **Regression tests:** exportsSpeakOnceAndLetTheMacSleepAgain.
- **Verification method:** Equal begin and end counts for export success, failure and cancel.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: the export test, for success, failure and cancel. Actual sleep was not tested.
- **Final result:** Verified by running (Round 2, Reliability).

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
- **Correction status:** Verified by running (Round 2, Performance).
- **Correction commits:** a1ff0f1
- **Files changed:** `Sources/ClipShadows/SampleReads.swift`, `Tests/ClipShadowsTests/PoolTests.swift`
- **Regression tests:** theStallClockPausesDuringSleep, timeAsleepIsNotAStall.
- **Verification method:** Inject the clock into `ReaderWatch`, advance suspended time and require no cancellation.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Performance
- **Round 2 result:** Checked at 41acb81. Covers exports. Executed on a simulated clock. No real sleep was run. Captions were missed. That is now SS-075.
- **Final result:** Verified by running (Round 2, Performance).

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
- **Correction status:** Verified by running (Round 2, UX).
- **Correction commits:** f4ed5a1
- **Files changed:** `Sources/SnapShadows/Features/Preview/PreviewWindow.swift`, `Tests/SnapShadowsTests/AccessTests.swift`
- **Regression tests:** testCommandDeleteAsksBeforeMovingThePreviewToTheTrash.
- **Verification method:** Send the real key event to the hosted preview.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** UX
- **Round 2 result:** Checked at 41acb81. Executed: a test that sends a real Command-Delete. The question opens and the file stays.
- **Final result:** Verified by running (Round 2, UX).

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
- **Correction status:** Verified by running (Round 2, Support).
- **Correction commits:** f4ed5a1
- **Files changed:** `Sources/SnapShadows/Features/Preview/QuickPreview.swift`, `Tests/SnapShadowsTests/AccessTests.swift`
- **Regression tests:** testCaptureCardWaitsForVoiceOver.
- **Verification method:** Inject the VoiceOver state and require that no dismissal is scheduled.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support
- **Round 2 result:** Checked at 41acb81. Executed: the capture card test. Real VoiceOver speech was not run. Accessibility, who raised it, also verified it.
- **Final result:** Verified by running (Round 2, Support).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** ebf9739
- **Files changed:** `Sources/SnapShadows/Features/Selection/SelectionOverlay.swift`, `Tests/SnapShadowsTests/SelectionOverlayTests.swift`
- **Regression tests:** testMovingTheRegionSpeaksItsNewPositionAndKeepsItsSize.
- **Verification method:** Move by an arrow key and require that the value changes.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: the overlay test. Nobody listened to VoiceOver. Accessibility, who raised it, also verified it.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, UX).
- **Correction commits:** 9be320f
- **Files changed:** `Sources/WireShadows/StoryInspector.swift`, `Sources/WireShadows/Theme.swift`
- **Regression tests:** statusColoursReadOnEveryWireBackground, theInspectorPlaceholderReads.
- **Verification method:** The shared ink contrast test, on Wire's real backgrounds.
- **Fix group:** Wire
- **Independent verifier:** UX
- **Round 2 result:** Checked at 41acb81. Executed: both Wire contrast tests. Measured: the inspector text is 7.05:1. Other empty pages were missed. That is now SS-072.
- **Final result:** Verified by running (Round 2, UX).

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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** cf096fc, 63aaf93, 41acb81
- **Files changed:** `docs/Guide.md`, `scripts/tests/test_documents.py`
- **Regression tests:** test_documents, including test_guide_lists_the_tools_that_settings_ask_for.
- **Verification method:** A documentation check for every external tool named in settings.
- **Fix group:** Documentation
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: the table test. Product also ran it. It passes.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, Reliability).
- **Correction commits:** eeb832a
- **Files changed:** `Resources/runtime/engine.py`, `Resources/runtime/setup.sh`, `Tests/VoiceShadowsTests/SetupScriptTests.swift`
- **Regression tests:** bundledSetupScriptUsesStudiosRuntimeFolder.
- **Verification method:** Compare the script's bundled default with the app's runtime location.
- **Fix group:** Voice
- **Independent verifier:** Reliability
- **Round 2 result:** Checked at 41acb81. Executed: the setup script test.
- **Final result:** Verified by running (Round 2, Reliability).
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
- **Correction status:** Verified by running (Round 2, QA).
- **Correction commits:** d1bff68, f665608
- **Files changed:** `Sources/WireShadows/App.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/GuideView.swift`, `Sources/WireShadows/StoryInspector.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`
- **Regression tests:** everyListedShortcutHasACommand.
- **Verification method:** Check every listed Wire shortcut against its active commands.
- **Fix group:** Wire
- **Independent verifier:** QA
- **Round 2 result:** Checked at 41acb81. Executed: the shortcut table test. The key was not pressed in a running app. Product also ran it. It passes.
- **Final result:** Verified by running (Round 2, QA).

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
- **Correction status:** Verified by running (Round 2, Product).
- **Correction commits:** 69b0247
- **Files changed:** `Sources/Shadowstudio/Workspace.swift`, `Sources/WireShadows/App.swift`, `Tests/ShadowstudioTests/ShellTests.swift`
- **Regression tests:** wireHelpHasContentBeforeWireOpens.
- **Verification method:** Open it from the menu on a fresh launch.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Product
- **Round 2 result:** Checked at 41acb81. Executed: the guide draws while Wire is not loaded. The item was not chosen from the menu of a running app.
- **Final result:** Verified by running (Round 2, Product).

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
- **Correction status:** Verified by running (Round 3, Product and QA).
- **Correction commits:** f5e84cb, a4b39de
- **Files changed:** `Sources/ClipShadows/AudioAnalysis.swift`, `Sources/ClipShadows/CompositionBuilder.swift`, `Sources/ClipShadows/EditorImport.swift`, `Sources/ClipShadows/EditorSmartTools.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/HardwareExporter.swift`, `Sources/ClipShadows/ImportBatch.swift`, `Sources/ClipShadows/Models.swift`, `Sources/ClipShadows/ProjectLibrary.swift`, `Sources/ClipShadows/ProjectPackage.swift`, `Sources/ClipShadows/SampleProject.swift`, `Sources/ClipShadows/SmartAutoTools.swift`, `Sources/ClipShadows/StagingLedger.swift`, `Sources/ClipShadows/VideoCompositor.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Regression tests:** WordingTests: everyErrorSaysWhatToDo, damagedProjectsAndPackagesNameTheRightRecovery.
- **Round 2:** Reopened in Round 2 by Product, at P3: an export failure reported by the system had no next step.
- **Round 2 commits:** 7238319, 878eda7
- **Round 2 files:** `Sources/ClipShadows/EditorExport.swift`, `Sources/ClipShadows/EditorImport.swift`, `Sources/ClipShadows/EditorPlayback.swift`, `Sources/ClipShadows/EditorSmartTools.swift`, `Sources/ClipShadows/EditorStore.swift`, `Sources/ClipShadows/HardwareExporter.swift`, `Sources/ClipShadows/ProjectLibrary.swift`, `Sources/ClipShadows/ProjectSave.swift`, `Tests/ClipShadowsTests/ReliabilityTests.swift`, `Tests/ClipShadowsTests/WordingTests.swift`
- **Round 2 tests:** failuresAreExplainedInPlainWords, everyErrorSaysWhatToDo, systemErrorsKeepTheirDetailAndGainANextStep, failedSavesAndOpensSayHowToGoOn, diskAndPreviewProblemsNameTheRightStep.
- **Verification method:** Require a next step in every error of these types.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Product
- **Round 2 result:** Product reopened it.
- **Round 3 result:** Checked at e4dfff0. Product and QA verified it. Executed: the wording tests, and the export wording for seven system errors. Full and read-only disks were simulated. One rare message without a next step remains (O-49).
- **Final result:** Verified by running (Round 3, Product and QA).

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
- **Correction status:** Partly done, by design. Completed part: Checked by reading (Round 2, Principal Engineer).
- **Correction commits:** b666a67
- **Files changed:** `Engine/videoshadows/runtime.py`, `Engine/tests/test_report.py`
- **Regression tests:** DiagnosticsTests.
- **Verification method:** No test was named. Records suggestion: the ported engine tests pass and diagnostics do not name PySide6.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Traced: both removed items are gone and had no callers. The platform branches are kept by design.
- **Final result:** Partly done, by design. Completed part: Checked by reading (Round 2, Principal Engineer).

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
- **Correction status:** Verified by running (Round 2, CTO).
- **Correction commits:** bb6bed8
- **Files changed:** `Sources/StreamShadows/Services/AudioMixer.swift`, `Tests/StreamShadowsTests/StreamShadowsTests.swift`
- **Regression tests:** testAudioResampling44100To48000.
- **Verification method:** The moved test.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** CTO
- **Round 2 result:** Checked at 41acb81. Executed: the moved test and the two timing tests. A step 0.1% too large would fail the test. The Principal Engineer, who raised it, also verified it.
- **Final result:** Verified by running (Round 2, CTO).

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
- **Correction status:** Verified by running (Round 2, Performance).
- **Correction commits:** 2159f65
- **Files changed:** `Sources/ClipShadows/TimelineView.swift`, `Tests/ClipShadowsTests/InterfaceTests.swift`
- **Regression tests:** goingToTheEndAfterAResizeRevealsThePlayhead; also repeatingTimecodeAfterPanningRevealsTheSameFrame and zoomedTimelineFollowsLongJumps.
- **Verification method:** Run `scripts/test-interface.sh`, which uses design version 15.0. Repeat the reproduction by hand.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Performance
- **Round 2 result:** Checked at 41acb81. Executed: the reviewer's own small program at design version 15.0. The jumps fail without the correction and work with it.
- **Final result:** Verified by running (Round 2, Performance).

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
- **Correction status:** Verified by running (Round 2, Principal Engineer).
- **Correction commits:** 9090bc1, 4c3c138
- **Files changed:** `Engine/videoshadows/bridge.py`, `Engine/tests/test_preview.py`, `Tests/VideoShadowsUITests/ImportPreviewTests.swift`, `Tests/VideoShadowsUITests/LibraryRestoreTests.swift`
- **Regression tests:** Engine/tests/test_preview.py; aPreviewArrivesWholeAndDecodes.
- **Verification method:** Send images on both sides of the 2 MB limit through the real engine and decode them in the app.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Round 2 result:** Checked at 41acb81. Executed: the preview tests, with the real engine and the last pixel decoded.
- **Final result:** Verified by running (Round 2, Principal Engineer).

### SS-066 · P3 · A build can package an old Import engine

- **Reviewers and original IDs:** CTO. Alias: CTO-S8.
- **Severity:** P3, as raised in Round 2.
- **Category:** Build integrity
- **Description:** The build asks only whether an engine exists. It does not ask whether the engine matches the current source.
- **Files and lines:** `scripts/build.sh:9-11`; `scripts/bundle.py` (`package_problems`)
- **Evidence:**
  - Executed (CTO, in a copy): the engine source was changed, and `build.sh` went on without rebuilding the engine.
  - Executed (CTO): the bundle check then passed the app with the old engine.
- **Reproduction:** Build once, edit any file in `Engine/videoshadows`, then build again.
- **Expected:** The app holds the current engine, or the build stops.
- **Actual:** The app holds the old engine and passes the check.
- **Customer impact:** A fix to Import can be missing from a local build that passes every packaging check. A release made from a fresh clone is not affected.
- **Root cause:** The check compares package versions, not the engine's own source.
- **Recommended correction:** Record a digest of the engine source, locks and packaging files. Rebuild when it differs, and compare it in the bundle check.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, CTO).
- **Correction commits:** 9ad3948
- **Files changed:** `scripts/build-engine.sh`, `scripts/build.sh`, `scripts/bundle.py`, `scripts/tests/test_bundle.py`, `scripts/tests/test_engine_environment.py`, `scripts/tests/test_engine_reuse.py`
- **Regression tests:** scripts/tests/test_engine_reuse.py (3); test_an_engine_built_from_other_source_fails.
- **Verification method:** Change one engine file and require a rebuild or a failed check.
- **Fix group:** Build and packaging
- **Independent verifier:** CTO
- **Round 3 result:** Checked at e4dfff0. The CTO verified it. Executed with a real engine: an unchanged engine is reused. After an edit, the build replaces the engine or stops, and the bundle check fails the finished app.
- **Final result:** Verified by running (Round 3, CTO).
- **Note:** Present in Round 1 and missed there. The CISO deducted for it too.

### SS-067 · P3 · Two shipped libraries have no licence text, and the check allows it

- **Reviewers and original IDs:** CISO; CTO deduction. Alias: SEC2-S1.
- **Severity:** P3, as raised in Round 2.
- **Category:** Licensing
- **Description:** SVT-AV1 and CTranslate2 ship without their licence texts. The bundle check prints a note and passes.
- **Files and lines:** `Licenses/Native/index.json`; `scripts/bundle.py` (`notice_problems`, `main`)
- **Evidence:**
  - Executed (CISO): the check on the packaged app printed the note for both libraries and passed.
  - Traced: a release check treats them the same way.
- **Reproduction:** Run the bundle check on the packaged app.
- **Expected:** Both texts are in the app, and a missing text fails the check.
- **Actual:** Both texts are missing, and the check passes.
- **Customer impact:** Both licences ask for their text to travel with the program.
- **Root cause:** The index had empty entries for both, and the check only listed them.
- **Recommended correction:** Add both texts from their sources. Fail the check when a text is missing.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, CTO).
- **Correction commits:** 9ad3948
- **Files changed:** `Engine/third_party.py`, `Licenses/Native/CTranslate2.txt`, `Licenses/Native/SVT-AV1-patents.txt`, `Licenses/Native/SVT-AV1.txt`, `Licenses/Native/index.json`, `scripts/bundle.py`, `scripts/tests/test_bundle.py`
- **Regression tests:** test_a_component_without_any_text_fails, test_every_listed_component_has_a_text.
- **Verification method:** Remove a text and require the check to fail.
- **Fix group:** Build and packaging
- **Independent verifier:** CTO and CISO
- **Round 3 result:** Checked at e4dfff0. The CTO verified it. Executed on a copy of the finished app: the check failed when one text was removed and when another was emptied. It named the component. The CISO got the same result.
- **Final result:** Verified by running (Round 3, CTO).
- **Note:** This was listed as a remaining risk of SS-025. The CISO raised it as a separate defect. SS-025 keeps the licence decision.

### SS-068 · P2 · Restore calls a good Import backup damaged

- **Reviewers and original IDs:** Principal Engineer. Alias: PSE-S4.
- **Severity:** P2, as raised in Round 2.
- **Category:** False message, data protection
- **Description:** Every database error during a restore becomes "This backup is damaged or is not an Import library. Choose another backup."
- **Files and lines:** `Engine/videoshadows/maintenance.py:86-87`
- **Evidence:**
  - Executed (Principal Engineer): a good backup on a read-only disk image was called damaged.
  - Executed (Principal Engineer): a good backup was called damaged when the destination disk was full. It restored when there was space.
- **Reproduction:** Restore a good backup from read-only media, or with a nearly full disk.
- **Expected:** The message names the real cause.
- **Actual:** The message says the backup is damaged.
- **Customer impact:** Someone recovering a library may throw away the only good backup.
- **Root cause:** All database errors share one message. Backups were also saved in a mode that needs files beside them.
- **Recommended correction:** Save each backup as one self-contained file. Open older ones without writing beside them. Report a full disk and an unreadable place separately.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, Principal Engineer).
- **Correction commits:** 39bc301
- **Files changed:** `Engine/videoshadows/maintenance.py`, `Engine/videoshadows/storage.py`, `Engine/tests/test_restore.py`
- **Regression tests:** Engine/tests/test_restore.py, including test_a_good_backup_is_not_called_damaged and test_a_backup_on_read_only_media_can_be_restored.
- **Verification method:** Restore from read-only media and with an injected full-disk error.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Round 3 result:** Checked at e4dfff0. The Principal Engineer verified it. Executed: the restore tests, injected database errors at two stages, and old-style backups in a write-protected folder. Each cause got its own message. The packaged engine passed too.
- **Final result:** Verified by running (Round 3, Principal Engineer).
- **Note:** Found while attacking the SS-004 correction.

### SS-069 · P3 · Some feeds lose their date

- **Reviewers and original IDs:** Principal Engineer. Alias: PSE-S5.
- **Severity:** P3, as raised in Round 2.
- **Category:** Regression from SS-003
- **Description:** An RSS item whose only date is `atom:updated` or `a10:updated` now has no date.
- **Files and lines:** `Sources/WireShadows/RSSClient.swift:228-234`
- **Evidence:**
  - Executed (Principal Engineer): the baseline parser read the date. The corrected parser returned none.
- **Reproduction:** Parse an RSS item with only an Atom date.
- **Expected:** The date is read.
- **Actual:** There is no date, so Wire uses the time of the check.
- **Customer impact:** An old story counts as new. How many real feeds do this is unknown.
- **Root cause:** SS-003 stopped every element with another prefix, dates included.
- **Recommended correction:** Accept `updated` and `published` in the Atom namespace as dates only.
- **The fix must not:** Photo details must still never count.
- **Correction status:** Verified by running (Round 3, Principal Engineer).
- **Correction commits:** 96e588c
- **Files changed:** `Sources/WireShadows/RSSClient.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`
- **Regression tests:** anAtomDateDatesTheStoryAndNothingElse (7 cases).
- **Verification method:** Parse both prefixes, and a false Atom prefix that must not count.
- **Fix group:** Wire
- **Independent verifier:** Principal Engineer
- **Round 3 result:** Checked at e4dfff0. The Principal Engineer verified it. Executed: the feed tests, and 24 of the reviewer's own feeds. The correction made a hostile feed very slow. That is now SS-095.
- **Final result:** Verified by running (Round 3, Principal Engineer).
- **Note:** The first correction log listed this as a remaining risk of SS-003.

### SS-070 · P3 · An earlier Import restore can come back

- **Reviewers and original IDs:** Principal Engineer. Alias: PSE-S6.
- **Severity:** P3, as raised in Round 2.
- **Category:** Recovery order
- **Description:** If a second restore is interrupted while a first one still waits, both copies stay.
- **Files and lines:** `Engine/videoshadows/maintenance.py:136-140, 146-148`
- **Evidence:**
  - Executed (Principal Engineer): the first start opened the new backup. The second start switched to the older one.
- **Reproduction:** Leave one restore waiting. Interrupt a second one just after its copy is ready. Start the app twice.
- **Expected:** The latest restore stays in use.
- **Actual:** The older backup becomes the library at the second start.
- **Customer impact:** Newer work moves to a Replaced Library folder. Nothing is deleted.
- **Root cause:** Only the newest waiting copy was used, and the others stayed.
- **Recommended correction:** When a switch finishes, set the other waiting copies aside.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, Principal Engineer).
- **Correction commits:** 39bc301
- **Files changed:** `Engine/videoshadows/maintenance.py`, `Engine/videoshadows/storage.py`, `Engine/tests/test_restore.py`
- **Regression tests:** test_the_latest_restore_wins_after_an_interruption, test_an_older_restore_does_not_return_when_the_latest_is_unreadable.
- **Verification method:** Interrupt a second restore, start twice and require the latest library.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer
- **Round 3 result:** Checked at e4dfff0. The Principal Engineer verified it. Executed: three waiting copies with the clock set back, and 84 forced stops. The latest restore won, and no bad state was left.
- **Final result:** Verified by running (Round 3, Principal Engineer).

### SS-071 · P3 · Edit's disk-image tests fail in the normal temporary folder

- **Reviewers and original IDs:** QA. Alias: QA-S8.
- **Severity:** P3, as raised in Round 2.
- **Category:** Test fault
- **Description:** Both opt-in full-disk tests stop with "The test image did not mount at the requested location." The volumes had mounted there and stayed mounted.
- **Files and lines:** `Tests/ClipShadowsTests/DiskImage.swift:52-55` and the failure path in `attach()`
- **Evidence:**
  - Executed (QA): both tests failed this way.
  - Executed (QA, two-line program): the test shortens the system's path and then compares it with the full one.
- **Reproduction:** Switch on the disk tests and run the two `fullDisk` tests from the normal temporary folder.
- **Expected:** The tests run and eject their volumes.
- **Actual:** They fail for a reason unrelated to the app and leave the volumes mounted.
- **Customer impact:** None for customers. Edit's behaviour on a full disk stays unproven.
- **Root cause:** The two sides of the comparison use different forms of one path.
- **Recommended correction:** Compare real paths, and eject the volume if a check fails.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Checked by reading (Rounds 3 and 4, QA).
- **Correction commits:** 9e8b230
- **Files changed:** `Tests/ClipShadowsTests/DiskImage.swift`, `Tests/ClipShadowsTests/ExportTests.swift`
- **Regression tests:** aMountMustBelongToTheExpectedImage.
- **Verification method:** Run both full-disk tests from the normal temporary folder.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA
- **Round 3 result:** Checked at e4dfff0. QA checked it by reading. Traced: the code that ejects the image after a failure. Executed: only the old and new path comparison, on a real folder. The new one matched and the old one did not. The two full-disk tests were not run.
- **Round 4 result:** Checked at 0ac90d2. QA checked it by reading again. Nothing had changed. Executed: the path comparison only. The two full-disk tests were not run, because the review allows no small disk images.
- **Final result:** Checked by reading (Rounds 3 and 4, QA).
- **Note:** These tests are off by default. The Round 3 rules do not allow small disk images, so a full proof may stay open.

### SS-072 · P3 · Instructions on empty pages in Import and Wire are too faint

- **Reviewers and original IDs:** UX. Alias: UX-S8.
- **Severity:** P3, as raised in Round 2.
- **Category:** Contrast
- **Description:** The words that tell a new customer what to do first use the Mac's standard grey.
- **Files and lines:** `Sources/VideoShadowsUI/DiscoverView.swift:34, 116`; `Sources/WireShadows/ContentView.swift:34`; `Sources/WireShadows/ReaderListView.swift:306-346`
- **Evidence:**
  - Measured (UX, drawn pixels): 3.94 and 3.95:1 in Wire on a light Mac, and about the same in Import.
- **Reproduction:** Open Import or Wire with nothing in it on a light Mac.
- **Expected:** At least 4.5:1.
- **Actual:** About 3.95:1.
- **Customer impact:** The first instructions in two rooms are among the faintest words on the page.
- **Root cause:** The system's empty page and Import's own text use the secondary grey.
- **Recommended correction:** Use the shared secondary ink.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, UX).
- **Correction commits:** 96e8c51, eea7749, acf8b68
- **Files changed:** `Sources/VideoShadowsUI/`: Components.swift, DiscoverView.swift, InspectorView.swift, JobTables.swift, PlayerView.swift, SettingsView.swift, TranscriptsView.swift; `Sources/WireShadows/`: AlertsView.swift, BackupView.swift, ContentView.swift, CoverageView.swift, EditorialBriefView.swift, EmptyPage.swift, FeedEditorView.swift, FeedListView.swift, GroupRepairView.swift, GuideView.swift, HandoffView.swift, LibraryView.swift, MacAppearance.swift, NotificationPreferences.swift, OperatorControlsView.swift, ReaderListView.swift, ReadingDigest.swift, SettingsView.swift, SetupView.swift, SourceManagerView.swift, StoryInspector.swift, Theme.swift; `Tests/VideoShadowsUITests/`: AppModelAndRenderingTests.swift, ImportTextTests.swift; `Tests/WireShadowsTests/`: WireContrastTests.swift
- **Regression tests:** everyEmptyPageUsesTheReadableOne, theInspectorPlaceholderReads, formValuesAndWashesRead; emptyPageWordsAreReadable, emptyPagesUseTheReadableGray.
- **Verification method:** Extend Wire's placeholder contrast test to these pages.
- **Fix group:** Wire
- **Independent verifier:** UX
- **Round 3 result:** Checked at e4dfff0. UX verified it. Measured on drawn pictures: at least 6.83:1 in Import and 7.05:1 in Wire. It was about 3.9:1.
- **Final result:** Verified by running (Round 3, UX).
- **Note:** Present in Round 1 and missed there. The Import group corrected Import's part. The cause is the same as SS-076, in other text.

### SS-073 · P3 · Import shows a green "running" dot beside "Library unavailable"

- **Reviewers and original IDs:** UX. Alias: UX-S9.
- **Severity:** P3, as raised in Round 2.
- **Category:** Contradicting status
- **Description:** The symbol follows the engine and ignores a library problem. Its spoken label is "Engine running".
- **Files and lines:** `Sources/VideoShadowsUI/Components.swift:205-216`; `Sources/VideoShadowsUI/AppModel.swift:1035-1046`
- **Evidence:**
  - Executed (rendered pictures of a damaged library, UX): the green dot appears in light and dark.
  - Traced: the spoken label.
- **Reproduction:** Open Import with a damaged library.
- **Expected:** A warning symbol.
- **Actual:** A green dot.
- **Customer impact:** A quick look says all is well when the library cannot be used.
- **Root cause:** The symbol was tied only to the engine.
- **Recommended correction:** Show the warning symbol whenever there is a library problem.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, UX).
- **Correction commits:** acf8b68
- **Files changed:** `Sources/VideoShadowsUI/Components.swift`, `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`
- **Regression tests:** theEngineSymbolFollowsALibraryProblem, recoveryAndPrivacyScreensRender.
- **Verification method:** Require the symbol and its label to follow the library problem.
- **Fix group:** Import
- **Independent verifier:** UX
- **Round 3 result:** Checked at e4dfff0. UX verified it. Executed: the test. An orange warning sits beside "Library unavailable" in the light and dark pictures.
- **Final result:** Verified by running (Round 3, UX).

### SS-074 · P3 · Voice's "Clipped" warning is too faint in light mode

- **Reviewers and original IDs:** UX. Alias: UX-S10.
- **Severity:** P3, as raised in Round 2.
- **Category:** Contrast
- **Description:** The small warning is drawn in the Mac's red.
- **Files and lines:** `Sources/VoiceShadows/RecordingView.swift:265`
- **Evidence:**
  - Traced: the colour in the source. UX calculated 3.57:1 on white and did not photograph the state.
- **Reproduction:** Record a take that is too loud on a light Mac.
- **Expected:** At least 4.5:1.
- **Actual:** 3.57:1, by calculation.
- **Customer impact:** The message that a take is spoiled is hard to read.
- **Root cause:** The system red was used for words.
- **Recommended correction:** Use the shared danger ink.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, UX), with the recording timer checked by reading.
- **Correction commits:** 3232bcd
- **Files changed:** `Sources/VoiceShadows/RecordingView.swift`, `Tests/VoiceShadowsTests/VoiceTextTests.swift`
- **Regression tests:** voiceWordsUseReadableInks.
- **Verification method:** Extend the scan for coloured words to Voice.
- **Fix group:** Voice
- **Independent verifier:** UX
- **Round 3 result:** Checked at e4dfff0. UX verified it. Measured: "Clipped" reads 6.43:1 in light and 5.92:1 in dark. Traced: the recording timer uses the same colour.
- **Final result:** Verified by running (Round 3, UX), with the recording timer checked by reading.
- **Note:** A neighbour of SS-009.

### SS-075 · P3 · Sleep can end automatic captions

- **Reviewers and original IDs:** Performance. Alias: PERF-S3.
- **Severity:** P3, as raised in Round 2.
- **Category:** Sleep and wake
- **Description:** Edit allows 120 seconds for captions on a clock that counts sleep.
- **Files and lines:** `Sources/ClipShadows/SmartAutoTools.swift:98`
- **Evidence:**
  - Traced: the clock in the source. No real sleep was run.
- **Reproduction:** Start automatic captions and let the Mac sleep for two minutes.
- **Expected:** The captions finish after the Mac wakes.
- **Actual:** Edit can say "Transcription timed out. Try a shorter clip."
- **Customer impact:** The advice is wrong and the captions must be started again. No saved work is lost.
- **Root cause:** SS-052 corrected the clock for exports only.
- **Recommended correction:** Use the awake clock that exports use.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, Performance).
- **Correction commits:** 254f96b
- **Files changed:** `Sources/ClipShadows/SampleReads.swift`, `Sources/ClipShadows/SmartAutoTools.swift`, `Tests/ClipShadowsTests/PoolTests.swift`
- **Regression tests:** timeAsleepDoesNotEndCaptions.
- **Verification method:** Simulate time asleep and require the captions to go on.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Performance
- **Round 3 result:** Checked at e4dfff0. Performance verified it. Executed on a simulated clock: time asleep does not count, and cancelling still works. No real sleep and no real transcription were run.
- **Final result:** Verified by running (Round 3, Performance).
- **Note:** A neighbour of SS-052.

### SS-076 · P3 · Other small text in Capture is too faint

- **Reviewers and original IDs:** Performance. Alias: PERF-S4.
- **Severity:** P3, as raised in Round 2.
- **Category:** Contrast
- **Description:** "(Preview)" beside Video and the captions in Capture's settings use the system grey.
- **Files and lines:** `Sources/SnapShadows/Features/MenuBar/CapturePopover.swift:307`; `Sources/SnapShadows/Features/Settings/SettingsView.swift:41, 87, 118, 222, 306`
- **Evidence:**
  - Measured (Performance): the colour gives 3.95:1 in light mode.
- **Reproduction:** Open Capture and its settings on a light Mac.
- **Expected:** At least 4.5:1.
- **Actual:** 3.95:1.
- **Customer impact:** Small supporting text is hard to read.
- **Root cause:** SS-030 corrected only the lines it listed.
- **Recommended correction:** Use the ink from SS-030.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, UX and Accessibility).
- **Correction commits:** 44b1d46
- **Files changed:** `Sources/ClipShadows/`: ClipShadowsApp.swift, InspectorPane.swift, LibraryPane.swift, MomentSheets.swift, ViewerPane.swift, WorkspaceSheets.swift; `Sources/Shadowstudio/`: StudioSurface.swift, Workspace.swift; `Sources/SnapShadows/Features/MenuBar/`: CapturePopover.swift; `Sources/SnapShadows/Features/Preview/`: Crop.swift, PreviewWindow.swift, QuickPreview.swift; `Sources/SnapShadows/Features/Settings/`: SettingsView.swift; `Sources/StreamShadows/UI/Components/`: AudioMixerPanel.swift, LibraryView.swift, QuickActionsPanel.swift, SceneEditor.swift, StudioTools.swift, UplinkDiagnostics.swift; `Sources/StreamShadows/UI/`: ContentView.swift, SettingsView.swift; `Sources/StudioKit/`: ReadableText.swift; `Sources/VideoShadowsUI/`: Components.swift, DiscoverView.swift, InspectorView.swift, JobTables.swift, PlayerView.swift, SettingsView.swift, TranscriptsView.swift; `Sources/VoiceShadows/`: RecordingView.swift, SpeechView.swift, StudioSettings.swift, VoiceEditor.swift, VoiceShadowsApp.swift; `Sources/WireShadows/`: SettingsView.swift, Theme.swift; `Tests/StudioKitTests/`: ReadableTextTests.swift; `Tests/VideoShadowsUITests/`: ImportTextTests.swift; `Tests/WireShadowsTests/`: WireContrastTests.swift
- **Regression tests:** ReadableTextTests (StudioKit).
- **Round 3:** The Quick Preview card is now solid. So are Capture's countdown, Edit's problem banner, Import's messages and all eight popovers. A scan lists the see-through surfaces that remain.
- **Round 3 commits:** 4ef97ae
- **Round 3 files:** `Sources/ClipShadows/ClipShadowsApp.swift`, `Sources/ClipShadows/ViewerPane.swift`, `Sources/SnapShadows/Features/MenuBar/Countdown.swift`, `Sources/SnapShadows/Features/Preview/QuickPreview.swift`, `Sources/StreamShadows/UI/Components/AudioMixerPanel.swift`, `Sources/StreamShadows/UI/Components/StudioNotices.swift`, `Sources/StreamShadows/UI/ContentView.swift`, `Sources/StudioKit/ReadableText.swift`, `Sources/VideoShadowsUI/Components.swift`, `Sources/VoiceShadows/RecordingView.swift`, `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/WireShadows/ContentView.swift`, `Sources/WireShadows/ReaderListView.swift`, `Tests/SnapShadowsTests/AccessTests.swift`, `Tests/SnapShadowsTests/InterfaceTests.swift`, `Tests/StudioKitTests/ReadableTextTests.swift`
- **Round 3 tests:** testFloatingPanelsReadOverAnyWindow, wordsSitOnSolidSurfaces.
- **Verification method:** Scan each room for words in the system grey and measure drawn text.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** UX and Accessibility
- **Round 3 result:** Checked at e4dfff0. UX reopened it for Quick Preview, at P3. Measured: the card is see-through, so its detail line falls to 1.41:1 over a white window on a dark Mac, and to 1.75:1 over a black window on a light Mac. Every other room that UX looked at is readable. Accessibility verified the text in six rooms, measured at 5.94:1 or better for the shared ink. Its record does not mention Quick Preview.
- **Round 4 result:** Checked at 0ac90d2. UX and Accessibility verified it. Measured (UX): Quick Preview's detail line reads 7.05:1 in light and 6.85:1 in dark, over white and over black. The shared background of the eight popovers reads 5.48:1 or better, with sample words. Measured (Accessibility): Import's message and a real popover read 5.48:1 in light and 6.41:1 in dark. Not photographed: Capture's countdown, Edit's problem banner and Stream's "Preview Paused" label.
- **Final result:** Verified by running (Round 4, UX and Accessibility).
- **Note:** The correction covers this text in every room, not only Capture.

### SS-077 · P3 · A second open copy can overwrite Voice changes

- **Reviewers and original IDs:** Reliability. Alias: SRE-S6.
- **Severity:** P3, as raised in Round 2.
- **Category:** Data protection
- **Description:** A save does not notice that another copy of the app changed the library.
- **Files and lines:** `Sources/VoiceShadows/WorkspaceStore.swift:1422` (`saveLibrary`)
- **Evidence:**
  - Executed (Reliability, two stores on one library): a voice was renamed in the first. A transcript was added in the second. Both saves succeeded and the rename was lost.
- **Reproduction:** Open one Voice library in two running copies. Change something in each.
- **Expected:** The second save notices the change, as Edit does.
- **Actual:** It overwrites the first change without a warning.
- **Customer impact:** Names, trims, transcripts or clip entries can be lost. Audio stays on disk. It needs two open copies, which is unusual.
- **Root cause:** The save did not compare the file with the last version it read.
- **Recommended correction:** Compare before saving, and stop with a message if the file differs.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, Principal Engineer and Reliability).
- **Correction commits:** 25c8a7e
- **Files changed:** `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `docs/Guide.md`, `Tests/VoiceShadowsTests/LibraryIndexTests.swift`
- **Regression tests:** aSecondCopyCannotOverwriteTheFirst, onlyChoosingAnotherVoiceIsNotAConflict.
- **Verification method:** Save from two stores and require the second to stop.
- **Fix group:** Voice
- **Independent verifier:** Principal Engineer and Reliability
- **Round 3 result:** Checked at e4dfff0. The Principal Engineer and Reliability verified it. Executed: two stores on one library, in one process and in two. The second save was refused, both choices worked, and both versions were kept. Two saves within about 2 ms can still both succeed (O-25). The banner was drawn but not clicked in the running app.
- **Final result:** Verified by running (Round 3, Principal Engineer and Reliability).
- **Note:** This was unverified concern U-19 in Round 1.

### SS-078 · P3 · Left and Right on a focused Edit slider move the playhead

- **Reviewers and original IDs:** Accessibility. Alias: A11Y-S7.
- **Severity:** P3, as raised in Round 2.
- **Category:** Keyboard
- **Description:** Previous Frame and Next Frame use the same plain keys in the menu, and the menu sees them first.
- **Files and lines:** `Sources/ClipShadows/EditorCommands.swift`; `Sources/ClipShadows/TypingKeys.swift:22`
- **Evidence:**
  - Executed (Accessibility, the real Edit view and menus at design version 15.0, in a hidden test window): Left and Right moved the playhead. Up, Down and VoiceOver moved the slider one step.
- **Reproduction:** Turn on Keyboard Navigation, focus a slider in Edit and press Right.
- **Expected:** The slider moves one step.
- **Actual:** The playhead moves one frame.
- **Customer impact:** Two of the four arrow keys do the wrong thing. Nothing is blocked.
- **Root cause:** The key guard from SS-008 protects text only.
- **Recommended correction:** Give plain Left and Right to a focused slider before the menu sees them.
- **The fix must not:** The arrows must still step frames when no slider has focus.
- **Correction status:** Verified by running (Round 3, Accessibility).
- **Correction commits:** 49c476f
- **Files changed:** `Sources/ClipShadows/TypingKeys.swift`, `Tests/ClipShadowsTests/AdjustmentTests.swift`, `Tests/ClipShadowsTests/TypingKeyTests.swift`
- **Regression tests:** plainArrowsReachAFocusedSlider, sideArrowsPassTheTimelineMenu.
- **Verification method:** Send the keys to a real slider with the menu present, at design version 15.0.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Accessibility
- **Round 3 result:** Checked at e4dfff0. Accessibility verified it. Executed in the real Edit view, with its real menus, at design version 15.0. All four arrows move a focused slider one step, and the playhead stays put. Keyboard Navigation was simulated.
- **Final result:** Verified by running (Round 3, Accessibility).
- **Note:** Older than the SS-011 correction. The SS-011 record said that arrow keys move exactly one step. That was true only without the menu.

### SS-079 · P3 · The README explains the app only after maintenance notes

- **Reviewers and original IDs:** Product. Alias: CPO-S8.
- **Severity:** P3, as raised in Round 2.
- **Category:** First impression
- **Description:** The first description of the app is on line 29, after about ten maintenance notes.
- **Files and lines:** `README.md:1-29`
- **Evidence:**
  - Traced: read.
- **Reproduction:** Open the README.
- **Expected:** Purpose, audience and first step at the top.
- **Actual:** Maintenance notes come first.
- **Customer impact:** A new customer cannot quickly tell why to choose the app.
- **Root cause:** Notes were added at the top over time.
- **Recommended correction:** Move the description and the room table under the title. Keep the notes lower down.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, Product).
- **Correction commits:** e65422f
- **Files changed:** `README.md`, `scripts/tests/test_documents.py`
- **Regression tests:** test_the_readme_says_what_the_app_is_first.
- **Verification method:** Require the description before the first note.
- **Fix group:** Documentation
- **Independent verifier:** Product
- **Round 3 result:** Checked at e4dfff0. Product verified it. Executed: the new test passes, and fails on the old README.
- **Final result:** Verified by running (Round 3, Product).

### SS-080 · P3 · A project in the Trash cannot be recognised

- **Reviewers and original IDs:** Support. Alias: CX2-S1.
- **Severity:** P3, as raised in Round 2.
- **Category:** Recovery
- **Description:** Projects are stored under an identifier. The Trash shows only that identifier.
- **Files and lines:** `Sources/ClipShadows/ProjectLibrary.swift:108`; `Sources/ClipShadows/ProjectTrash.swift`; `Sources/ClipShadows/TrashPrompts.swift`
- **Evidence:**
  - Traced: read.
- **Reproduction:** Move two projects to the Trash and look for one of them.
- **Expected:** The customer can tell them apart.
- **Actual:** Each file has only a code for a name.
- **Customer impact:** The app says to choose Put Back, but the customer must guess which file.
- **Root cause:** SS-014 moved the file unchanged.
- **Recommended correction:** Add a Put Back action in Projects, or show the file name to look for.
- **The fix must not:** Support warned that renaming a file in the Trash would break Put Back.
- **Correction status:** Verified by running (Round 3, Support), with Finder's Put Back checked by reading.
- **Correction commits:** 34c8cf7
- **Files changed:** `Sources/ClipShadows/ProjectLibrary.swift`, `Sources/ClipShadows/ProjectTrash.swift`, `Sources/ClipShadows/TrashPrompts.swift`, `Tests/ClipShadowsTests/ProjectTrashTests.swift`
- **Regression tests:** trashedProjectsCarryTheirNames, theOldestProjectAndConflictsAreSafe.
- **Verification method:** Trash two projects, then find and restore one from what the app shows.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support
- **Round 3 result:** Checked at e4dfff0. Support verified it. Executed: 8 project Trash tests. Traced: Finder's own Put Back, which was not used. The Principal Engineer also ran seven awkward names and a move that failed half way. Nothing was lost.
- **Final result:** Verified by running (Round 3, Support), with Finder's Put Back checked by reading.
- **Note:** The correction does rename the file, on its way to the Trash, and restores the library's own name afterwards. See the correction log.

### SS-081 · P3 · The removal steps leave out private copies

- **Reviewers and original IDs:** Support; CISO deduction. Alias: CX2-S2.
- **Severity:** P3, as raised in Round 2.
- **Category:** Privacy, documentation
- **Description:** A failed Wire import can leave a hidden folder with a full private copy. Terminal backups leave folders in the home folder with every room's preferences. The Guide lists neither.
- **Files and lines:** `docs/Guide.md` (Remove Shadow Studio); `Sources/WireShadows/MigrationCoordinator.swift:240`
- **Evidence:**
  - Traced: the import folder.
  - Executed (Support, synthetic folders): the Terminal backup folder.
- **Reproduction:** Follow the removal steps after a Terminal backup.
- **Expected:** No private copy is left without a mention.
- **Actual:** Two kinds of folder remain.
- **Customer impact:** A customer believes that all private data is gone.
- **Root cause:** The steps covered only the usual folders.
- **Recommended correction:** Say to remove the whole `Shadowstudio` folder once its contents are saved. Name the backup folders.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, CISO and Support).
- **Correction commits:** e65422f
- **Files changed:** `docs/Guide.md`, `scripts/tests/test_documents.py`
- **Regression tests:** test_removal_names_every_private_leftover.
- **Verification method:** Require both in the removal section.
- **Fix group:** Documentation
- **Independent verifier:** Support and CISO
- **Round 3 result:** Checked at e4dfff0. The CISO and Support verified it. Executed: the document tests. Support also ran the backup commands, and the folder names match what they made. Traced: the hidden folder names match the code.
- **Final result:** Verified by running (Round 3, CISO and Support).
- **Note:** A neighbour of SS-016.

### SS-082 · P3 · The Guide's inspector shortcut row leaves out two rooms

- **Reviewers and original IDs:** Support. Alias: CX2-S3.
- **Severity:** P3, as raised in Round 2.
- **Category:** Documentation
- **Description:** The row lists Edit, Import and Wire. Voice and Stream use the same shortcut.
- **Files and lines:** `docs/Guide.md:139`
- **Evidence:**
  - Traced: read against the source.
- **Reproduction:** Read the shortcut table.
- **Expected:** Every room that has the shortcut.
- **Actual:** Voice and Stream are missing.
- **Customer impact:** Customers do not learn a shortcut they have.
- **Root cause:** The row was updated only for the rooms changed by SS-047.
- **Recommended correction:** Add both rooms.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, Support).
- **Correction commits:** e65422f
- **Files changed:** `docs/Guide.md`, `scripts/tests/test_documents.py`
- **Regression tests:** test_inspector_shortcut_lists_every_room_that_has_one.
- **Verification method:** Compare the row with the shortcuts in the source.
- **Fix group:** Documentation
- **Independent verifier:** Support
- **Round 3 result:** Checked at e4dfff0. Support verified it. Executed: the Guide test. Traced: the row matches the shortcuts in all five rooms.
- **Final result:** Verified by running (Round 3, Support).

### SS-083 · P3 · A missing blank line puts subtitle times into a caption

- **Reviewers and original IDs:** Support. Alias: CX2-S4.
- **Severity:** P3, as raised in Round 2.
- **Category:** Import of subtitles
- **Description:** When a cue follows without a blank line, its number, times and words become text in the caption before it. No warning appears.
- **Files and lines:** `Sources/ClipShadows/SubtitleFile.swift`
- **Evidence:**
  - Executed (Support): the merged parser and the old one both do this.
- **Reproduction:** Import a subtitle file with two cues and no blank line between them.
- **Expected:** Two cues, or a refusal that names the place.
- **Actual:** One caption that shows times as words.
- **Customer impact:** Wrong text appears in a film unless the customer notices.
- **Root cause:** A cue ended only at a blank line.
- **Recommended correction:** Treat a time line as the start of a new cue, or refuse the file and name the block.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 3, QA and Support).
- **Correction commits:** d8c3072
- **Files changed:** `Sources/ClipShadows/SubtitleFile.swift`, `Tests/ClipShadowsTests/SubtitleTests.swift`
- **Regression tests:** aMissingEmptyLineStillStartsANewCue.
- **Verification method:** Import two cues without a blank line.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Support and QA
- **Round 3 result:** Checked at e4dfff0. QA and Support verified it. Executed: 17 and 27 of the reviewers' own subtitle files. A missing empty line now starts a new caption.
- **Final result:** Verified by running (Round 3, QA and Support).
- **Note:** Older than the SS-018 correction.

### SS-084 · P3 · The packaged Import engine names private folders on the build Mac

- **Reviewers and original IDs:** Coordinator; found by the build engineer.
- **Severity:** P3, as raised in Round 2.
- **Category:** Privacy
- **Description:** The engine's packed Python build settings held the path of the builder's home folder. That path includes the account name. The browser helper's `.links` file held the path of a private build folder.
- **Files and lines:** Inside the app: the engine's packed Python code, and `.links` in the engine's browser folder. Source: `Engine/packaging/engine.spec`; `Engine/environment.py`; `scripts/build.sh`
- **Evidence:**
  - Measured (build engineer): both are in the released build 24 and in the test build.
  - Measured (build engineer): the app program's debug map also named source files, 981 lines in build 24.
- **Reproduction:** Unpack the engine's Python code and read its build settings.
- **Expected:** The app names no private folder of the builder.
- **Actual:** It names two.
- **Customer impact:** Anyone with the app can read the builder's account name. No customer data is involved.
- **Root cause:** Packaging copied files that record where they were made. Compression hid one of them from a plain text search.
- **Recommended correction:** Leave out or rewrite both files. Make the bundle check search every shipped file, including packed code.
- **The fix must not:** Do not write the path or the name in any report.
- **Correction status:** Test build: Verified by running (Round 3, CISO and CTO). Release build: Verified by running (Round 4, CTO).
- **Correction commits:** d724690
- **Files changed:** `Engine/environment.py`, `Engine/packaging/engine.spec`, `README.md`, `scripts/build.sh`, `scripts/bundle.py`, `scripts/verify-engine.py`, `scripts/tests/test_bundle.py`
- **Regression tests:** test_a_path_from_the_builders_mac_fails, test_a_builders_path_inside_compressed_code_fails, test_other_paths_are_not_mistaken_for_the_builders, test_only_a_test_builds_own_program_may_name_its_source.
- **Verification method:** Run the new path check on the packaged app, on the Mac that built it.
- **Fix group:** Build and packaging
- **Independent verifier:** CTO and CISO
- **Round 3 result:** Checked at e4dfff0. The CISO verified it for the test build. Executed: the bundle check, and the CISO's own search of 1,720 files and 2,584 packed streams. The builder's home folder appears nowhere. Build folders appear only in the debug program, and the check reports them. The CTO also searched the app, and the check found every path that the CTO planted. Neither had a release build. The build engineer has made one since and reports no private path in it. No reviewer has checked that.
- **Round 4 result:** Checked at 0ac90d2. The CTO verified the release build. Executed: the bundle check on the release program inside a copy of the packaged app, stripped and signed ad hoc. Measured: the CTO's own scan of 4,225 items found no path of this Mac. No app has a real signature yet (O-9).
- **Final result:** Test build: Verified by running (Round 3, CISO and CTO). Release build: Verified by running (Round 4, CTO).
- **Note:** Build 24 is already released, so it keeps this fault. Records check: in the local test build, `.links` names a build folder on another drive, not the home folder.

### SS-085 · P2 · A test run could replace the installed app's Wire settings

- **Reviewers and original IDs:** Coordinator. No reviewer has examined it.
- **Severity:** P2. The coordinator set it. No reviewer rated it before the final review. The Chief confirmed P2 in the final review. A test run did replace the owner's settings. Customers were not affected.
- **Category:** Data integrity
- **Description:** **The review itself introduced this.** A test added for SS-006 on 22 December 2026 (96f84af) opened Wire without naming a private folder. macOS keeps preferences for each user, even when a run has a private home folder. The test opened a new library and saved that library's settings over those of the installed app. The same test also wrote a key named `appearance`, in lowercase, with the value `system`, into the installed app's settings.
- **Files and lines:** `Sources/WireShadows/Paths.swift` (`bundleId`); `Tests/ShadowstudioTests/RoomAppearanceTests.swift`
- **Evidence:**
  - Executed (Wire engineer): the new test gave 11 issues on the old behaviour and passes now. The run logs agree.
  - Traced (records check): `SettingsStore.open` uses saved Wire settings only when a library exists and has the same library ID. The code of build 24 does the same.
  - Reported by the coordinator: this Mac has no Wire library, and the earlier values cannot be recovered. The records officer did not look at the installed app's settings.
  - Executed (Edit engineer): with the four old test files put back, the guard test named exactly those four. RoomAppearanceTests also passed alone, and the installed app's settings file kept its time.
  - Measured (complete check of 96ec9c0): the installed app's own settings file did not change during the run.
- **Reproduction:** On code from before bd4e592, run the Wire case of RoomAppearanceTests without naming a Wire folder. Do not do this on a Mac whose settings matter.
- **Expected:** A test never touches the installed app's settings.
- **Actual:** It saved its own settings over them.
- **Customer impact:** Customers do not run these tests. On this Mac, the earlier Wire settings of the installed app are gone and cannot be recovered. The Light or Dark choice of Voice may have been reset as well. Nobody has been able to check that without reading the owner's settings, and the old values cannot be recovered. The installed app ignores saved Wire settings when no library exists, which is the case on this Mac.
- **Root cause:** Wire took the installed app's name for its settings whenever a run named no Wire folder.
- **Recommended correction:** Let only the shipped app use its own settings. Give every test a private folder, and remove what it leaves.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, CTO, Principal Engineer, CISO, QA and Reliability).
- **Correction commits:** bd4e592 (app side); 0d230bb (test side, merged as 96ec9c0)
- **Files changed:** App side: `Sources/WireShadows/Paths.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`. Test side: `Package.swift`, `Tests/ClipShadowsTests/ExportHistoryTests.swift`, `Tests/ClipShadowsTests/InterfaceTests.swift`, `Tests/ClipShadowsTests/PlaybackDeliveryTests.swift`, `Tests/ClipShadowsTests/WorkflowTests.swift`, `Tests/ShadowstudioTests/PackageOpenTests.swift`, `Tests/ShadowstudioTests/RoomAppearanceTests.swift`, `Tests/ShadowstudioTests/ShellTests.swift`, `Tests/ShadowstudioTests/TestRoomsTests.swift`, `Tests/ShadowstudioTests/WorkspaceHandoffTests.swift`, `Tests/StreamShadowsTests/FaultSoakTests.swift`, `Tests/StreamShadowsTests/StudioExperienceTests.swift`, `Tests/StreamShadowsTests/TestStorage.swift`, `Tests/StudioKitTests/TestCleanupTests.swift`, `Tests/StudioTestSupport/StudioTestSpace.swift`, `Tests/VoiceShadowsTests/CycleTwoFixTests.swift`, `Tests/VoiceShadowsTests/DraftAutosaveTests.swift`, `Tests/VoiceShadowsTests/EngineIntegrationTests.swift`, `Tests/VoiceShadowsTests/EngineWorkerTests.swift`, `Tests/VoiceShadowsTests/OpeningNewsTests.swift`, `Tests/VoiceShadowsTests/PortabilityTests.swift`, `Tests/VoiceShadowsTests/SnapshotTests.swift`, `Tests/VoiceShadowsTests/StudioInteractionTests.swift`, `Tests/WireShadowsTests/WireAppearanceTests.swift`, `Tests/WireShadowsTests/WireContrastTests.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`.
- **Regression tests:** App side: onlyTheShippedAppOpensItsOwnSettings. Test side: everyTestUsesTheSharedFolderAndSuites, theCheckFindsWhatUsedToBeLeftBehind, aSuiteKeepsItsFileInTheTestFolder, onlyFoldersOfStoppedTestsAreRemoved and onlyTestPreferencesMayBeRemoved in TestCleanupTests, and noTestReachesTheInstalledAppsLibrariesOrSettings in TestRoomsTests.
- **Verification method:** Run the shell tests without a Wire folder, and require that no settings appear under the shipped name.
- **Fix group:** Wire
- **Independent verifier:** CTO, Principal Engineer, CISO, QA and Reliability
- **Round 4 result:** Checked at 0ac90d2. Five reviewers verified it. Executed: the scan of the test files on altered and planted files (CTO, QA); the clean-up with live, dead and odd names (Principal Engineer); a killed test process, whose folder the next one removed (Reliability); the tests of the app-side rule (Principal Engineer, CISO). The owner's settings stayed the same in these runs. The scan still misses unusual forms (O-52). `AGENTS.md` does not say that macOS keeps settings for each account (O-53).
- **Final result:** Verified by running (Round 4, CTO, Principal Engineer, CISO, QA and Reliability).
- **Note:** Records check, traced: until 440cec7 (SS-007), Wire saved its appearance under the same key that Voice reads. The test ran before that change was merged. That is why the choice made in Voice may have been reset. After both corrections, each run of the packaged probe still leaves two new settings files with test names in the owner's Preferences folder. That is SS-105.

### SS-086 · P3 · After an incomplete erase, Import turns off the command it recommends

- **Reviewers and original IDs:** Support. Alias: CX3-S1.
- **Severity:** P3, as raised in Round 3.
- **Category:** Recovery
- **Description:** Erase Removed Items deletes the items before the clean-up that can fail. The message then says to choose the command again. The list is empty by then, so the command is off.
- **Files and lines:** `Sources/VideoShadowsUI/Commands.swift:108-109`; `Sources/VideoShadowsUI/AppModel.swift:746`; `Engine/videoshadows/storage.py:79-87`
- **Evidence:**
  - Executed (Support, engine): the items were deleted, the message asked for a second erase, and the list was empty. A second erase in the engine worked.
  - Traced (Support, app): the only command is off when nothing is left to remove.
- **Reproduction:** Remove one item. Hold the library open from a second connection. Choose Erase Removed Items.
- **Expected:** The command stays on until an erase finishes.
- **Actual:** The command is off.
- **Customer impact:** The customer is told that private traces may remain and cannot finish the job. Removing another item first is a way round.
- **Root cause:** The command needed removed items, but the first step had already deleted them.
- **Recommended correction:** Keep the command on after an incomplete erase, also after a restart.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, UX, Reliability, Accessibility and Support).
- **Correction commits:** e37e783 (merged in f9703a8)
- **Files changed:** `Engine/tests/test_erase.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression tests:** New cases in Engine/tests/test_erase.py; anUnfinishedEraseCanBeFinishedLater.
- **Verification method:** Fail the second half of an erase. Require the command to be on and the retry to succeed.
- **Fix group:** Import
- **Independent verifier:** UX, Reliability, Accessibility and Support
- **Round 4 result:** Checked at 0ac90d2. Four reviewers verified it. Executed (Reliability): nine simulated failures and eight forced stops. The command stayed available after a relaunch, and a finished erase left no trace. Executed (UX, Accessibility, Support): anUnfinishedEraseCanBeFinishedLater, and the messages. No disk was really filled.
- **Final result:** Verified by running (Round 4, UX, Reliability, Accessibility and Support).
- **Note:** Older than the review. It affects the messages checked under SS-040.

### SS-087 · P3 · Wire's "Library unavailable" page does not lead to the instructions it names

- **Reviewers and original IDs:** Support. Alias: CX3-S2.
- **Severity:** P3, as raised in Round 3.
- **Category:** Recovery
- **Description:** The page tells the customer to review the recovery instructions, but it offers only Quit. Wire's Settings is empty in this state, so its Backup Instructions button is out of reach.
- **Files and lines:** `Sources/WireShadows/LaunchView.swift` (`session.blocked`); `Sources/WireShadows/App.swift:108-115`
- **Evidence:**
  - Traced (Support): the page and the settings were read.
- **Reproduction:** Give Wire's library folder the wrong permissions, then open Wire.
- **Expected:** A button that opens the instructions.
- **Actual:** Only Quit.
- **Customer impact:** The one route left is Help, Wire Help, Backups, Application backup.
- **Root cause:** The page names the instructions but has no control for them.
- **Recommended correction:** Put the existing Backup Instructions button on the page.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, UX, Accessibility and Support), with the button name checked by reading.
- **Correction commits:** 8d9c331
- **Files changed:** `Sources/WireShadows/BackupView.swift`, `Sources/WireShadows/LaunchView.swift`, `Sources/WireShadows/SettingsView.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`
- **Regression tests:** theUnavailableLibraryPageOpensTheInstructions.
- **Verification method:** Show a blocked library and require the button.
- **Fix group:** Wire
- **Independent verifier:** UX, Accessibility and Support
- **Round 4 result:** Checked at 0ac90d2. UX, Accessibility and Support verified it. Executed: Return opens the instructions, and the page for a newer library does not offer them. UX photographed both pages, light and dark.
- **Final result:** Verified by running (Round 4, UX, Accessibility and Support), with the button name checked by reading.
- **Note:** Older than the review. A library from a newer version has its own clear page.

### SS-088 · P3 · An address typed without https:// can keep its path in Import's report

- **Reviewers and original IDs:** Support. Alias: CX3-S3. The CISO found the same case and reopened SS-023 for it.
- **Severity:** P3, as raised in Round 3.
- **Category:** Diagnostic privacy
- **Description:** Import refuses an address with a name or password in it. The refusal drops the `https://` that Import had added, so the report no longer recognises an address and keeps its path.
- **Files and lines:** `Engine/videoshadows/bridge.py:181`; `Engine/videoshadows/runtime.py` (`redact_address`)
- **Evidence:**
  - Executed (Support and the CISO, engine): the report keeps the site and path. The name, password and query are removed.
  - Traced (both, app): the refusal is logged, and that log goes into the report.
- **Reproduction:** In Import, inspect a made-up address with a name and password, typed without `https://`. Save a report.
- **Expected:** Only the site name stays, as Settings promises.
- **Actual:** The site and path stay.
- **Customer impact:** Small. It needs an address with a name or password and no scheme. The report is shown before it is saved.
- **Root cause:** `redact_address` removes the scheme that the report filter looks for.
- **Recommended correction:** Keep `https://` in the refusal message.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, CISO, Performance and Support). Counted under SS-023.
- **Correction commits:** 1ffc02b (merged in f9703a8)
- **Files changed:** `Engine/tests/test_report.py`, `Engine/videoshadows/runtime.py`, `Tests/VideoShadowsUITests/ImportPrivacyTests.swift`
- **Regression tests:** test_a_typed_address_keeps_only_its_host_in_the_report, aTypedAddressIsNotInTheReport, and two more in Engine/tests/test_report.py.
- **Verification method:** Inspect such an address and export the report.
- **Fix group:** Import
- **Independent verifier:** CISO, Performance and Support
- **Round 4 result:** Checked at 0ac90d2. The CISO, Performance and Support verified it. Executed (Support): 18 typed forms went through the app's message and the report, and none kept a path, a name, a password or a key.
- **Final result:** Verified by running (Round 4, CISO, Performance and Support).
- **Note:** This is the same fault as the Round 3 part of SS-023, reported twice. Both numbers stay. The totals count the fault once, under SS-023, and leave this entry out.

### SS-089 · P3 · One link with a name and password hides the rest of a page in Import

- **Reviewers and original IDs:** CISO. Alias: SEC3-S1.
- **Severity:** P3, as raised in Round 3.
- **Category:** Reliability
- **Description:** When a page lists a link that contains a name and password, Import stops reading the page. Later media is not found.
- **Files and lines:** `Engine/videoshadows/discovery.py` (`Discovery.add` and the media loop in `_browser`)
- **Evidence:**
  - Executed (CISO, real browser): a page with one such link and one ordinary link gave no result.
- **Reproduction:** Inspect a page whose first media link holds a name and password and whose second does not.
- **Expected:** That link is skipped, with a reason. The others are kept.
- **Actual:** Nothing is found. The message blames the page's own address, which has no name or password.
- **Customer impact:** Media that Import could download looks missing.
- **Root cause:** The error from one link leaves the loop for the whole page.
- **Recommended correction:** Catch the error for each link.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, CISO and Performance).
- **Correction commits:** 5506ecb (merged in f9703a8)
- **Files changed:** `Engine/tests/test_discovery.py`, `Engine/videoshadows/discovery.py`
- **Regression tests:** test_a_link_with_a_password_does_not_hide_the_others, test_a_refused_playlist_entry_does_not_hide_the_others.
- **Verification method:** Put the bad link first and require the second.
- **Fix group:** Import
- **Independent verifier:** CISO and Performance
- **Round 4 result:** Checked at 0ac90d2. The CISO and Performance verified it. Executed (CISO): in the real hidden browser the good link was always found, with one message for each site and no password. Measured (Performance): 20,000 refused links took 0.06 s for one site and 0.34 s for different sites.
- **Final result:** Verified by running (Round 4, CISO and Performance).
- **Note:** Older than the review.

### SS-090 · P3 · Import never says that a library with damaged pages is damaged

- **Reviewers and original IDs:** Reliability. Alias: SRE-S7.
- **Severity:** P3, as raised in Round 3.
- **Category:** Failure reporting
- **Description:** A library with damage past its header still opens. A backup is then refused with "Try again", and an erase shows raw database text. Nothing says that the library itself is damaged.
- **Files and lines:** `Engine/videoshadows/storage.py` (`backup`, `erase_removed`)
- **Evidence:**
  - Executed (Reliability, engine process): 40 KB was overwritten at 25%, 50% and 75% of a closed library. The library opened, and its list and search worked.
- **Reproduction:** Damage a closed test library past its header. Open it, choose Back Up Library, then Erase Removed Items.
- **Expected:** Studio says that the library is damaged and points to Restore Backup.
- **Actual:** The backup says to try again, which cannot help. The erase shows "database disk image is malformed".
- **Customer impact:** The customer has no current backup and does not know why. It needs disk damage, which is rare. No damaged backup is saved.
- **Root cause:** Damage was recognised only while the library was being opened.
- **Recommended correction:** Use the existing damaged-library message whenever the database reports damage, and offer Restore Backup.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, Reliability).
- **Correction commits:** eeed9f0 (merged in f9703a8)
- **Files changed:** `Engine/tests/test_damage.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/cli.py`, `Engine/videoshadows/engine.py`, `Engine/videoshadows/media_tools.py`, `Engine/videoshadows/recovery.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Tests/VideoShadowsUITests/LibraryRestoreTests.swift`
- **Regression tests:** Engine/tests/test_damage.py (11); damageFoundLaterIsNamedAndCanBeRepaired.
- **Verification method:** Damage a library past its header. Require the damaged-library message in a backup and an erase.
- **Fix group:** Import
- **Independent verifier:** Reliability
- **Round 4 result:** Checked at 0ac90d2. Reliability verified it. Executed: 40 KB were overwritten in eight throwaway libraries. All eight named the damage at the first action. A restore brought all 15 items back, and the damaged file was kept unchanged. The correction made one message silent. That is SS-118.
- **Final result:** Verified by running (Round 4, Reliability).
- **Note:** Not a regression. At 41acb81 the same backup was reported as saved. SS-068 covers the opposite fault: a good backup called damaged.

### SS-091 · P3 · Voice's sample script says an old product name

- **Reviewers and original IDs:** UX. Alias: UX-S12.
- **Severity:** P3, as raised in Round 3.
- **Category:** Wording
- **Description:** Use Sample in Create Speech inserts a sentence that says "VoiceShadows".
- **Files and lines:** `Sources/VoiceShadows/Models.swift:66`
- **Evidence:**
  - Executed (UX): the button was pressed in a test window, and the result was photographed.
- **Reproduction:** In Voice, open Create Speech and press Use Sample.
- **Expected:** "Shadow Studio", or no product name.
- **Actual:** The old name is shown, and would be spoken in the clip.
- **Customer impact:** It may be the first sentence that a new customer hears from the product.
- **Root cause:** The name scan read one line at a time, so it skipped text blocks.
- **Recommended correction:** Reword the sentence, and make the scan read text blocks.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, UX).
- **Correction commits:** 27d870d
- **Files changed:** `Resources/SKILL.md`, `Sources/VoiceShadows/Models.swift`, `Sources/WireShadows/Engine.swift`, `Tests/VideoShadowsUITests/ProductNameTests.swift`
- **Regression tests:** ProductNameTests, including theAgentSkillUsesCurrentNames.
- **Verification method:** Scan text blocks in every room for the old names.
- **Fix group:** Voice
- **Independent verifier:** UX
- **Round 4 result:** Checked at 0ac90d2. UX verified it. Executed: the name scan, which now reads text over several lines. UX's own search found no other old name used as the product's name.
- **Final result:** Verified by running (Round 4, UX).
- **Note:** UX says that it belongs with SS-048. It was there in Round 1.

### SS-092 · P3 · Wire's Reading settings state the wrong default

- **Reviewers and original IDs:** UX. Alias: UX-S13.
- **Severity:** P3, as raised in Round 3.
- **Category:** Wording
- **Description:** With a new library, "Mark stories read when selected" is on. The sentence below it says "Marking is manual by default."
- **Files and lines:** `Sources/WireShadows/SettingsView.swift:141`; `Sources/WireShadows/SettingsStore.swift:245`
- **Evidence:**
  - Seen by UX in the settings page. Traced: the default is on for new libraries.
- **Reproduction:** Start Wire with a new library. Open Settings, Reading.
- **Expected:** The sentence matches the switch.
- **Actual:** It says the opposite.
- **Customer impact:** Stories lose their unread mark after a short selection, while the app says that this does not happen by default.
- **Root cause:** The sentence was not updated with the default.
- **Recommended correction:** Remove the first sentence and say what the switch does.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, UX and Product).
- **Correction commits:** 4961156
- **Files changed:** `Sources/WireShadows/SettingsView.swift`, `Tests/WireShadowsTests/WireAppearanceTests.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`
- **Regression tests:** theMarkingNoteMatchesTheDefault.
- **Verification method:** Compare the sentence with the default for a new library.
- **Fix group:** Wire
- **Independent verifier:** UX and Product
- **Round 4 result:** Checked at 0ac90d2. UX and Product verified it. Executed: theMarkingNoteMatchesTheDefault. Nobody photographed the sentence.
- **Final result:** Verified by running (Round 4, UX and Product).
- **Note:** Older than the review. The engineer changed words only. The last sentence, about the Unread filter, was wrong too.

### SS-093 · P2 · Pause Queue in Import does not stay paused

- **Reviewers and original IDs:** Product. Alias: CPO-S9.
- **Severity:** P2, as raised in Round 3.
- **Category:** Broken feature
- **Description:** With the default setting, Pause Queue cancels the current download. A timer then starts the next one within seconds. The background queue also ignores the pause.
- **Files and lines:** `Sources/VideoShadowsUI/AppModel.swift:225-230, 348-352, 711-718`; `Engine/videoshadows/background.py` (`_run`)
- **Evidence:**
  - Executed (Product, real Import model and engine, with a slow local server): with the setting on, the second item was downloading 1.9 seconds after the pause. With it off, the queue was still paused after 20 seconds.
  - Executed (Product, on a throwaway library with stand-in downloads): the background queue started items left by a pause. The real background task was not installed.
- **Reproduction:** Queue three downloads with "Start due items automatically" on. Press Pause Queue during the first.
- **Expected:** Nothing starts until the customer resumes.
- **Actual:** The next item starts.
- **Customer impact:** Someone who pauses to save data loses the current item, and the next one starts. Turning off "Start due items automatically", and the background queue if it is on, is a way round.
- **Root cause:** Nothing records that the customer paused.
- **Recommended correction:** Remember the pause until the customer resumes. Make the background queue respect it. Say in Settings and in the privacy document that the background queue also starts waiting items.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, Principal Engineer, QA, Performance, Reliability, Accessibility and Product).
- **Correction commits:** bf025b1, bd86835 (merged in f9703a8)
- **Files changed:** `Engine/tests/test_queue.py`, `Engine/videoshadows/background.py`, `Engine/videoshadows/bridge.py`, `Engine/videoshadows/cli.py`, `Engine/videoshadows/engine.py`, `Engine/videoshadows/storage.py`, `Resources/PRIVACY.md`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/Commands.swift`, `Sources/VideoShadowsUI/Components.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Sources/VideoShadowsUI/JobTables.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Tests/VideoShadowsUITests/QueuePauseTests.swift`, `scripts/tests/test_documents.py`, `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`
- **Regression tests:** Engine/tests/test_queue.py (10); QueuePauseTests (5).
- **Verification method:** Pause with two items waiting. Run the timer and one background pass. Nothing may start.
- **Fix group:** Import
- **Independent verifier:** Principal Engineer, QA, Performance, Reliability, Accessibility and Product
- **Round 4 result:** Checked at 0ac90d2. Six reviewers verified it. Executed: the five app tests with the real engine, also with Thread Sanitizer. QA ran pause, add, a scheduled item that comes due, a killed engine, a relaunch, a chosen item and resume. Reliability killed the engine 0 to 300 ms after Pause. Measured (Performance): the pause adds no polling to the app's engine. Nobody used the installed background task. A quick resume could still cancel a background download. That is SS-117.
- **Final result:** Verified by running (Round 4, Principal Engineer, QA, Performance, Reliability, Accessibility and Product).
- **Note:** Older than the review. The privacy document says only that the queue "runs scheduled downloads" while the app is closed. That is incomplete and belongs here.

### SS-094 · P3 · Wire sends customers to VideoBot, not to Import

- **Reviewers and original IDs:** Product. Alias: CPO-S10.
- **Severity:** P3, as raised in Round 3.
- **Category:** Wording
- **Description:** Wire's guide and every exported `research.json` tell the customer to paste links into VideoBot. The guide also links to that project.
- **Files and lines:** `Resources/RESEARCH_LIBRARY.md:39, 50`; `Sources/WireShadows/LibraryStore.swift:227`
- **Evidence:**
  - Traced (Product): the guide and the export text were read.
- **Reproduction:** Open "Editorial workflow" from Wire's guide, or export research.
- **Expected:** Import in Shadow Studio.
- **Actual:** VideoBot.
- **Customer impact:** The customer is sent to another app for a job that Studio does.
- **Root cause:** The name scan did not know this name and read only Swift files.
- **Recommended correction:** Name Import in both texts. Keep the stored `videobot` field, because other tools may read it.
- **The fix must not:** Do not rename the `videobot` field.
- **Correction status:** Verified by running (Round 4, Product and Support).
- **Correction commits:** d32ed33
- **Files changed:** `Resources/RESEARCH_LIBRARY.md`, `Sources/WireShadows/LibraryStore.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`
- **Regression tests:** wireSendsPeopleToImport.
- **Verification method:** Check Wire's guides and a real export for the name.
- **Fix group:** Wire
- **Independent verifier:** Product and Support
- **Round 4 result:** Checked at 0ac90d2. Product and Support verified it. Executed: wireSendsPeopleToImport. The packaged guides and an export name Import.
- **Final result:** Verified by running (Round 4, Product and Support).
- **Note:** Older than the review. Related to SS-048.

### SS-095 · P3 · A hostile feed can keep Wire busy for over a minute

- **Reviewers and original IDs:** Principal Engineer. Alias: PSE-S7.
- **Severity:** P3, as raised in Round 3.
- **Category:** Performance under attack
- **Description:** The feed reader copies its whole list of prefixes for each element that declares one. A feed made for the purpose makes that very slow.
- **Files and lines:** `Sources/WireShadows/RSSClient.swift` (`namespaces` in `didStartElement`)
- **Evidence:**
  - Measured (Principal Engineer): a feed under the 4 MB limit, with 100,000 prefixes and 99,000 small elements, took 95 seconds of processor time. The reader at 41acb81 took 7. With 20 prefixes, 90,000 elements took 0.15 seconds.
- **Reproduction:** Read a feed with 100,000 prefixes on its root and 99,000 elements that each declare one more.
- **Expected:** The feed is refused or read quickly.
- **Actual:** It takes over a minute, on every refresh.
- **Customer impact:** Only a feed made for this purpose. The refresh of that desk stays busy.
- **Root cause:** The list is copied for every element that declares a prefix.
- **Recommended correction:** Refuse a feed that declares more than about 100 prefixes.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, Principal Engineer and Performance).
- **Correction commits:** bbad59e
- **Files changed:** `Sources/WireShadows/RSSClient.swift`, `Tests/WireShadowsTests/WireFeedTests.swift`
- **Regression tests:** aFeedMadeOfPrefixesIsRefused.
- **Verification method:** Read a feed at the limit and one over it.
- **Fix group:** Wire
- **Independent verifier:** Principal Engineer and Performance
- **Round 4 result:** Checked at 0ac90d2. The Principal Engineer and Performance verified it. Measured: the hostile feed of Round 3 is refused after about 2 seconds of processor time. The worst feed inside the limit takes 0.2 to 0.4 s.
- **Final result:** Verified by running (Round 4, Principal Engineer and Performance).
- **Note:** Caused by the SS-069 correction. The engineer set the limit at 256 prefixes in force at once, not about 100.

### SS-096 · P3 · Voice does not speak that voice files are missing

- **Reviewers and original IDs:** Accessibility. Alias: A11Y-S8.
- **Severity:** P3, as raised in Round 3.
- **Category:** Accessibility
- **Description:** When the library opens with missing voice files, the message is shown but not spoken.
- **Files and lines:** `Sources/VoiceShadows/WorkspaceStore.swift:218`
- **Evidence:**
  - Executed (Accessibility): the message was shown, and nothing was spoken.
- **Reproduction:** Remove one voice file from the library's references folder. Open Voice.
- **Expected:** The message is shown and spoken once, as in Edit.
- **Actual:** It is only shown.
- **Customer impact:** A blind customer can start work without knowing that a voice is missing. VoiceOver can still reach the text, and nothing is lost.
- **Root cause:** Opening the library set the banner without an announcement.
- **Recommended correction:** Announce the message once when Voice appears.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, Accessibility).
- **Correction commits:** 6b6cac3
- **Files changed:** `Sources/VoiceShadows/DraftAutosave.swift`, `Sources/VoiceShadows/StudioLifecycle.swift`, `Sources/VoiceShadows/StudioSession.swift`, `Sources/VoiceShadows/StudioSettings.swift`, `Sources/VoiceShadows/VoiceEditor.swift`, `Sources/VoiceShadows/VoiceShadowsApp.swift`, `Sources/VoiceShadows/WorkspaceStore.swift`, `Tests/VoiceShadowsTests/OpeningNewsTests.swift`
- **Regression tests:** OpeningNewsTests (5), including theRoomSpeaksItsNewsOnce and aRestoredDraftKeepsTheMissingFilesMessage.
- **Verification method:** Open a library with a missing voice file and count the announcements.
- **Fix group:** Voice
- **Independent verifier:** Accessibility
- **Round 4 result:** Checked at 0ac90d2. Accessibility verified it. Executed, in the real Voice room with a missing voice file: the message is spoken once, and not again on return. Nobody listened with VoiceOver.
- **Final result:** Verified by running (Round 4, Accessibility).
- **Note:** Older than the review. Related to SS-010.

### SS-097 · P4 · The selected-row test never draws a coloured selection

- **Reviewers and original IDs:** Accessibility. Alias: A11Y-S9.
- **Severity:** P4, as raised in Round 3.
- **Category:** Test gap
- **Description:** The test measures the grey selection of an inactive list. Text that is unreadable on the coloured selection would pass.
- **Files and lines:** `Tests/StudioKitTests/ReadableTextTests.swift:139`
- **Evidence:**
  - Executed (Accessibility): with the row text forced to the dark ink, the test still passed.
- **Reproduction:** Make `rowDetail()` always use the dark ink. Run the test.
- **Expected:** The test fails.
- **Actual:** It passes.
- **Customer impact:** None today. The product draws these rows correctly.
- **Root cause:** A test is not the active app, so macOS drew the grey selection.
- **Recommended correction:** Draw the coloured selection, and check that it is there before measuring.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, CTO and Accessibility).
- **Correction commits:** 2dbc918
- **Files changed:** `Tests/StudioKitTests/ReadableTextTests.swift`
- **Regression tests:** rowDetailsReadWhenSelected, fixedInkIsTooFaintOnTheSelection.
- **Verification method:** Force the dark ink and require a failure.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** CTO and Accessibility
- **Round 4 result:** Checked at 0ac90d2. The CTO and Accessibility verified it. Executed: the test now requires a coloured selection, and a second test shows that fixed dark ink fails there.
- **Final result:** Verified by running (Round 4, CTO and Accessibility).
- **Note:** Accessibility took no points. The shell engineer corrected it.

### SS-098 · P3 · Two bundle path tests fail on GitHub's runner

- **Reviewers and original IDs:** No reviewer. GitHub's first run on this branch found it.
- **Severity:** P3. The coordinator set it. The Chief confirmed P3 in the final review.
- **Category:** Testing
- **Description:** Two tests of the bundle's path search fail on GitHub only. There, the search leaves out the runner's shared home folder. The tests did not expect that.
- **Files and lines:** `scripts/bundle.py`; `scripts/tests/test_bundle.py`
- **Evidence:**
  - Executed (GitHub, 96ec9c0): the run failed after 1 minute 50 seconds, in the step "Verify the scripts, guides and signing rules". 2 of the 50 script tests failed.
- **Reproduction:** Run the script tests of 96ec9c0 on GitHub.
- **Expected:** The script tests pass on a person's Mac and on GitHub.
- **Actual:** Two of them fail on GitHub.
- **Customer impact:** None recorded. The fault is in two tests.
- **Root cause:** `scripts/bundle.py` leaves out the runner's shared home folder when `GITHUB_ACTIONS` is true (d724690, the correction of SS-084). The tests did not expect that.
- **Recommended correction:** None was recorded before the correction. The two tests now clear that variable, and a new test covers GitHub's runner.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (Round 4, CTO).
- **Correction commits:** 22352c6
- **Files changed:** `scripts/tests/test_bundle.py`
- **Regression tests:** test_a_hosted_runner_leaves_out_only_its_shared_home_and_says_so.
- **Verification method:** Run the script tests with and without `GITHUB_ACTIONS=true`.
- **Fix group:** Build and packaging
- **Independent verifier:** CTO, by reading. The Chief, from the log of GitHub's run
- **Round 4 result:** Checked at 0ac90d2. The CTO's word is "verified". The CTO read the correction and the logs of passing runs, so this register says "checked by reading". The logs show that all 72 script tests of that version passed with and without GitHub's variable, and that the step passed on GitHub at 5fb5ffe.
- **Final decision:** The Chief ruled that this is no longer checked by reading only. Executed (GitHub, da980fc): all 74 script tests passed. The Chief read the log and did not run them herself.
- **Final result:** Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (Round 4, CTO).
- **Note:** By the coordinator's record, 51 script tests pass with and without `GITHUB_ACTIONS=true`. The step that failed passed on GitHub at 22352c6. No reviewer has checked the correction.

### SS-099 · P2 · A Capture test does not compile in release mode, so GitHub's checks fail

- **Reviewers and original IDs:** No reviewer. GitHub's run on 22352c6 found it.
- **Severity:** P2. It comes from the coordinator's record. The Chief confirmed P2 in the final review. It stopped GitHub's checks.
- **Category:** Testing
- **Description:** A Capture test that this review added (f4ed5a1) calls a helper that exists only in debug builds. The tests therefore do not compile in release mode, and GitHub's checks fail on this branch.
- **Files and lines:** `Tests/SnapShadowsTests/AccessTests.swift:83`
- **Evidence:**
  - Executed (GitHub, 22352c6): the run failed after 15 minutes, in the step "Verify application and core workflows". The step that builds the app bundle did not run.
- **Reproduction:** Build the tests in release mode.
- **Expected:** The tests compile in debug mode and in release mode.
- **Actual:** They do not compile in release mode.
- **Customer impact:** None for customers of the shipped app. GitHub's checks cannot pass on this branch.
- **Root cause:** The test needs a helper that release builds leave out.
- **Recommended correction:** None was recorded before the correction. **What changed:** The test saves its picture through the real coordinator and store, with stand-ins that other tests already use. `AppDelegate` and `AppModel` accept a ready model and coordinator. The app starts them as before.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (isolation check; Round 4, QA and CTO).
- **Correction commits:** d9dc875
- **Files changed:** `Sources/SnapShadows/App/AppDelegate.swift`, `Sources/SnapShadows/App/AppModel.swift`, `Tests/SnapShadowsTests/AccessTests.swift`, `Tests/SnapShadowsTests/RecordingCoordinatorTests.swift`.
- **Regression tests:** The corrected test in AccessTests. GitHub and the board's complete check now build the tests in release mode.
- **Verification method:** Build all tests in release mode, with testing switched on.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA and CTO
- **Round 4 result:** Checked at 0ac90d2. QA and the CTO verified it. Executed (an isolation checker): all tests build in release mode, and the old test file still fails there. QA read that the release tests ran in the complete check and on GitHub at 5fb5ffe. The CTO found all nine test bundles from the release build.
- **Final result:** Verified by running (isolation check; Round 4, QA and CTO).
- **Note:** Reached on 22 December: on GitHub. The board's own local check never built the tests in release mode, so it could not find this. See `16-REGRESSION-REPORT.md`, section 13.

### SS-100 · P2 · A test or development copy uses the owner's real folders in every room

- **Reviewers and original IDs:** No reviewer. The isolation audit found it, and its skeptic confirmed it.
- **Severity:** P2. The audit's skeptic set it. The Chief confirmed P2 in the final review. Test copies could change real work in every room.
- **Category:** Test isolation
- **Description:** A test copy or a development copy of the app uses the owner's real folders in every room. No room checks who is asking.
- **Files and lines:** `Sources/ClipShadows/ProjectLocation.swift:20`; `Sources/WireShadows/Paths.swift:33-39`; `Sources/VoiceShadows/StudioLocations.swift:69-71`; `Sources/VideoShadowsUI/EngineLocator.swift:19-20`; `Sources/VideoShadows/VideoShadowsApp.swift:16`; `Sources/SnapShadows/Core/Storage/MediaStore.swift:97-101`; `Sources/StreamShadows/Services/LocalRecorder.swift:187-191`
- **Evidence:**
  - Traced (isolation audit, confirmed by its skeptic): the lines above were read.
- **Reproduction:** Read the code named above. Do not try it on a Mac with real data.
- **Expected:** A test or development copy uses folders of its own.
- **Actual:** It uses the owner's real folders.
- **Customer impact:** None for customers of the shipped app. On the owner's Mac, such a copy would work in the real libraries.
- **Root cause:** No room checks who is asking before it uses its folder.
- **Recommended correction:** None was recorded before the correction. **What changed:** One function in StudioKit names the folder: `Shadowstudio` for the exact shipped identifier, and `Shadowstudio Test` for every other copy. All rooms use it. A test copy also has its own downloads folder, ignores a library beside an older checkout, and does not install agent skills. Folders named by a variable still come first. An empty `VIDEOSHADOWS_HOME` now names no folder. That is the only change for the shipped app.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, Principal Engineer, CISO and Product).
- **Correction commits:** 9358ea8, 2800851, ccbb82a, 921b8c4
- **Files changed:** `Sources/ClipShadows/ProjectLocation.swift`, `Sources/SnapShadows/Core/Storage/MediaStore.swift`, `Sources/StreamShadows/Services/LocalRecorder.swift`, `Sources/StudioKit/StudioCopy.swift`, `Sources/VideoShadows/VideoShadowsApp.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/EngineLocator.swift`, `Sources/VoiceShadows/StudioLocations.swift`, `Sources/WireShadows/Paths.swift`, `Tests/ClipShadowsTests/LocationTests.swift`, `Tests/ShadowstudioTests/AppFolderTests.swift`, `Tests/StudioKitTests/StudioCopyTests.swift`, `Tests/VideoShadowsUITests/DownloadFolderTests.swift`, `Tests/VoiceShadowsTests/PortabilityTests.swift`, `Tests/VoiceShadowsTests/SetupScriptTests.swift`, `Sources/StreamShadows/Services/KeychainStore.swift`, `Sources/StreamShadows/ViewModels/StreamViewModel.swift`, `Tests/StreamShadowsTests/KeychainNameTests.swift`, `Engine/videoshadows/models.py`, `Sources/WireShadows/Engine.swift`, `Sources/WireShadows/SettingsView.swift`, `Sources/WireShadows/SkillInstaller.swift`, `Tests/WireShadowsTests/SkillInstallerTests.swift`.
- **Regression tests:** AppFolderTests, StudioCopyTests, DownloadFolderTests, SkillInstallerTests, KeychainNameTests.
- **Verification method:** Ask each room for its folder with the shipped identifier and with others.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Principal Engineer, CISO and Product
- **Round 4 result:** Checked at 0ac90d2. The Principal Engineer, the CISO and Product verified it. Executed: the folder, download, skill and key name tests. Traced: every folder, settings and Keychain name in the source follows one identifier. Product compared the old and new paths of every room: the shipped app keeps what it had. Nobody opened real data.
- **Final result:** Verified by running (Round 4, Principal Engineer, CISO and Product).
- **Note:** Reached on 22 December: no. The audit also found that tests opened the real Edit and Wire libraries (its findings studio-settings-2, studio-files-1 and studio-files-2). That was true at f9703a8. By the coordinator's record, 0d230bb closes it for tests, and this entry is what remains. None of Studio's own data folders exists on this account.

### SS-101 · P3 · A development run without an app bundle uses the older StreamShadows app's saved keys

- **Reviewers and original IDs:** No reviewer. The isolation audit found it, and its skeptic confirmed it.
- **Severity:** P3. The audit's skeptic set it. The Chief confirmed P3 in the final review.
- **Category:** Test isolation
- **Description:** A development run without an app bundle uses the real saved keys of the older StreamShadows app. Remove can delete them.
- **Files and lines:** `Sources/StreamShadows/Services/KeychainStore.swift:30-32`
- **Evidence:**
  - Traced (isolation audit, confirmed by its skeptic): the lines above were read.
- **Reproduction:** Read the code named above. Do not try it on a Mac with real data.
- **Expected:** A development run uses saved keys of its own.
- **Actual:** It uses the keys of the older app, and Remove can delete them.
- **Customer impact:** None for customers of the shipped app. On the owner's Mac, saved keys of the older app could be deleted.
- **Root cause:** Without an app bundle, Stream's key store takes the older app's name.
- **Recommended correction:** None was recorded before the correction. **What changed:** A program without an identifier has its own Keychain name. The shipped app keeps its names.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, CISO).
- **Correction commits:** 19167f8
- **Files changed:** `Sources/StreamShadows/Services/KeychainStore.swift`, `Tests/ShadowstudioTests/AppFolderTests.swift`, `Tests/StreamShadowsTests/KeychainNameTests.swift`.
- **Regression tests:** testNoCopyUsesTheOlderAppsSavedKeys and testTheShippedAppKeepsItsThreeKeychainNames, in KeychainNameTests.
- **Verification method:** Ask for the Keychain name without an identifier.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** CISO
- **Round 4 result:** Checked at 0ac90d2. The CISO verified it. Executed: the Keychain name tests. Nobody touched the Keychain.
- **Final result:** Verified by running (Round 4, CISO).
- **Note:** Reached on 22 December: no.

### SS-102 · P3 · The app built by the README's steps carries the installed app's identity

- **Reviewers and original IDs:** No reviewer. The isolation audit found it, and its skeptic confirmed it.
- **Severity:** P3. The audit's skeptic set it. The Chief confirmed P3 in the final review.
- **Category:** Test isolation
- **Description:** The README tells a developer to build the app with `scripts/build.sh`. Without `CONFIGURATION`, that app carries the installed app's identity. If someone opened it, it would use the real settings, keys and libraries.
- **Files and lines:** `scripts/build.sh`; `README.md`, the build steps
- **Evidence:**
  - Traced (isolation audit, confirmed by its skeptic): the script and the README were read.
- **Reproduction:** Run `scripts/build.sh` without `CONFIGURATION` and read the app's identity. Do not open the app.
- **Expected:** The app from the README's steps has an identity of its own.
- **Actual:** It has the installed app's identity.
- **Customer impact:** None for customers of the shipped app. On the owner's Mac, opening that app would use the real settings, keys and libraries.
- **Root cause:** The script keeps the installed app's identity unless `CONFIGURATION` says otherwise.
- **Recommended correction:** None was recorded before the correction. **What changed:** The README warns straight after the build steps. `scripts/build.sh` prints the same warning when the app has the shipped identifier.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (isolation check; Round 4, CTO).
- **Correction commits:** 9f183e8
- **Files changed:** `README.md`, `scripts/build.sh`, `scripts/tests/test_build.py`.
- **Regression tests:** test_a_copy_with_the_shipped_identity_comes_with_a_warning and test_the_readme_warns_before_it_explains_the_build, in `scripts/tests/test_build.py`.
- **Verification method:** Build both kinds and read the output and the identity.
- **Fix group:** Build and packaging
- **Independent verifier:** CTO
- **Round 4 result:** Checked at 0ac90d2. The CTO verified it: the release package printed the warning, and the test package has the test identifier. Executed (an isolation checker): a real test package and the script tests. It is a warning. It does not stop anyone from opening that app.
- **Final result:** Verified by running (isolation check; Round 4, CTO).
- **Note:** Reached on 22 December: no.

### SS-103 · P3 · The documented release launch check runs on the owner's real settings

- **Reviewers and original IDs:** No reviewer. The isolation audit found it, and its skeptic confirmed it.
- **Severity:** P3. The audit's skeptic set it. The Chief confirmed P3 in the final review.
- **Category:** Test isolation
- **Description:** The release launch check in the README moves the folders, but not the settings. The app that it starts runs on the owner's real settings.
- **Files and lines:** `scripts/fixtures/SmokePreview.swift`; `README.md:114`
- **Evidence:**
  - Executed (by the coordinator's record): the check ran eight times on this Mac on 22 December. Two runs belonged to the release of build 24. Five were in the board's own baseline script. One used the copy in the Applications folder, as part of installing build 24.
  - Traced (isolation audit, confirmed by its skeptic): each run read the owner's real settings. No library, saved key or Wire setting was reached.
- **Reproduction:** Read the code named above. Do not try it on a Mac with real data.
- **Expected:** The check starts the app with settings of its own.
- **Actual:** It starts the app with the owner's real settings.
- **Customer impact:** None for customers of the shipped app. On this Mac, macOS may have saved a window position and the menu bar item in the owner's settings.
- **Root cause:** The check moves the folders and leaves the settings where they are.
- **Recommended correction:** None was recorded before the correction. **What changed:** The check stops before it starts the app when the account already has settings for the shipped identifier, or when it cannot tell. It looks for the name of the file and never reads it. `--use-real-settings` goes on anyway.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, CISO).
- **Correction commits:** 0e6f5b3
- **Files changed:** `README.md`, `scripts/fixtures/SmokePreview.swift`, `scripts/tests/test_smoke_preview.py`.
- **Regression tests:** `scripts/tests/test_smoke_preview.py`.
- **Verification method:** Run the check with a made-up identifier, a temporary folder and a stand-in app.
- **Fix group:** Build and packaging
- **Independent verifier:** CISO
- **Round 4 result:** Checked at 0ac90d2. The CISO verified it. Executed: the check, built with a made-up identifier, stopped for a dead link, for a folder it could not read and with `HOME` moved.
- **Final result:** Verified by running (Round 4, CISO).
- **Note:** Reached on 22 December: yes, eight runs. The five launches in the board's baseline script have been removed from it.

### SS-104 · P4 · All test builds share one settings file, and the probe leaves values in it

- **Reviewers and original IDs:** No reviewer. The isolation audit found it, and its skeptic confirmed it.
- **Severity:** P4. The audit's skeptic set it. The Chief confirmed P4 in the final review.
- **Category:** Test isolation
- **Description:** Every test build uses the same settings file. The probe leaves values in it, and they change later runs.
- **Files and lines:** `Sources/Shadowstudio/StudioProbe.swift:416, 471, 478, 626, 630`
- **Evidence:**
  - Traced (isolation audit, confirmed by its skeptic): the lines above were read.
  - Measured (complete check of 96ec9c0): the probe step changed the test builds' shared settings file.
- **Reproduction:** Run the packaged probe and read the test builds' settings file afterwards.
- **Expected:** A probe run leaves nothing that changes a later run.
- **Actual:** It leaves values that do.
- **Customer impact:** None for customers of the shipped app.
- **Root cause:** Test builds share one name for their settings, and the probe does not put its values back.
- **Recommended correction:** None was recorded before the correction. **What changed:** The probe clears the test builds' settings when it starts. The code exists only in debug builds, after a check that admits only the test identifier.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (isolation check), and checked by reading (Round 4, Principal Engineer).
- **Correction commits:** e18937d
- **Files changed:** `README.md`, `Sources/Shadowstudio/StudioProbe.swift`, `scripts/probe.sh`, `scripts/tests/test_probe.py`.
- **Regression tests:** test_the_probe_clears_only_the_test_builds_settings_and_does_it_first.
- **Verification method:** Run the probe twice and read whether the second run started from nothing.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Principal Engineer, by reading
- **Round 4 result:** Checked at 0ac90d2. The Principal Engineer checked it by reading. Executed (an isolation checker): two probe runs, both of which started without saved settings. Two probe runs at the same time still share one file (O-67).
- **Final result:** Verified by running (isolation check), and checked by reading (Round 4, Principal Engineer).
- **Note:** Reached on 22 December: yes. `15-CORRECTION-LOG.md`, section 8.6, records an earlier effect of the shared file: some Round 2 timings changed.

### SS-105 · P3 · Each probe run leaves two new settings files in the owner's Preferences folder

- **Reviewers and original IDs:** No reviewer. The isolation audit found it, and its skeptic confirmed it.
- **Severity:** P3. The audit's skeptic set it. The Chief confirmed P3 in the final review.
- **Category:** Test isolation
- **Description:** Each run of the packaged probe leaves two new settings files in the owner's Preferences folder. Both have test names. Nothing removes them.
- **Files and lines:** `Sources/Shadowstudio/StudioProbe.swift`. The coordinator's record gives no lines.
- **Evidence:**
  - Traced (isolation audit, confirmed by its skeptic).
  - Measured (complete check of 96ec9c0): the folder held 673 files with Studio names before the run and 675 after it. Both new files came from the probe step.
- **Reproduction:** Run the packaged probe. List the names in the owner's Preferences folder before and after.
- **Expected:** A probe run leaves nothing behind.
- **Actual:** It leaves two files.
- **Customer impact:** None for customers of the shipped app. The files pile up in the owner's Preferences folder.
- **Root cause:** Nothing removes the two files when the probe ends.
- **Recommended correction:** None was recorded before the correction. **What changed:** `scripts/leftovers.py` removes the two files of a run after the app has quit. It removes only those exact names, and keeps trying for 15 seconds, because macOS can bring a removed file back.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (isolation check), and checked by reading (Round 4, Reliability).
- **Correction commits:** 2093fd4
- **Files changed:** `README.md`, `Sources/Shadowstudio/StudioProbe.swift`, `Sources/StreamShadows/StreamShadowsApp.swift`, `scripts/edit-return.sh`, `scripts/leftovers.py`, `scripts/probe.sh`, `scripts/quit-stress.py`, `scripts/tests/test_leftovers.py`, `scripts/workflows.sh`.
- **Regression tests:** `scripts/tests/test_leftovers.py`.
- **Verification method:** Compare the names in the Preferences folder before and after a run.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** Reliability, by reading and from the complete check
- **Round 4 result:** Checked at 0ac90d2. Reliability's word is "verified". It read the code and the result of the complete check, in which both files were removed. Executed (an isolation checker): finished, stopped and killed probe runs left neither file. A killed script still leaves its files.
- **Final result:** Verified by running (isolation check), and checked by reading (Round 4, Reliability).
- **Note:** Reached on 22 December: yes. This remains after both corrections of SS-085.

### SS-106 · P4 · The full test run lists the owner's captures folder, and the guard test has gaps

- **Reviewers and original IDs:** No reviewer. The isolation audit found the first part, and its skeptic confirmed it. Its critic added the other two.
- **Severity:** P4. The audit's skeptic set it for the first part. The Chief confirmed P4 in the final review.
- **Category:** Test isolation
- **Description:** There are three parts. The full test run lists the owner's real captures folder. The guard test that came with SS-085 does not cover Capture or Stream. A Capture test leaves a window position under the settings name of Apple's shared test runner.
- **Files and lines:** `Sources/SnapShadows/Core/Storage/MediaStore.swift:97-101`; `Tests/StudioKitTests/TestCleanupTests.swift`. The coordinator's record gives no lines for the Capture test.
- **Evidence:**
  - Traced (isolation audit, confirmed by its skeptic): the listing of the captures folder.
  - Traced (the audit's critic): the other two parts.
- **Reproduction:** Read the code named above. Do not try it on a Mac with real data.
- **Expected:** A test run does not look at the owner's captures, the guard test covers every room, and no test leaves anything in a shared settings name.
- **Actual:** None of the three holds.
- **Customer impact:** None for customers of the shipped app.
- **Root cause:** Not recorded as one cause.
- **Recommended correction:** None was recorded before the correction. **What changed:** Test rooms have their own captures and recordings folders. The scan of the test files covers Capture, Stream, shared settings and the Keychain. Capture's windows save no position in tests. Edit's job tests keep their export history in their own settings.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, QA and CTO).
- **Correction commits:** 11ed512, f8094ae, 0ac90d2
- **Files changed:** `Sources/SnapShadows/Features/Preview/PreviewWindow.swift`, `Sources/SnapShadows/Features/Settings/SettingsWindow.swift`, `Tests/ShadowstudioTests/AppFolderTests.swift`, `Tests/ShadowstudioTests/ShellTests.swift`, `Tests/ShadowstudioTests/TestRoomsTests.swift`, `Tests/SnapShadowsTests/AccessTests.swift`, `Tests/SnapShadowsTests/PreferencesTests.swift`, `Tests/StreamShadowsTests/TestStorage.swift`, `Tests/StudioKitTests/TestCleanupTests.swift`, `Tests/StudioTestSupport/StudioTestSpace.swift`, `Sources/SnapShadows/App/AppModel.swift`, `Tests/VoiceShadowsTests/GenerationLifecycleTests.swift`, `README.md`, `Tests/ClipShadowsTests/JobResultTests.swift`, `scripts/verify-timeline.sh`.
- **Regression tests:** aTestRunSeesNoneOfThePersonsCaptures, testAWindowKeepsNoPositionDuringTests, theCheckFindsWhatUsedToBeLeftBehind.
- **Verification method:** Plant test files that go around the helper and require that the scan names them.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA and CTO
- **Round 4 result:** Checked at 0ac90d2. QA verified it, and the CTO verified the last part, 0ac90d2. Executed: AccessTests and JobResultTests. The first isolation check had reopened it at P4, and f8094ae closed that gap. Some unusual forms still pass the scan (O-52).
- **Final result:** Verified by running (Round 4, QA and CTO).
- **Note:** Reached on 22 December: no, in the runs with a private home folder. One full test run at about 06:03 used the real home folder. By reading, it could only list the captures folder, which does not exist.

### SS-107 · P4 · An Import engine test may ask a device on the owner's network for a file

- **Reviewers and original IDs:** No reviewer. The isolation audit raised it. Round 4 confirmed it.
- **Severity:** P4. The audit's skeptic set it. The Chief confirmed P4 in the final review.
- **Category:** Test isolation
- **Origin:** this review added the test in 73d6436, on 22 December 2026.
- **Description:** An Import engine test uses a page that names a file at an address on the local network. The test may ask a device at that address for the file.
- **Files and lines:** `Engine/tests/test_discovery.py:140-163`
- **Evidence:**
  - Traced (isolation audit): the test names http://192.168.77.5/. At that time nobody had shown that a request is made.
  - Executed (isolation checker and QA, Round 4): it is made. See the Round 4 result.
- **Reproduction:** Run the Import engine tests of 22352c6 with a listener in place of the device.
- **Expected:** A test contacts no device on the owner's network.
- **Actual:** The browser asks the address for the page's video.
- **Customer impact:** None for customers of the shipped app.
- **Root cause:** The test page names an address on the local network.
- **Recommended correction:** None was recorded before the correction. **What changed:** Every browser in these tests finds the test's own server and nothing else, by name or by number.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (isolation check; Round 4, QA).
- **Correction commits:** 6670db6
- **Files changed:** `Engine/tests/test_discovery.py`.
- **Regression tests:** test_pages_in_these_tests_reach_no_other_address.
- **Verification method:** Put a listener in place of the device and count the requests.
- **Fix group:** Import
- **Independent verifier:** QA
- **Round 4 result:** Checked at 0ac90d2. QA verified it. **The fault was real.** Executed: with a local listener in place of a device, the browser connected with the old rules and not with the new ones.
- **Final result:** Verified by running (isolation check; Round 4, QA).
- **Note:** Reached on 22 December: unproven, because nobody knows whether a device with that address was on the network.

### SS-108 · P4 · In a test copy, Wire's Back Up Agent News Bot reads a made-up settings name

- **Reviewers and original IDs:** No reviewer. The isolation audit's skeptic raised it.
- **Severity:** P4. The audit's skeptic set it. The Chief confirmed P4 in the final review.
- **Category:** Test isolation
- **Description:** In a test copy of the app, Back Up Agent News Bot in Wire reads a settings name that was made up for the test.
- **Files and lines:** `Sources/WireShadows/BackupView.swift:110-114`
- **Evidence:**
  - Traced (the audit's skeptic): the lines above were read.
- **Reproduction:** Read the code named above.
- **Expected:** The command reads the settings of the app that it backs up.
- **Actual:** It reads a made-up name.
- **Customer impact:** None for customers of the shipped app.
- **Root cause:** It is a side effect of the correction of SS-085.
- **Recommended correction:** None was recorded before the correction. **What changed:** The settings name follows the library that was found.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, Support).
- **Correction commits:** c914345, e1e2e80
- **Files changed:** `Sources/WireShadows/BackupView.swift`, `Sources/WireShadows/Paths.swift`, `Tests/WireShadowsTests/WireRoomTests.swift`.
- **Regression tests:** theOlderAppsNameFollowsItsLibrary and aNamedFolderBesideTheRealLibraryGetsItsRealName.
- **Verification method:** Ask for the name with and without a named folder.
- **Fix group:** Wire
- **Independent verifier:** Support
- **Round 4 result:** Checked at 0ac90d2. Support verified it. Executed: both name tests. Traced: the backup window. No real library was touched.
- **Final result:** Verified by running (Round 4, Support).
- **Note:** Reached on 22 December: no.

### SS-109 · P4 · A Stream test counts the files in the owner's Preferences folder

- **Reviewers and original IDs:** No reviewer. The isolation audit's skeptic raised it.
- **Severity:** P4. The audit's skeptic set it. The Chief confirmed P4 in the final review.
- **Category:** Test isolation
- **Description:** A Stream test counts the files in the owner's real Preferences folder. It fails when another program adds or removes one.
- **Files and lines:** `Tests/StreamShadowsTests/CrucibleRound2Tests.swift:27-29, 48-49`
- **Evidence:**
  - Traced (the audit's skeptic): the lines above were read.
- **Reproduction:** Read the code named above.
- **Expected:** Another program cannot make the test fail.
- **Actual:** It counts the files in the owner's folder, so another program can.
- **Customer impact:** None for customers of the shipped app.
- **Root cause:** The test compares two counts of a folder that other programs also use.
- **Recommended correction:** None was recorded before the correction. **What changed:** The test sets one value that only it uses, and asks macOS for that value.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, QA).
- **Correction commits:** e61c6ed
- **Files changed:** `Tests/StreamShadowsTests/CrucibleRound2Tests.swift`.
- **Regression tests:** testEphemeralUserDefaultsStoresTypedValuesWithoutTouchingPreferencesDirectory.
- **Verification method:** Run the test while files come and go in the folder.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** QA
- **Round 4 result:** Checked at 0ac90d2. QA verified it. Executed: the test no longer counts files, and its new question finds a value that was really saved.
- **Final result:** Verified by running (Round 4, QA).
- **Note:** Reached on 22 December: it reads a count only.

### SS-110 · P3 · Any copy of Import can switch off the owner's background queue

- **Reviewers and original IDs:** No reviewer. The isolation audit's critic raised it. Round 4 confirmed it.
- **Severity:** P3. The coordinator set it, because the finding is the critic's. The Chief confirmed P3 in the final review.
- **Category:** Test isolation
- **Description:** Any copy of Import can switch off the owner's background queue. Only switching it on is refused outside the Applications folder.
- **Files and lines:** `Engine/videoshadows/background.py`. The coordinator's record gives no lines.
- **Evidence:**
  - Traced (the audit's critic). Round 4 confirmed it.
- **Reproduction:** Read the code named above. Do not try it on a Mac with real data.
- **Expected:** A copy outside the Applications folder cannot change the owner's background queue.
- **Actual:** It can switch the queue off.
- **Customer impact:** None for customers of the shipped app. On the owner's Mac, a development copy could stop the background queue.
- **Root cause:** Only switching the queue on checks where the app is.
- **Recommended correction:** None was recorded before the correction. **What changed:** The engine changes or reads the launch jobs only when the app says that it is the shipped one. In a test copy the switch is off, and the text says why.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, CISO and Reliability).
- **Correction commits:** 7fed94e
- **Files changed:** `Engine/tests/test_migration.py`, `Engine/videoshadows/background.py`, `Engine/videoshadows/bridge.py`, `Sources/VideoShadowsCore/Models.swift`, `Sources/VideoShadowsUI/EngineLocator.swift`, `Sources/VideoShadowsUI/SettingsView.swift`, `Tests/VideoShadowsUITests/BackgroundQueueTests.swift`.
- **Regression tests:** test_a_test_copy_never_manages_the_launch_jobs, test_the_shipped_app_can_turn_its_launch_jobs_off_from_any_folder and BackgroundQueueTests.
- **Verification method:** Ask for each change with a stand-in for the launch service.
- **Fix group:** Import
- **Independent verifier:** CISO and Reliability
- **Round 4 result:** Checked at 0ac90d2. The CISO and Reliability verified it. **The fault was real.** Executed, with a stand-in: the old code stopped the job and deleted its file. The new code refuses in a test copy. The shipped app can still turn the queue off after it was moved.
- **Final result:** Verified by running (Round 4, CISO and Reliability).
- **Note:** Reached on 22 December: no.

### SS-111 · P4 · Outside an app bundle, Voice keeps its library in the folder it was started from

- **Reviewers and original IDs:** No reviewer. The isolation audit's critic raised it. Round 4 confirmed it.
- **Severity:** P4. The coordinator set it, because the finding is the critic's. The Chief confirmed P4 in the final review.
- **Category:** Test isolation
- **Description:** Outside an app bundle, Voice keeps its library in the folder it was started from, whatever the home folder is.
- **Files and lines:** `Sources/VoiceShadows/WorkspaceStore.swift:378-398`
- **Evidence:**
  - Traced (the audit's critic). Round 4 confirmed it.
- **Reproduction:** Read the code named above.
- **Expected:** A private home folder also moves the library of Voice.
- **Actual:** It does not move it.
- **Customer impact:** None for customers of the shipped app.
- **Root cause:** Without an app bundle, Voice takes the current folder.
- **Recommended correction:** None was recorded before the correction. **What changed:** A copy that is not the shipped app uses its own test folder, unless `VOICESHADOWS_ROOT` names one.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (Round 4, Reliability and Product).
- **Correction commits:** 9358ea8
- **Files changed:** `Sources/ClipShadows/ProjectLocation.swift`, `Sources/SnapShadows/Core/Storage/MediaStore.swift`, `Sources/StreamShadows/Services/LocalRecorder.swift`, `Sources/StudioKit/StudioCopy.swift`, `Sources/VideoShadows/VideoShadowsApp.swift`, `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/EngineLocator.swift`, `Sources/VoiceShadows/StudioLocations.swift`, `Sources/WireShadows/Paths.swift`, `Tests/ClipShadowsTests/LocationTests.swift`, `Tests/ShadowstudioTests/AppFolderTests.swift`, `Tests/StudioKitTests/StudioCopyTests.swift`, `Tests/VideoShadowsUITests/DownloadFolderTests.swift`, `Tests/VoiceShadowsTests/PortabilityTests.swift`, `Tests/VoiceShadowsTests/SetupScriptTests.swift`.
- **Regression tests:** aTestCopyIgnoresTheLibrariesOfACheckout.
- **Verification method:** Ask Voice for its folder outside an app bundle.
- **Fix group:** Voice
- **Independent verifier:** Reliability and Product
- **Round 4 result:** Checked at 0ac90d2. Reliability and Product verified it. **The fault was real** in the old code. Executed: the folder tests. The shipped app keeps its folder.
- **Final result:** Verified by running (Round 4, Reliability and Product).
- **Note:** Reached on 22 December: no. It was corrected with SS-100.

### SS-112 · P4 · Every test build offers itself to Finder as an editor for the owner's project files

- **Reviewers and original IDs:** No reviewer. The isolation audit's critic raised it. Round 4 confirmed it.
- **Severity:** P4. The coordinator set it, because the finding is the critic's. The Chief confirmed P4 in the final review.
- **Category:** Test isolation
- **Description:** Every test build offers itself to Finder as an editor for the owner's project files.
- **Files and lines:** `Info.plist:9-25`
- **Evidence:**
  - Traced (the audit's critic). Round 4 confirmed it.
  - Executed (coordinator, read-only): macOS was asked which app it would use for a project file. The answer was the installed Shadow Studio.
- **Reproduction:** Read the code named above.
- **Expected:** Only the installed app offers itself for the owner's project files.
- **Actual:** Every test build does too.
- **Customer impact:** None for customers of the shipped app.
- **Root cause:** A test build carries the same file type entry as the shipped app.
- **Recommended correction:** None was recorded before the correction. **What changed:** `scripts/build.sh` sets the rank of each document type to None in a test build. The bundle check refuses a test build without it. A release keeps its rank.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (isolation check; Round 4, CTO).
- **Correction commits:** 1b9c3f6
- **Files changed:** `scripts/build.sh`, `scripts/bundle.py`, `scripts/tests/test_build.py`.
- **Regression tests:** test_only_the_shipped_app_offers_to_open_projects and test_the_bundle_check_knows_both_kinds.
- **Verification method:** Read the file types of both kinds of package.
- **Fix group:** Build and packaging
- **Independent verifier:** CTO
- **Round 4 result:** Checked at 0ac90d2. The CTO verified it. **The fault was real.** Measured: the finished test package has rank None. The CTO did not ask macOS which app it would choose.
- **Final result:** Verified by running (isolation check; Round 4, CTO).
- **Note:** Reached on 22 December: no harm was found. None of that day's review copies was among the candidates. One copy from an earlier round, in the workspace's scratch folder, and an older ClipShadows rollback copy were.

### SS-113 · P3 · The review's builds left copies of the app that macOS lists as apps

- **Reviewers and original IDs:** No reviewer. The isolation audit raised it, and its skeptic confirmed it.
- **Severity:** P3. The audit's skeptic set it. The Chief confirmed P3 in the final review.
- **Category:** Test isolation
- **Description:** Builds made during the review, and the build 24 release rehearsal, left copies of Shadow Studio in scratch folders. macOS adds such copies to its list of apps. A person who opens one would use the owner's real folders, and the two release copies have the shipped app's identity.
- **Files and lines:** no product file. SS-100 is corrected, so a test copy built since then has folders of its own.
- **Evidence:**
  - Executed (coordinator, read-only): macOS's list of apps held 5 release copies and 18 test copies on 22 December.
  - Executed (skeptic): the copies were found on disk.
  - Not proven: which copy macOS would choose for a project file. Asked once, it named the installed app.
- **Reproduction:** Build the app in a scratch folder and look for it in macOS's list of apps.
- **Expected:** A finished check leaves no copy behind that a person or macOS can open by mistake.
- **Actual:** Copies stayed after the checks.
- **Customer impact:** None for customers of the shipped app.
- **Root cause:** The review's scripts kept their build output.
- **Recommended correction:** Remove each copy when its check is done, keep release archives zipped, and correct SS-100 so that a test copy never uses the shipped app's folders.
- **The fix must not:** delete a release archive that has no other copy.
- **Correction status:** Reopened (Round 4, Reliability). The old test copies were removed on 22 December, but copies remain.
- **Correction commits:** None. The product part is SS-100 (9358ea8).
- **Files changed:** None.
- **Regression tests:** None. This is a rule for the review, not for the product.
- **Verification method:** List the app copies in the review's folders after the last check.
- **Fix group:** Coordinator
- **Independent verifier:** Reliability
- **Round 4 result:** Reliability reopened it. Executed: of three test copies in the review's build folder, two were no longer needed. One of those was built before SS-100 and would use the person's real folders if opened. So would an older test copy in the workspace's scratch folder. The two release copies of build 24 wait for the owner. This is housekeeping of the review. It costs no points and is not in the product.
- **Final result:** Reopened (Round 4, Reliability).
- **Note:** Reached on 22 December: the copies were listed. Nobody opened one this way.

### SS-114 · P3 · On macOS 27.0.1, a test of Import's whole page stops the test program

- **Reviewers and original IDs:** No reviewer. GitHub's run on 5fb5ffe found it.
- **Severity:** P3. QA used P3 for a part of it. No record rates the whole. The Chief confirmed P3 in the final review.
- **Category:** Testing
- **Origin:** macOS 27.0.1, and a test program with macOS 27's interface design.
- **Description:** On macOS 27.0.1, Import's whole page in a small window never settles when the program uses macOS 27's interface design. macOS then stops the program. The plain test runner is such a program. The app is not: its stamp gives it the older design.
- **Files and lines:** `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`; `Tests/VideoShadowsUITests/ImportLayoutTests.swift`; `scripts/test-interface.sh`.
- **Evidence:**
  - Executed (GitHub, macOS 27.0.1, 5fb5ffe to b4d6163): macOS stopped the plain test program, because its window needed more layout passes than it has views.
  - Executed (GitHub, macOS 27.0.1, 27c3c80 and bcfc1a0): in the app's design, version 15.0, all seven arrangements of the page settled. At 27c3c80 the same page still failed in the plain runner.
  - Executed (GitHub, macOS 27.0.1, 27c3c80 and bcfc1a0): the packaged test app visited every room at two window sizes and finished.
  - Executed (macOS 27.3): the fault never appeared.
- **Reproduction:** Run the page tests of b4d6163 on macOS 27.0.1 in Xcode's own test runner.
- **Expected:** The page settles and the test ends.
- **Actual:** macOS stops the test program.
- **Customer impact:** None for the shipped app, which carries design version 15.0. By the coordinator's record, raising that version would bring the fault to the app on macOS 27.0.1.
- **Root cause:** The interface design that macOS 27 gives to programs with a newer version stamp. Why the page never settles there is not known. **Earlier explanations were wrong.** One said that the 700-point width of the test caused it. The next said that a fixed width did. A flexible width failed as well.
- **Recommended correction:** Test the page in the app's own design, on macOS 27.0.1 too. Test the new design before the version stamp is raised.
- **The fix must not:** hide the fault. If the page tests are skipped in the app's design, the check must fail.
- **Correction status:** Verified for the app's present design, 15.0 (Round 4, QA and UX; final review, QA). Open for macOS 27's design.
- **Correction commits:** 55f9037, 5adfc8d, 2812744, c33d50c, 62ccb99, b4d6163, 27c3c80, bcfc1a0; the rooms visit also in be9f63b
- **Files changed:** `Tests/StudioKitTests/ReadableTextTests.swift`, `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`, `.github/workflows/checks.yml`, `scripts/crash-reports.py`, `scripts/tests/test_crash_reports.py`, `README.md`, `Tests/VideoShadowsUITests/ImportLayoutTests.swift`, `Sources/Shadowstudio/StudioProbe.swift`, `scripts/probe.sh`, `scripts/edit-return.sh`, `scripts/test-interface.sh`, `Tests/StreamShadowsTests/StudioSnapshotTests.swift`, `Tests/StudioTestSupport/AppDesign.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `scripts/tests/test_edit_return.py`.
- **Regression tests:** ImportLayoutTests (seven arrangements), theWholePageSettlesInTheSmallestWindow, and the rooms visit on GitHub.
- **Verification method:** Run `scripts/test-interface.sh import` and the rooms visit on macOS 27.0.1.
- **Fix group:** Import
- **Independent verifier:** QA and UX for the first test change. QA for the final test setup.
- **Round 4 result:** Checked at 0ac90d2. QA and UX verified the test change only. Executed: at 1048 points, the narrowest that Studio gives, the page settled in 16 passes for 332 views. Both said that the cause was not proven.
- **Result after Round 4:** QA verified the layout tests of 62ccb99, and later found the comment about a fixed width wrong. QA reopened one part at P3, for the test only: the rooms visit could use the View menu only below 1200 points, and GitHub's visit would fail. It did fail. be9f63b and 27c3c80 changed that. GitHub's rooms job passed on bcfc1a0 and 9c7859a.
- **Final review:** QA checked the cause and the final test setup at bcfc1a0. By QA's reading of GitHub's logs, one Mac with macOS 27.0.1 ran the same commit both ways: every case passed in the app's design, with at most 15 layout passes for 329 views, and macOS stopped the plain runner. In an earlier run, 12 of 13 cases failed in the plain runner, and only the large window passed. The fault belongs to small windows. Executed (QA): the runner prints the message that makes `scripts/test-interface.sh` fail. QA calls the cause shown well enough to act on, and the skip honest. **Limits that QA names:** the stamped runner is also signed again and reduced to one processor type, so the design version is not the only difference. Why macOS 27.0.1 never settles is not known. On macOS 27.3 both runners pass, so only GitHub shows the fault.
- **Chief's ruling:** it may stay while the app keeps design version 15.0. The page tests must pass in the new design before that number is raised. A comment beside `STAMP` in `scripts/bundle.py` now says so.
- **Final result:** Verified for the app's present design, 15.0 (Round 4, QA and UX; final review, QA). Open for macOS 27's design.
- **Note:** bcfc1a0 runs these tests only in the app's design. `scripts/test-interface.sh` fails if they are skipped there.

### SS-115 · P3 · The selected-row test asks for more contrast than macOS's own title has

- **Reviewers and original IDs:** No reviewer. GitHub's run on 5fb5ffe found it.
- **Severity:** P3. No record gives a severity. The records officer used the one of SS-098, which is the same kind of fault. The Chief confirmed P3 in the final review.
- **Category:** Testing
- **Origin:** this review. It came with the correction of SS-097.
- **Description:** The test required 4.5:1 for detail text on a selected row. With the selection colour of GitHub's Mac, macOS's own white title reads 4.16:1.
- **Files and lines:** `Tests/StudioKitTests/ReadableTextTests.swift`.
- **Evidence:**
  - Executed (GitHub, 5fb5ffe): rowDetailsReadWhenSelected failed for a list and a table, in light mode.
- **Reproduction:** Run the test on a Mac with a lighter selection colour.
- **Expected:** The test passes when the detail is as readable as the title.
- **Actual:** It fails.
- **Customer impact:** None. The fault is in a test.
- **Root cause:** macOS chooses the selection colour, and the test did not allow for that.
- **Recommended correction:** Require that the detail reads at least as well as macOS's own title.
- **The fix must not:** lower the rule for rows that are not selected. They still need 4.5:1.
- **Correction status:** Verified by running (Round 4, Accessibility; after Round 4, QA).
- **Correction commits:** 55f9037
- **Files changed:** `Tests/StudioKitTests/ReadableTextTests.swift`, `Tests/VideoShadowsUITests/AppModelAndRenderingTests.swift`.
- **Regression tests:** rowDetailsReadWhenSelected and fixedInkIsTooFaintOnTheSelection.
- **Verification method:** Run the test with several accent colours.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** Accessibility and QA
- **Round 4 result:** Checked at 0ac90d2. Accessibility verified it. Executed on this Mac.
- **Result after Round 4:** QA verified it. Executed: with seven accent colours, the old rule fails for five and the new one passes for all. The companion test can still fail with some accent colours (O-57).
- **Final result:** Verified by running (Round 4, Accessibility; after Round 4, QA).

### SS-116 · P2 · A long page title can stop Import from answering

- **Reviewers and original IDs:** Performance (PERF-S5, PERF-S6), CISO (SEC5-S1). The CISO rated the slow input P4 in Round 4.
- **Severity:** P2, by Performance. The two later parts, PERF-S6 and SEC5-S1, are P3. The Chief confirmed P2 in the final review. One web page could stop Import from answering.
- **Category:** Performance, security and privacy
- **Origin:** this review. The correction of SS-023 and SS-088 caused it.
- **Description:** The new patterns that clean addresses take time that grows with the square of the length. A web page with a made-up title can hold up every request in Import. The title is saved, so the wait returns with each reading of the library.
- **Files and lines:** `Engine/videoshadows/runtime.py`; `Engine/videoshadows/discovery.py`.
- **Evidence:**
  - Measured (Performance, real engine, a title of 270,000 "@"): one look took 124.5 s, and each reading of the list 98 s. The version before took under 0.01 s for a list with 64,000 characters.
  - Traced (Performance, by calculation): a title somewhat longer than 300,000 characters would keep the lists from loading at all.
- **Reproduction:** Serve a page with a video and a title of 64,000 "@". Look at it, add the video and list the queue.
- **Expected:** Import keeps answering.
- **Actual:** Replies wait for seconds or minutes.
- **Customer impact:** A page made for this purpose can block Import as long as its video is in the library. No file is lost.
- **Root cause:** The patterns began again inside parts that had already failed.
- **Recommended correction:** Make the time grow with the length only.
- **The fix must not:** show a name, a password or a path that was hidden before.
- **Correction status:** Verified by running (after Round 4, Performance, CISO and QA).
- **Correction commits:** 9ab292f, 9bb0544, 204d25e
- **Files changed:** `Engine/tests/test_report.py`, `Engine/videoshadows/discovery.py`, `Engine/videoshadows/runtime.py`.
- **Regression tests:** test_the_time_to_clean_a_text_grows_with_its_length_only, test_no_length_makes_a_name_or_password_visible, test_an_address_that_begins_inside_another_find_is_cleaned and test_many_addresses_without_a_space_take_no_longer_each, in `Engine/tests/test_report.py`.
- **Verification method:** Time long hostile titles, and compare the cleaned text with the version before.
- **Fix group:** Import
- **Independent verifier:** Performance, CISO and QA
- **Result after Round 4:** Three parts. **Speed, 9ab292f:** Performance verified it. Measured: the slowest reply fell from 7.1 s to 0.001 s. **Hidden text, 9bb0544:** Performance had found that 9ab292f could show a name and password in a report (PERF-S6). The CISO verified the correction. Executed: 970,000 hostile texts, with nothing new visible in any text under 300 characters. **Many addresses without a space, 204d25e:** the CISO reopened the speed part at P3 (SEC5-S1). QA verified the correction. Measured: 2.50 s before and 0.05 s now, and 150,000 random texts gave the same output.
- **Final result:** Verified by running (after Round 4, Performance, CISO and QA).
- **Note:** Of the longer texts, 74 showed a password that the older version had removed by accident with a long address before it. Two written forms still show a name and password in both versions (O-55).

### SS-117 · P3 · Resuming soon after a pause can leave a background download cancelled

- **Reviewers and original IDs:** Principal Engineer (PSE-S8)
- **Severity:** P3. The Chief confirmed P3 in the final review.
- **Category:** Correctness
- **Origin:** this review. The correction of SS-093 caused it.
- **Description:** If the customer resumes while a paused background download is still stopping, the item ends as cancelled. The other items go on.
- **Files and lines:** `Engine/videoshadows/storage.py`; `Engine/videoshadows/background.py`.
- **Evidence:**
  - Executed (Principal Engineer): the real queue code, with a stand-in download that takes 0.5 or 1.5 s to stop.
- **Reproduction:** Let the background queue download with the app open. Choose Pause Queue, then Resume Queue at once.
- **Expected:** The item waits and goes on.
- **Actual:** It ends as cancelled.
- **Customer impact:** One item needs Retry. The window is a second or two, and only with the background queue on.
- **Root cause:** The engine asked whether the queue was paused after the download had stopped.
- **Recommended correction:** Record that a pause caused the stop.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (after Round 4, QA and Performance).
- **Correction commits:** b89abb8
- **Files changed:** `Engine/tests/test_queue.py`, `Engine/videoshadows/background.py`, `Engine/videoshadows/engine.py`, `Engine/videoshadows/runtime.py`, `Engine/videoshadows/storage.py`.
- **Regression tests:** test_resuming_while_a_background_download_still_stops_keeps_it_waiting.
- **Verification method:** Resume while a real background download is stopping.
- **Fix group:** Import
- **Independent verifier:** QA and Performance
- **Result after Round 4:** QA and Performance verified it at 3885cc6. Executed, with real background downloads: resumed while stopping, 6 of 6 ended as cancelled before, and 6 of 6 wait now.
- **Final result:** Verified by running (after Round 4, QA and Performance).

### SS-118 · P3 · Import does not speak that its library is damaged

- **Reviewers and original IDs:** Accessibility (A11Y-S10)
- **Severity:** P3. The Chief confirmed P3 in the final review.
- **Category:** Accessibility
- **Origin:** this review for the part during a job, from the correction of SS-090. The silent start is older.
- **Description:** When the engine finds damage during a job, Import shows the message but does not speak it. Damage found with no action running, and a library that cannot be opened at the start, are silent too.
- **Files and lines:** `Sources/VideoShadowsUI/AppModel.swift:399-404, 459, 504` at 0ac90d2.
- **Evidence:**
  - Executed (Accessibility): the two events that the engine sends, given to the real model. Nothing was spoken.
- **Reproduction:** Start a download and send Import those two events.
- **Expected:** The message is shown and spoken once.
- **Actual:** It is only shown.
- **Customer impact:** A blind person can wait for a download that has stopped. Nothing is lost.
- **Root cause:** The path for a damaged library did not use the announcer.
- **Recommended correction:** Announce the message once.
- **The fix must not:** repeat the same problem.
- **Correction status:** Verified by running (after Round 4, QA).
- **Correction commits:** 2e0db42
- **Files changed:** `Sources/VideoShadowsUI/AppModel.swift`, `Sources/VideoShadowsUI/ImportAnnouncements.swift`, `Tests/VideoShadowsUITests/ImportJobTests.swift`.
- **Regression tests:** aDamagedLibraryIsAnnouncedOnceWhenADownloadFindsIt, aDamagedLibraryIsAnnouncedWithNoJobRunningAndAgainAfterARepair, aLibraryThatCannotBeOpenedIsAnnouncedOnceAtTheStart and theActionThatFindsTheDamageDoesNotRepeatIt.
- **Verification method:** Send the events in different orders and count the announcements.
- **Fix group:** Import
- **Independent verifier:** QA. Accessibility raised it and has not checked the correction.
- **Result after Round 4:** QA verified it at 3885cc6. Executed: ten orders of events each spoke the problem once. The old code was silent in nine. Tested with a recorder, not with VoiceOver.
- **Final result:** Verified by running (after Round 4, QA).

### SS-119 · P3 · A direct link is saved with a doubled, lowercase name

- **Reviewers and original IDs:** QA (QA-S9). QA noted it as P4 in Round 3 (O-38).
- **Severity:** P3. The Chief confirmed P3 in the final review.
- **Category:** Correctness
- **Origin:** older than the review.
- **Description:** A direct link to `Harbor.mp4` is saved as `harbor.mp4.mp4`. The library shows the title in lowercase, with its ending.
- **Files and lines:** `Engine/videoshadows/discovery.py:178-180`; `Engine/videoshadows/downloader.py:184-187` at 0ac90d2.
- **Evidence:**
  - Executed (QA): a download from a local server through the real engine.
- **Reproduction:** Use Quick Download on a direct link that ends in `Harbor.mp4`.
- **Expected:** `Harbor.mp4`
- **Actual:** `harbor.mp4.mp4`
- **Customer impact:** The file plays, but every direct link gets a wrong name.
- **Root cause:** The title came from the lowercase path, with its ending. The downloader then added the ending again.
- **Recommended correction:** Take the title from the original path, decoded and without its ending.
- **The fix must not:** let a name from the internet leave its folder.
- **Correction status:** Verified by running (after Round 4, QA and CISO).
- **Correction commits:** 7ba4603
- **Files changed:** `Engine/tests/test_download.py`, `Engine/videoshadows/discovery.py`.
- **Regression tests:** test_a_direct_link_keeps_the_name_of_its_file.
- **Verification method:** Download ordinary and hostile names and list the files.
- **Fix group:** Import
- **Independent verifier:** QA and CISO
- **Result after Round 4:** QA and the CISO verified it. Executed: 33 names by QA and 25 by the CISO. All saved files stayed in their own folder, with one ending.
- **Final result:** Verified by running (after Round 4, QA and CISO).
- **Note:** Items that are already saved keep their old names. A character that reverses the text direction stays in the name (O-56).

### SS-120 · P3 · Download Now does nothing for scheduled, failed or cancelled items

- **Reviewers and original IDs:** Product (CPO-S11)
- **Severity:** P3. The Chief confirmed P3 in the final review.
- **Category:** Correctness and workflow
- **Origin:** older than Round 3. No correction caused it.
- **Description:** Download Now is offered for these items, but the engine takes only waiting items whose time has come. The run still ends as "completed".
- **Files and lines:** `Sources/VideoShadowsUI/JobTables.swift:179-180`; `Sources/VideoShadowsUI/Commands.swift:87-88`; `Engine/videoshadows/storage.py` at 0ac90d2.
- **Evidence:**
  - Executed (Product): the engine's queue on a throwaway library, with a stand-in downloader.
- **Reproduction:** Choose a scheduled, failed or cancelled item and use Download Now.
- **Expected:** The item starts.
- **Actual:** Nothing starts, and no reason is shown.
- **Customer impact:** The customer sees no download. If notices are on, the app can say "Downloads finished".
- **Root cause:** The engine used the same rule for chosen items as for an automatic start.
- **Recommended correction:** Start chosen items, whatever kept them waiting.
- **The fix must not:** start items that nobody chose.
- **Correction status:** Verified by running (after Round 4, QA).
- **Correction commits:** 4d9edd4
- **Files changed:** `Engine/tests/test_queue.py`, `Engine/videoshadows/engine.py`, `Engine/videoshadows/storage.py`.
- **Regression tests:** test_chosen_items_start_whatever_kept_them_from_starting, test_a_chosen_item_that_fails_again_is_tried_once and test_without_a_choice_only_waiting_items_start.
- **Verification method:** Choose one item of each kind and check that it starts.
- **Fix group:** Import
- **Independent verifier:** QA
- **Result after Round 4:** QA verified it at 3885cc6. Executed: all three kinds finished through the real engine, and automatic runs still leave them alone. QA found a new fault in it. That is SS-124.
- **Final result:** Verified by running (after Round 4, QA).
- **Note:** Download Now can still be chosen for a removed item, and does nothing there (engineer's record).

### SS-121 · P3 · After a crash, Import promises to retry downloads, but cancels them

- **Reviewers and original IDs:** Support (CX4-S1)
- **Severity:** P3. The Chief confirmed P3 in the final review.
- **Category:** Truthful messages
- **Origin:** older than the review.
- **Description:** After a crash of its engine, Import says that running downloads will be retried. The item is cancelled until the customer chooses Retry.
- **Files and lines:** `Sources/VideoShadowsUI/AppModel.swift:357` at 0ac90d2.
- **Evidence:**
  - Executed (Support): the engine was killed during a download and started again. The item was cancelled, and the server got no new request.
  - Traced (Support): nothing in the app retries an item by itself.
- **Reproduction:** Kill the engine during a download.
- **Expected:** The message matches what happens.
- **Actual:** It promises a retry that does not come.
- **Customer impact:** The customer comes back to an unfinished download. Nothing is lost.
- **Root cause:** The text was wrong.
- **Recommended correction:** Say that the download stopped and that Retry continues it.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (after Round 4, QA).
- **Correction commits:** 0d91fb9
- **Files changed:** `Sources/VideoShadowsUI/AppModel.swift`, `Tests/VideoShadowsUITests/ImportJobTests.swift`.
- **Regression tests:** theMessageAfterACrashSaysHowToContinue.
- **Verification method:** Compare the message with the item's state after a restart.
- **Fix group:** Import
- **Independent verifier:** QA. Support raised it and has not checked the correction.
- **Result after Round 4:** QA verified it at 3885cc6. Executed: a killed process leaves the item cancelled, as the text says. With a paused queue the item waits instead, and the text leaves that out (O-60).
- **Final review:** Support, who raised it, closed it by reading at e2528bf.
- **Final result:** Verified by running (after Round 4, QA).

### SS-122 · P4 · The test clean-up can remove a folder that it did not make

- **Reviewers and original IDs:** Reliability (SRE-S8)
- **Severity:** P4. The Chief confirmed P4 in the final review.
- **Category:** Testing
- **Origin:** this review. It came with the test helper of SS-085.
- **Description:** A folder such as `studio-tests-2026-results` is read as the folder of process 2026, and removed.
- **Files and lines:** `Tests/StudioTestSupport/StudioTestSpace.swift:28-31` at 0ac90d2.
- **Evidence:**
  - Executed (Reliability): the helper removed such a folder.
- **Reproduction:** Put that folder in the test root and start any test while no process has the number 2026.
- **Expected:** Only folders made by the helper are removed.
- **Actual:** The folder is deleted.
- **Customer impact:** None. A developer could lose results kept under that name.
- **Root cause:** The number at the start of any such name was read as a process number.
- **Recommended correction:** Remove a folder only if its whole name has the helper's form.
- **The fix must not:** No reviewer set a limit.
- **Correction status:** Verified by running (after Round 4, QA).
- **Correction commits:** 3885cc6
- **Files changed:** `Tests/StudioKitTests/TestCleanupTests.swift`, `Tests/StudioTestSupport/StudioTestSpace.swift`.
- **Regression tests:** onlyFoldersOfStoppedTestsAreRemoved, with ten more names that only look alike.
- **Verification method:** Run the helper beside lookalike names.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** QA
- **Result after Round 4:** QA verified it at 3885cc6. Executed: the helper, compiled alone, keeps the lookalikes and does not follow a link.
- **Final result:** Verified by running (after Round 4, QA).

### SS-123 · P3 · GitHub builds Import's engine with a Python that the bundle check refuses

- **Reviewers and original IDs:** No reviewer. A GitHub run after Round 4 found it.
- **Severity:** P3. No record gives a severity. The records officer used the one of SS-098, which also stopped a GitHub step. The Chief confirmed P3 in the final review.
- **Category:** Build and testing
- **Origin:** the GitHub setup. It showed once the packaged app was built there.
- **Description:** GitHub used a framework Python for Import's engine. The bundle check refused it, two OpenSSL libraries and a compiled file with a build path. The script that explains crashes also read a report before macOS had finished it.
- **Files and lines:** `.github/workflows/checks.yml`; `scripts/crash-reports.py`.
- **Evidence:**
  - Executed (GitHub): the bundle check refused the package. QA read the log.
- **Reproduction:** Package the app on GitHub with the older setup.
- **Expected:** The package passes the check, as it does on this Mac.
- **Actual:** The check refuses it.
- **Customer impact:** None. GitHub could not package the app.
- **Root cause:** GitHub did not use the self-contained Python that a release uses.
- **Recommended correction:** Use the release's Python on GitHub.
- **The fix must not:** weaken the bundle check.
- **Correction status:** Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (after Round 4, QA).
- **Correction commits:** 2812744, 2b0c00a
- **Files changed:** `.github/workflows/checks.yml`, `README.md`, `Tests/VideoShadowsUITests/ImportLayoutTests.swift`, `scripts/crash-reports.py`.
- **Regression tests:** test_crash_reports.py for the script. The setup itself is tested only by GitHub.
- **Verification method:** Package the app on GitHub.
- **Fix group:** Build and packaging
- **Independent verifier:** QA, by reading. The Chief, from the log of GitHub's run
- **Result after Round 4:** QA checked both commits by reading. The CISO found the new GitHub action acceptable. 2b0c00a fixes the version of uv and keeps no Git credentials, as the CISO advised. Later, GitHub's rooms job built and visited the packaged test app at 27c3c80 and bcfc1a0. It did so again at 9c7859a. The state of the mac job's own bundle step is in `16-REGRESSION-REPORT.md`, section 15.
- **Final decision:** The Chief ruled that this is no longer checked by reading only. Executed (GitHub, da980fc): the mac job built, signed and checked the finished app package. The signature was a test signature. The Chief read the log and did not run the job herself.
- **Final result:** Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (after Round 4, QA).

### SS-124 · P3 · An item scheduled while chosen items download starts at once

- **Reviewers and original IDs:** QA (QA-S10)
- **Severity:** P3. The Chief confirmed P3 in the final review.
- **Category:** Correctness
- **Origin:** this review. The correction of SS-120 caused it.
- **Description:** If the customer schedules or cancels a chosen item before its turn, it starts anyway and loses its time.
- **Files and lines:** `Engine/videoshadows/storage.py:467` at 3885cc6; `Sources/VideoShadowsUI/AppModel.swift`.
- **Evidence:**
  - Executed (QA): the real engine with a local server.
- **Reproduction:** Choose two items and Download Now. While the first downloads, schedule the second for tomorrow.
- **Expected:** The second waits until tomorrow.
- **Actual:** It starts after the first, and its time is erased.
- **Customer impact:** An item downloads when the customer had asked it to wait.
- **Root cause:** The engine ignored the start time of every chosen item during the whole run.
- **Recommended correction:** Respect what the customer does after choosing.
- **The fix must not:** stop Download Now from starting items that nobody changed.
- **Correction status:** Verified by running (after Round 4, QA).
- **Correction commits:** 360cd2b, 5bb3111
- **Files changed:** `Engine/tests/test_queue.py`, `Engine/videoshadows/engine.py`, `Engine/videoshadows/storage.py`, `Sources/VideoShadowsUI/AppModel.swift`, `Tests/VideoShadowsUITests/QueuePauseTests.swift`.
- **Regression tests:** test_what_the_person_does_after_choosing_an_item_wins and anItemScheduledWhileItWaitsForAnotherChosenOneKeepsItsTime.
- **Verification method:** Schedule, cancel and remove chosen items while another downloads.
- **Fix group:** Import
- **Independent verifier:** QA
- **Result after Round 4:** QA verified it in two steps. 360cd2b covered changes made after a run begins. QA then found one more case, an item that waits behind another chosen one. 5bb3111 corrects it, and QA closed QA-S10. Executed through the app's model with real downloads.
- **Final result:** Verified by running (after Round 4, QA).

### SS-125 · P3 · Dragging Import's columns in a small window pushes the inspector past the edge

- **Reviewers and original IDs:** QA (QA-S11)
- **Severity:** P3. The Chief confirmed P3 in the final review.
- **Category:** Layout
- **Origin:** older than the last corrections of SS-114, in whose tests QA found it.
- **Description:** In Studio's smallest window, the sidebar and the inspector at their widest push Import's page up to 192 points past the window's edge.
- **Files and lines:** `Sources/VideoShadowsUI/ContentView.swift`.
- **Evidence:**
  - Executed (QA, mouse events in the test's copy of Studio's layout, macOS 27.3): the sidebar pushed the page 71 points out, and the inspector 102. Both, set by code, pushed it 192. Not seen in the running app.
- **Reproduction:** Make the window as small as it goes, open Import with its inspector, and drag a column wider.
- **Expected:** The columns stop at the space there is.
- **Actual:** The page's right side is cut off.
- **Customer impact:** The inspector's text is cut off until the window is wider or the column is dragged back.
- **Root cause:** The three columns could ask for 1240 points. The smallest window leaves 1048.
- **Recommended correction:** Limit the columns' widest sizes by the width that Import has.
- **The fix must not:** reduce the range of the columns in a large window.
- **Correction status:** Partly verified by running (after Round 4, QA). Open for one path.
- **Correction commits:** be9f63b
- **Files changed:** `Sources/Shadowstudio/StudioProbe.swift`, `Sources/VideoShadowsUI/ContentView.swift`, `Tests/VideoShadowsUITests/ImportLayoutTests.swift`, `scripts/edit-return.sh`, `scripts/probe.sh`, `scripts/tests/test_edit_return.py`.
- **Regression tests:** ImportLayoutTests: widestColumns, narrowestColumns and resized. The rooms visit drags the columns too. No test covers the open path.
- **Verification method:** Drag the columns, resize the window, and hide and show the inspector.
- **Fix group:** Import
- **Independent verifier:** QA
- **Result after Round 4:** QA verified be9f63b in part. Executed: dragging in windows from 1120 to 1312 points, shrinking with the inspector shown, returning from another room and large text sizes all keep the page inside. **One path stays open, at P3:** widen the inspector in a large window, hide it, shrink the window and show it again. The page then ends 102 points outside, or 109 with a wide sidebar. It is the same before and after be9f63b. Choosing another page, or widening the window fully, puts it right.
- **Final result:** Partly verified by running (after Round 4, QA). Open for one path.
- **Known issues:** the Guide lists the open path since e08f952. QA says that it describes the fault as measured, with the right way out.
- **Note:** By the coordinator's record, two attempts to correct the open path failed and were reverted. No commit holds them. Two P4 notes from QA: column widths go back to 210 and 300 on each change of page (older, O-58), and in the smallest window the sidebar now stops at 217 points (O-59).

### SS-126 · P3 · A keyboard test of Find in Timeline does not wait for the search results

- **Reviewers and original IDs:** No reviewer. GitHub's run on bcfc1a0 found it.
- **Severity:** P3. The Chief confirmed P3 in the final decision.
- **Category:** Testing
- **Origin:** older than the review. The test is from 17 December (3316b8b).
- **Description:** The test types a search, waits 0.15 seconds and then presses the arrow and Return keys. The search runs in the background and can take longer. The app was not at fault.
- **Files and lines:** `Tests/ClipShadowsTests/InterfaceTests.swift`, momentSearchKeyboardCommit.
- **Evidence:**
  - Executed (GitHub, macOS 27.0.1, bcfc1a0): the test failed in three places in the interface pass. About three minutes earlier, the same test had passed in the full Swift pass of the same job.
  - Executed (coordinator, this Mac): without the wait, the test failed in the same three places.
- **Reproduction:** Remove the wait from the test and run it.
- **Expected:** The test acts on finished results.
- **Actual:** It presses the keys too early and reports a fault.
- **Customer impact:** None. The fault is in a test.
- **Root cause:** A fixed wait for work that has no fixed duration.
- **Recommended correction:** Wait for the finished search, with a limit, and check the same results.
- **The fix must not:** accept a wrong result, or wait without a limit.
- **Correction status:** Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (final review, QA and the Chief).
- **Correction commits:** 9c7859a
- **Files changed:** `Tests/ClipShadowsTests/InterfaceTests.swift`, `.github/workflows/checks.yml`.
- **Regression tests:** momentSearchKeyboardCommit itself. It waits up to ten seconds, and starts from three results, so that "1 of 2" can only be the finished search.
- **Verification method:** Run the test several times, also on GitHub's Mac.
- **Fix group:** Edit, Capture and shell
- **Independent verifier:** QA and the Chief
- **Final review:** Traced (QA and the Chief): both read the change. QA calls it a fair correction and not a weaker test. The Chief accepts it. Executed (coordinator, not independent): it passed three times on this Mac.
- **Later run:** Executed (this Mac, complete check of e2528bf): the test passed in the interface pass. On GitHub, the mac job of 9c7859a stopped before that pass (SS-127). In the mac job of da980fc it passed in both passes, by QA's reading of the log.
- **Final decision:** Closed. The Chief read the change, and it still checks the same results. Executed (GitHub, da980fc): the test passed twice. The Chief read that in the log.
- **Final result:** Verified by running (GitHub's run on da980fc, as the Chief ruled), and checked by reading (final review, QA and the Chief).
- **Note:** The same commit lets GitHub build and check the app bundle when a test has failed. GitHub's result is in `16-REGRESSION-REPORT.md`, section 15.

### SS-127 · P3 · StudioKit's tests hung once on GitHub until the time limit

- **Reviewers and original IDs:** No reviewer. GitHub's run on 9c7859a found it. QA examined it.
- **Severity:** P3. The Chief confirmed P3 in the final decision, as QA had rated it. It becomes P2, and blocks, if a sample shows Studio's own code waiting, or if the app itself hangs when it opens a file panel.
- **Category:** Testing
- **Origin:** not known.
- **Description:** In the mac job of 9c7859a, StudioKit's group of tests printed nothing for 28 minutes. Then the job reached its limit of 60 minutes and was stopped.
- **Files and lines:** not known. The group is `Tests/StudioKitTests/`.
- **Evidence:**
  - Executed (GitHub, macOS 27.0.1, 9c7859a): every group that finished had passed. The last visible line is the start of the test fixedInkIsTooFaintOnTheSelection. The test program was still there when the job was stopped.
  - Measured (GitHub's logs of four earlier runs): the same group of 29 tests passed in 57 to 66 seconds.
  - Executed (GitHub, da980fc, the next run): the same 29 tests passed in 61 seconds. newPanelForEachSelection took 2.5 seconds. The hang did not come back, so there is no sample.
  - Executed (this Mac, e2528bf): the same 29 tests passed in 19 seconds.
- **Reproduction:** None. It happened once, and not in the next run.
- **Expected:** The group finishes in about a minute.
- **Actual:** It never finished.
- **Customer impact:** None shown. A cause in the product is not excluded.
- **Root cause:** Unknown. Output arrives in blocks, so the last visible test need not be the one that hung. QA's best guess is newPanelForEachSelection, because file panels depend on another macOS process. That is a guess.
- **Recommended correction:** Read the sample when it happens again. Correct the cause, not the sign.
- **The fix must not:** hide the hang, or skip the group.
- **Correction status:** Open, cause unknown.
- **Correction commits:** None. da980fc only helps to find the cause. It samples a test that is still running after 35 minutes, and gives the job 75 minutes.
- **Files changed:** None for the fault. `.github/workflows/checks.yml` for the sampling.
- **Regression tests:** None.
- **Verification method:** It closes when the cause is found and corrected. After ten passing runs in a row on GitHub, it may be closed as "not reproduced". The run of da980fc is the first.
- **Fix group:** Stream and StudioKit
- **Independent verifier:** Nobody yet.
- **Final review:** Traced (QA): it hung and was not only slow. QA found no evidence of a fault in the app. It does not block a release by itself. QA holds half a point until the cause is known or several runs in a row pass. After the pass on da980fc, QA ruled: P3, test reliability, open, seen once, cause unknown, not reproduced. It does not block approval. It is neither corrected nor verified.
- **Final decision:** Open, cause unknown. It does not block. Traced (the Chief, from the log): nothing points at Studio's own code, but nothing excludes it. One good run does not explain a hang, so nobody may call it corrected. A hang fails the job and cannot pass unseen. If it happens again, read the sample before starting another run. It closes when the cause is found and corrected. After ten passing runs in a row it may be closed as "not reproduced". The Chief takes half a point for it.
- **Final result:** Open, cause unknown.

### SS-128 · P4 · GitHub's watcher for stuck tests can fail a run that passed

- **Reviewers and original IDs:** CISO (SS-CI1). QA found the same fault.
- **Severity:** P4. The Chief lowered it from P3 in the final decision. The CISO had rated it P3 and QA P4.
- **Category:** Testing
- **Origin:** this review. da980fc brought it.
- **Description:** If the step is still running 35 minutes after the tests start, the watcher has already ended. The clean-up then finds nothing to stop, and the step fails although its tests passed.
- **Files and lines:** `.github/workflows/checks.yml`, the step "Verify application and core workflows".
- **Evidence:**
  - Executed (CISO and QA, each apart): the same shell lines with a short wait, in two versions of bash. The step ended with a failure.
- **Reproduction:** Run the lines of da980fc with a wait shorter than the work.
- **Expected:** A step whose tests passed passes.
- **Actual:** It fails.
- **Customer impact:** None. It can only fail a good run, and never pass a bad one.
- **Root cause:** The shell stops at the first command that fails, and stopping a program that has ended counts as a failure.
- **Recommended correction:** Ignore the result of the clean-up.
- **The fix must not:** hide the result of the tests.
- **Correction status:** Verified by running (final decision, the Chief).
- **Correction commits:** a46d52a
- **Files changed:** `.github/workflows/checks.yml`.
- **Regression tests:** None.
- **Verification method:** Run the same lines with a short wait. The result of the tests must decide.
- **Fix group:** Build and packaging
- **Independent verifier:** The Chief. The CISO, by reading
- **Final review:** Traced (CISO): the correction is right. The CISO had run the same logic before in bash 3.2 and 5.3. The coordinator reports a test of the correction too. It has not run on GitHub, whose newest commit is da980fc.
- **Final decision:** Closed. Executed (the Chief): the old and new lines, with the watcher still waiting and already finished, and with passing and failing tests. That is eight combinations. The old lines failed a good run. The new ones passed every good run and failed every bad one. GitHub has not run them yet.
- **Final result:** Verified by running (final decision, the Chief).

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
| P-5 | UX; re-rated P4 by Product and the Chief | ⌘K means Quick Actions in Stream, Mark All as Read in Wire and Crop in a capture preview. Product says not to move Wire's without a customer reason. **Round 2:** still open. Recorded at P4. UX rated it P3, and Product and the Chief rated it P4. The board majority decides. **Round 3:** UX still sees P3, but took no point for it. See section 9. **Final review:** the Chief ruled that it may stay, as P4. |
| P-6 | Product | Decide how much of Wire belongs in a creator's studio. |
| P-7 | Performance | Considered and rejected by the reviewer: changing the Import engine's half-second check, and moving Voice library saves off the main thread. |
| P-8 | Reliability | Force casts in Wire were reviewed. No reachable crash was found. |

## 6. Unverified concerns

Nobody has confirmed these. They must not be counted as defects or as passes.

| ID | Raised by | Item |
|---|---|---|
| U-1 | CTO; ruled on by the Chief | GPL obligations for x264 and x265 need a qualified review. Whether they can ship at all is open. See SS-025. |
| U-2 | CTO | Wire is the only module outside Swift 6 mode and has 13 `@unchecked Sendable` uses. No race was found. **Round 3:** Wire is now built in Swift 6 mode (R3-2). It has 14 such uses. **Round 4:** the Principal Engineer verified R3-2 and justified both exceptions that the change added. 63 Wire tests ran with Thread Sanitizer and reported nothing. |
| U-3 | CTO | No supported range of FFmpeg versions is defined for Stream. |
| U-4 | CTO | The bundled Chromium ages between releases and has no separate update path. |
| U-5 | Principal Engineer | Not all 51 `@unchecked Sendable` types were checked. A Thread Sanitizer run over Stream and Capture tests would settle it. **Round 2:** the Principal Engineer ran the tests of every room with the race detector. It reported nothing. |
| U-6 | Principal Engineer (cross-examination) | macOS may gate behaviour other than control style on the SDK stamp. The effects are not listed. |
| U-7 | CISO | Public pages can list media links to local-network addresses. Import does not filter them, but the user must queue the item. **Round 2:** corrected as R2-1. **Round 3:** verified by the CISO. |
| U-8 | CISO | The engine's unsigned executable memory entitlement may be wider than needed. Test each nested program with JIT alone. |
| U-9 | CISO | Keychain items ask for device-only protection but do not select the data protection keychain, so it may not apply. The CISO later confirmed they are not marked for iCloud sync. |
| U-10 | QA | Typing slowly in a caption or photo duration field may create several undo steps. |
| U-11 | QA | Replacing an installed copy was not exercised. The two signed-update tests did not run. |
| U-12 | Performance; Accessibility for the slider | The effect of SS-011's fix on VoiceOver adjustment, and its full gain in a release build, are not measured. **Round 2:** VoiceOver steps are exact. A release build is still not measured. |
| U-13 | Performance | A mixed-media soak dropped 565 frames. 342 fell in three of 229 cycles, with no upward trend. Load is suspected, not proved. Repeat with nothing else running. **Round 2:** a new soak lost 38 of about 38,000 pictures. Not closed. |
| U-14 | Performance | Capture and Voice take about 0.3 seconds to open. The cause was not profiled. Measure again after SS-011. **Round 2:** Performance measured Capture at 176 ms and Voice at 76 ms on the first visit. **Round 3:** Performance found that the Voice figure applies only when Voice is set to Dark. |
| U-15 | Accessibility, Support | Whether plain timeline keys (Space, I, O, J, K, L, N, Delete, arrows) and ⌥← and ⌥→ are taken while someone types. If so, it is worse than SS-008. Test in the running editor. **Round 2:** settled by the Principal Engineer and Accessibility. The text field gets the keys. |
| U-16 | Accessibility | Timeline clips do not take keyboard focus. Moments search and Mark Clip Range are working alternatives. |
| U-17 | Reliability | Voice does not check free space before or during recording. Write errors stop the take and are shown. |
| U-18 | Reliability | Voice can report "Saved take" even if the index save failed. Which message people see was not checked. **Round 2:** Reliability found that a failed save stays visible after a take. |
| U-19 | Reliability | Two running copies could overwrite each other's Voice index. No change check was found. **Round 2:** confirmed. Now SS-077. The correction is verified. |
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

## 8. Corrections without a defect number

These answer a deduction, a concern or an engineer's own finding. They are not in the totals. Details are in `15-CORRECTION-LOG.md`.

| ID | From | Item | Commit | Result: R2 at e4dfff0, R3 at 0ac90d2 |
|---|---|---|---|---|
| R2-1 | Security concern U-7 | A public page can add links to this Mac or the local network in Import | 73d6436 | Verified by running (CISO). Local links in eight disguised forms were refused in the real hidden browser. |
| R2-2 | Found by the Import engineer | A failed Import backup leaves a partial file that looks real | f1d862d | Verified by running (QA and Reliability). A simulated full disk, refused writes and ten forced stops left nothing under the chosen name. |
| R2-3 | CTO deduction | Wire opens and changes a library from a newer version | fad97b3 | Verified by running (CTO). The library stayed byte for byte the same. The CTO did not look at the "Update Shadow Studio" page. UX saw it. |
| R2-4 | Support deduction | A Wire backup with no library does not say so | fad97b3 | Verified by running (Support). Two Terminal commands still leave an empty folder (O-50). |
| R3-1 | CTO deduction | Wire's local API does not say which Studio build answered | 3c8a03a | Verified by running (Round 4, CTO). The version and the build come from the app's own information file. |
| R3-2 | CTO deduction; U-2 | Wire is outside Swift 6 mode | 92ede41 | Verified by running (Round 4, Principal Engineer). 63 Wire tests with Thread Sanitizer, and nothing reported. |
| R3-3 | CTO deduction | The documents do not say where the release steps are | 17207f9 | Verified (Round 4, CTO), by reading. A test holds the pointer in place. |
| R3-4 | CTO and CISO deductions; O-8 | The separate release tool does not check what it signs | b104c6d, in the release tool's own repository | Outside this repository. Verified by running (Round 4, CTO), with stand-ins for Apple's services. The step order was read. It is not on that tool's main branch and has no remote copy. |

**Known limits of R2-2.** On a drive without hard links, Import checks that the chosen name is free and then renames the copy. A file created in that very short gap would be replaced (traced, `Engine/videoshadows/storage.py`). If the engine is killed during the copy, a hidden `.partial` file as large as the library can remain. Nothing removes it. Reliability confirmed this by running it.

## 9. Open small items

None of these is in the totals, except where a row names a numbered defect. O-52 to O-74 come from Round 4 and the checks after it. "No Round 2 record addresses it" means that no engineer's record mentions it.

| ID | From | Open item | Why it is open |
|---|---|---|---|
| O-1 | SS-025; CTO, CISO, Product | The x264, x265 and FFmpeg licence decision. | A qualified person must decide. It blocks giving the app to anyone else. **Round 3:** open. It holds back 3 points from the CTO and 2 from Product. **Round 4:** open. The CTO holds 3 points for it and Product 2. **Final review:** the Chief ruled that SS-025 is both a confirmed open P2 and an owner's decision. |
| O-2 | UX-S6 (second part); P-5 | Command-K has three meanings: Quick Actions in Stream, Mark All as Read in Wire and Crop in a capture preview. | Recorded at P4. UX rated it P3, and Product and the Chief rated it P4. The board majority decides. Nobody changed it. The inspector part is SS-047. **Round 3:** unchanged. UX still sees P3, but took no point for it. |
| O-3 | Import record | The save panel for a backup offers Replace, and Import then refuses it with "Choose a new backup filename." | The Round 2 change to backups did not touch this. |
| O-4 | Reliability, 0.5 points | The original of a recovered Voice take stays on disk and cannot be removed in the app. | The engineer proposes "Move Original to Trash…", offered after the copy has been played to the end. The owner decides. **Round 3:** unchanged. Reliability keeps the half point. **Round 4:** unchanged. The owner decides. |
| O-5 | Reliability, 0.5 points | Voice keeps one previous version of its index, and a small edit uses it up. | No Round 2 record addresses it. **Round 3:** unchanged. Reliability keeps the half point. **Round 4:** unchanged. Reliability keeps the half point. |
| O-6 | Reliability, 0.5 points; SS-032 | The kept copy of unreadable Stream scenes and profiles has no way back in the app. | The Guide now explains how to save it for support. There is still no button. **Round 3:** unchanged. Reliability keeps the half point. **Round 4:** unchanged. Reliability keeps the half point. |
| O-7 | SS-062 | The engine keeps its Linux data folder and Windows branches. | Kept by design. They are used if the engine runs there. |
| O-8 | CTO, 2 points | The separate release tool does not run the bundle check. It falls back to the retired project's environment and has no remote copy. | Outside this repository. The build record lists nine changes it needs. None was made. **Round 3:** changed in b104c6d (R3-4). The tool now runs the check after signing, export and unpacking, and no longer falls back. A rehearsal with a test signature passed, by the engineer's record. It still has no remote copy. **Round 4:** the CTO verified R3-4. The tool still has no remote copy, for which the CTO holds 1 point. |
| O-9 | CTO; SS-024 | No app has been signed with a real identity by the new script. | It needs the owner's release step. **Round 3:** still true. The rehearsal used a test signature. **Round 4:** still true. |
| O-10 | CTO; SS-035 | The new CI steps have not run on GitHub. | They run only after a push, which needs the owner's go-ahead. **Round 3:** still true. The CTO keeps 1 point. **After Round 3:** on 22 December the owner approved pushing the review branch after the local checks pass ("Push after checks"). The approval does not cover the main branch, a tag, a release or a pull request. The branch is on GitHub, and the checks ran twice. Both runs failed (SS-098, SS-099). At 22352c6 the script step and the engine step passed. "Verify application and core workflows" and the bundle step after it have never passed there. **After Round 4:** eight more runs ended, and none passed: four failed and four were cancelled by the next push. In the run of bcfc1a0, the rooms job passed and the mac job failed on one test (SS-126). In the run of 9c7859a, the rooms job passed and the mac job reached its time limit (SS-127). **The run of da980fc passed in every step of both jobs**, the first that did. See `16-REGRESSION-REPORT.md`, section 15.1. The CTO has not scored since. |
| O-11 | CTO | `Info.plist` still says build 24, which is already used. | A release step. The number must go up first. **Round 3:** still 24. By the engineer's record, the release tool now refuses any number that is not higher. **Round 4:** the CTO confirmed that the tool refuses 23 and 24. The number is still 24. |
| O-12 | SS-084 | A test build still names 7 source or framework paths. Build 24, already released, holds the builder's folders. | The check prints a note for a test build and fails any other. No new release build was made. **Round 3:** the build engineer made a release build from 17207f9 and reports no private path in it. **Round 4:** closed for new builds. The CTO verified the release program (SS-084). Build 24 keeps the fault. |
| O-13 | QA, 1 point; SS-071 | Edit's behaviour on a real full disk is not shown. | The two tests were not run. The Round 3 rules do not allow small disk images. **Round 3:** still not run. QA keeps the point. **Round 4:** still not run. QA keeps the point. |
| O-14 | CTO, 1 point | The engine carries FFmpeg with GPL encoders only to read audio for transcription. | Depends on the licence decision. **Round 3:** open. It is one of the 3 points in O-1. **Round 4:** open, with O-1. |
| O-15 | CTO, 1 point | Studio, Wire and the engine report three unrelated versions. | No Round 2 record addresses it. **Round 3:** the API now also gives the Studio version and build (R3-1). **Round 4:** the CTO verified it. |
| O-16 | CTO, 1 point; U-2 | Wire is outside Swift 6 mode. | No Round 2 record addresses it. The race detector reported nothing. **Round 3:** done in 92ede41 (R3-2). **Round 4:** closed. The Principal Engineer verified it. |
| O-17 | CTO, 1 point | No page describes the full release path, including notarization. | No Round 2 record addresses it. **Round 3:** the README now names the release project (R3-3). **Round 4:** closed. The CTO verified it. |
| O-18 | Performance, 1 point | Stream's first visit takes 271 ms, about 50 ms slower than before. | Cause unknown. No Round 2 record addresses it. **Round 3:** closed. Performance withdrew the point. There is no slowdown at the default setting. With Voice on Dark, Stream is about 40 ms slower and Voice about 215 ms faster. |
| O-19 | Performance, 1 point | Returning to Capture takes 168 ms, above the suggested 150 ms. | No Round 2 record addresses it. **Round 3:** not measured again. Performance keeps the point. The engineer's records show 105 to 109 ms. **Round 4:** not timed again under the same conditions. Performance keeps the point. |
| O-20 | Performance, 1 point | A slow microphone clock still causes short dropouts: 9 silent blocks in a simulated hour at 50 parts per million, and 36 at 200. | Older than the SS-005 correction. No Round 2 record addresses it. **Round 3:** unchanged. Performance keeps the point. **Round 4:** unchanged. Performance keeps the point. **Final review:** the Chief rates it P4. It is in the Guide's known issues since e2528bf. |
| O-21 | Performance, 1 point; U-13 | A soak lost 38 of about 38,000 pictures (0.1%). | No quiet run was possible. **Round 3:** no soak was possible on the busy Mac. Performance keeps the point. **Round 4:** unchanged. Performance keeps the point. |
| O-22 | Performance, 1 point | The test app is still about 600 MB installed. | A judgement on size. No other unused large file is known. **Round 3:** 609,796 KB. Performance keeps the point. **Round 4:** unchanged. Performance keeps the point. |
| O-23 | Product, 2 points; Support, 2 points | Import and Stream need FFmpeg installed separately. Voice generation needs uv and Terminal. | Documented in the Guide. The setup itself is unchanged. **Round 3:** unchanged. Product and Support each keep 2 points. **Round 4:** unchanged. Product and Support each keep 2 points. |
| O-24 | R2-1 | Import does not catch a public name or a redirect that leads to a private address. | Names are not looked up. The engineer lists it as a limit. **Round 3:** the CISO confirmed it and rates it P4. Preview images are not checked either. |
| O-25 | SS-077 | Two Voice saves at the same instant can still collide. | There is no lock between the check and the write. **Round 3:** Reliability saw it once in 60 pairs at 0 ms and at 2 ms apart, and never at 5 ms or more. The losing copy keeps its edit. |
| O-26 | CISO and Product; SS-039 | Whether GitHub accepts private security reports for this project is unknown. | It needs a check on GitHub. The policy gives an alternative. **Round 3:** answered. Private reporting is switched off. SS-039 was reopened. Only the owner can turn it on. **Round 4:** the security page now gives a route that works either way (SS-039). Turning on private reporting is optional. |
| O-27 | QA, P4 | Feed dates with zone names such as CET or BST stay undated. A subtitle cue with an empty line inside it is refused. The opt-in crash test rejects a hidden file that the app removes later. | No points were taken. Nobody changed them. |
| O-28 | CISO, P4 | The app-wide report keeps an unquoted name if every word in it is on the list of ordinary words. | No points were taken. Nobody changed it. |
| O-29 | Reliability, not defects | Media held only by Undo in a second open copy, or by a project file renamed by hand, can be offered for the Trash. | It can be put back. |
| O-30 | UX, enhancements | Wire says "Theme" where other rooms say "Appearance" (P-3). Import still invites a download while its library is unavailable. The app-wide support report has no preview. | No points were taken. **Final review:** the Guide and the save panel now tell the person to read the app-wide report before sharing it (e2528bf). |
| O-31 | CISO, suggestion | Make the probe fail if the app's own log mentions Contacts. | The CISO found that the Contacts request comes from the test runner, not the app. The guard was not added. **Round 3:** the CISO found no Contacts request from the app in the Mac's log. |
| O-32 | Principal Engineer, P4 | A backup with an unfinished `-journal` file beside it is refused, with advice to copy it. The copy is refused too. | Nobody changed it. |
| O-33 | Principal Engineer and QA, P4 | When Import cannot write a backup, the message shows raw system text and the name of a hidden file. | Corrected with SS-090 (eeed9f0). Support found the new messages good, and the Principal Engineer found them plain (Round 4). |
| O-34 | Principal Engineer, P4 | With two copies open and one recording missing, Voice can ask which version to keep although nobody edited anything. | Nothing is lost. Nobody changed it. |
| O-35 | Principal Engineer, P4 | If the other copy's `library.json` is deleted during a conflict, both buttons fail until the next edit. | That edit then saves normally. Nobody changed it. |
| O-36 | Principal Engineer, P4 | A secret inside the path of an address, such as a stream key, stays in Import's activity messages. | It was so before. Support reports keep only the host. |
| O-37 | QA, P4 | Hiding an address is slow after a very long run of backslashes: 3 seconds for 64,000. | Corrected with SS-023 (1ffc02b) and SS-116. Closed. |
| O-38 | QA, P4 | A direct link to `Harbor.mp4` is saved as `harbor.mp4.mp4`. | Closed. It is SS-119 now, corrected in 7ba4603 and verified after Round 4. |
| O-39 | QA, P4 | After a missing empty line, a subtitle time without decimals still becomes caption text. | Nobody changed it. |
| O-40 | CISO, P4 | The removal steps do not mention the downloader's own cache folder. | The CISO found nothing private written there. |
| O-41 | CISO, limit | The bundle check does not look inside gzip or UTF-16 data for private paths. | The CISO's own search did, and found none. |
| O-42 | CISO and Support, limit; SS-023 | Import's report can still keep an address in unusual shapes, such as a digit joined to a scheme that is not for the web. Text that is not a full address is also kept. | 4,722 of 205,095 hostile lines leaked in two such shapes. The CISO does not expect them in practice. **Round 4:** 60 of 205,095 lines leak now, all with a digit joined to `rtmp://`. Support saw that raw text with an unescaped space, or in the form `//name:password@site`, keeps parts too. No reviewer found a way for these to reach the report. |
| O-43 | UX, P4 | Counts in the Wire and Voice sidebars are faint, at 2.2 to 2.4:1 in an inactive window. | The Mac draws them. |
| O-44 | UX, P4 | On Wire's "Update Shadow Studio" page, the explanation sits below the Quit button. | Nobody changed it. **Round 4:** closed. UX saw that the explanation now sits above the button. |
| O-45 | UX, P4 | After the explanation in Voice's conflict banner is closed, the two choices stay without a visible reason. | Nobody changed it. |
| O-46 | Performance, not a defect | One 30-minute limit still counts sleep: erasing removed items or replacing the library in Import. | It needs about half an hour asleep during one of those jobs. |
| O-47 | Accessibility, limit | The contrast scan knows only system greys. It missed 10 of 13 other faint colours. | No words use such a colour below 4.5:1 today. |
| O-48 | Accessibility, limit | White detail text on a selected sidebar row reads 3.57:1 in light and 3.96:1 in dark. | The system's own titles read the same there. It was not counted. **After Round 3:** the test for it is SS-115. |
| O-49 | Product, no points; SS-061 | If the library folder becomes unreadable while the project browser is open, Move to Trash shows only the system's sentence and OK. | Found by reading. Nobody changed it. |
| O-50 | Support, P4; R2-4 | With no library, Wire's research and retention commands leave an empty folder. The retention command also prints raw system lines. | Nobody changed it. |
| O-51 | UX and the shell engineer | Test pictures of Voice and Import in dark mode show white cards. | A fault in how the test draws, not in the product. UX saw Voice's column drawn correctly in a real window. The engineer saw Import's for a Discover result only. |
| O-52 | CTO, QA and an isolation checker, P4 | The scan of the test files misses unusual forms: direct `CFPreferences`, Keychain or Preferences-path calls, `UserDefaults.init`, a name on the next line, `@AppStorage`, an `EditorStore` without its own export settings, `AppDelegate.makeModel(testing: false)`, `KeychainStore.stores` with the shipped name, and a settings name held in a variable. | No existing test does harm this way. |
| O-53 | CTO, P4 | `AGENTS.md` does not say that macOS keeps settings and saved keys for each account, whatever the home folder is. | That misunderstanding caused SS-085. One sentence would help the next contributor. |
| O-54 | CTO, P4 | The release tool accepts build "24.0" after 24. | Outside this repository. |
| O-55 | CISO, P4 (SEC5-S2) | A support report still shows a name and password when the colon after `https` is written as `\u003a`, or when the address starts with `//`. | Older than SS-116. The CISO knows of no Import message that writes this. It concerns Import's own report, which the person sees before saving it. The Guide's known issues name it since e2528bf. |
| O-56 | CISO and QA, P4 | A character that reverses the text direction stays in the name of a downloaded file, so the name can read backwards in Finder. | The real ending is always the media's own. |
| O-57 | QA, P4; SS-115 | The companion test fixedInkIsTooFaintOnTheSelection can fail with some light accent colours. | It is a test only. The default blue passes. |
| O-58 | QA, P4; SS-125 | Import's column widths go back to 210 and 300 on each change of page. | Older than the corrections. |
| O-59 | QA, P4; SS-125 | In the smallest window, Import's sidebar now stops at 217 points, also with the inspector hidden. Long names are cut sooner. | QA calls it acceptable. It is the price of be9f63b. |
| O-60 | QA, P4; SS-121 | After a crash with a paused queue, the item waits, but the message says to choose Retry. | The text leaves this case out. |
| O-61 | QA, P4 | On GitHub's Mac with macOS 27.0.1, Import's Inspector button is in the toolbar's overflow menu even at 1410 points. The display there is low. | The View menu and the shortcut still work. |
| O-62 | CISO | The owner should confirm that GitHub hosts the `xcode-27` runner. On a private Mac, pull requests from strangers would run code there. Someone should also compare the pinned commit of `setup-uv` with its version label. | Neither could be checked here. |
| O-63 | QA and Reliability, limits; SS-093 | If the engine is killed while a server sends almost nothing, the item can stay marked as downloading. On a nearly stalled link, a pause stops the background queue late. | The pause is checked after each 128 KB. At about 640 bytes a second it had not stopped after 30 seconds. |
| O-64 | Reliability, limit; SS-085 | A killed test process can leave a settings file with a test name. 539 such files were left in the Preferences folder at Round 4. | They hold no app settings. The next run does not remove them. |
| O-65 | Principal Engineer, small point | One feed element with 330,000 ordinary attributes takes about 24 seconds. | The time is in the Mac's own reader. The older parser was as slow. |
| O-66 | Principal Engineer, small point | The Voice setup script, run by hand inside a test copy without a folder name, installs into the shipped app's folder. | The app always names the folder. |
| O-67 | Principal Engineer, small point; SS-104 | Two probe runs at the same time share one settings file. | The review runs one at a time. |
| O-68 | Principal Engineer, small point | The test helper and the debug probe read a private field of the Mac's settings class. | No shipped code uses it. If the field disappears, the clean-up is skipped. |
| O-69 | UX, P4 | While the queue is paused, "Start due items automatically" stays ticked with no note beside it. Stop also pauses the queue when only one Quick Download runs. | The status bar and the help text say so. |
| O-70 | Product, suggestion | The release notes do not say that a paused queue now stays paused, or that Stop Everything pauses it. | A text for the next release. |
| O-71 | CISO, Performance and the engineer, limit; SS-116 | Two unusual shapes in one very long line still take seconds in a report. | The app cuts its lines at about 4,000 characters. A full report of the worst line took 0.8 s. |
| O-72 | QA, P4; SS-123 | The script that explains crashes waits for a report, but no test covers the waiting. A report that starts very late is missed. | GitHub waits 15 seconds first. |
| O-73 | Isolation checker, notes; SS-100 | A copy whose identifier ends in `.ingest` would share the shipped app's name for server addresses. A program started through a link to its inner file counts as a test copy. | No build uses such a name, and no guide describes such a start. |
| O-74 | Engineer, test only | testFreeSpaceIsReadFreshForTheSameFolderURL failed once and then passed three times. It compares the free space of the whole disk. | The likely cause is another program that freed space. That is not proven. |
| O-75 | QA, P4; SS-114 | Someone could raise the design version in `scripts/bundle.py` and in the tests together. This Mac would pass, and Import's small window could stop the app on macOS 27.0.1. | A comment beside `STAMP` now warns. Only a Mac with 27.0.1 shows the fault. **Closed** by QA in the final review. |
| O-76 | Support (CX5-S1) | The first version of the Guide's known issues did not tell the two support reports apart clearly enough. | Closed. Corrected in e2528bf. Support checked it by reading. No record in the board's files gives a severity. |
| O-77 | Support (CX5-S2) | The save panel of the app-wide report, and Import's settings, promised more than the reports remove. | Closed. Corrected in e2528bf. Both now say "it recognizes" and ask the person to read the report. Support checked it by reading. No record in the board's files gives a severity. |
| O-78 | CISO, P4 | After saving, Import says "Addresses are shortened to the site name". That is a little stronger than the Guide. | The same message tells the person to read the report first. |

## 26 December 2026 UTC · Open findings through `16fc468f`

**SS25-03 remains open.** The historical Mac worker received signal 11 in CoreMedia during `copyNextSampleBuffer` through `SampleReads.next`. The last announced test, `queuedWaveformScanCancelsPromptlyWhileSlotsAreFull`, does not identify which task owned the reader. The separate SS-127 timeout retains its own history.

**SS-025 remains open.** Technical inspection of an earlier local test bundle found 48 Mutagen modules and 26 outstanding review items. Qualified review of the intended distribution and its actual contents is missing. See [record 16](16-REGRESSION-REPORT.md).

| Findings | Engineering work and remaining checks |
| --- | --- |
| SS26-01–03, 09, 11–12 | Test preferences use a private directory. Helper, license index, cache and runtime path checks changed. Rebuild and inspect the exact candidate. |
| SS26-04–08, 37–39, 47, 49 | `bf867b9`, `c49a531` and `f18bb1e` address reader cancellation, waveform ownership and edits after audio replacement. Check native teardown, cancellation and restart independently. |
| SS26-10, QA26-21–22 | `b1ed9e7` expands receiver observation. `4d5db9a` keeps descriptors until both workers retire. A reset alone cannot establish four-fault continuity. |
| SS26-20–36, 40–42 | Draft safety, installer verification, staging, rollback and publication changed. Recheck late writes, partial moves, competing copies, sidecars and disk pressure. |
| SS26-43–46, 48 | Site inspection suppresses automatic media downloads. Import distinguishes a missing helper from preview. Installer messages exclude private links and stale attempts. The earlier navigation timeout remains unexplained. |
| SS26-50–54 | `13eac3b` binds recovered outputs to the saved request and adjusts retry accounting. `44b75ca` keeps a durable pause through admission. `e073be5` and `16fc468f` check writable schemas and prevent withdrawn selections from taking over later restores. Recheck crash and replacement schedules independently. |

The separate campaign package records reproductions and remaining checks in `registers/FINDINGS.md`. No local amendment has independent candidate closure.

### Follow-up through `2d591d4d` · December 26 UTC

- SS26-50–52 remain open. An independent retest passed seven original cases after `5ca46646`. A second session changed the receipt or media during a database writer wait. Both changes produced incorrect completions. A custom database constraint could also prevent the next insert. The follow-up rechecks file versions before committing the recovered result and rejects incompatible write constraints. Retest all three cases with a separate writer.
- SS26-55 and SS26-56 concern failed test preparation and cancellation of the reader test itself. The four-worker prerequisite failed before the queued cancellation check. A separate timeout interrupted a held reader. The harness in `57297921` releases the waiting consumer on cancellation and records worker state on admission failure. The hosted crash remains open.

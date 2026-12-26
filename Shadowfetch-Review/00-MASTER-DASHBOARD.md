# Shadow Studio · 25 December 2026 · master dashboard

**VERIFICATION INCOMPLETE** · Phase 8, final tribunal. Two rounds by eleven AI reviewers, targeted follow-up checks and local corrections. External release remains on hold.

| Check | Baseline | Candidate |
|---|---|---|
| Source | `6d3c8c9` | `caae47c` |
| Weighted | 75.30 | 88.80 |
| Chair | 51 | 80 |
| Primary Mac tests | 1,191 listed, 1,141 passed, 49 skipped, 1 failed | 1,199 listed, 1,150 passed, 49 skipped, 0 failed |
| Packaged verifier | Missing wave | Browser, speech and silence passed |
| Additional suites | See record 16 | 199 engine and 82 script tests passed |

**15 newly confirmed** (P0 0, P1 3, P2 7, P3 5). Corrections implemented for 15. Independent verification supports 14 completed corrections within the scope in [record 13](13-DEFECT-REGISTER.md). One additional implementation change passed locally while the associated hosted crash remains open. Reader lifetime and the hosted crash count once. New open P0 0, P1 1 (SS25-03), P2 0, P3 0. No P4 proposal counted as a defect.

Carry forward SS-025 P2 for intended distribution. A clean ad hoc binary-name scan is supporting evidence only. The previous board also retained five P3 dispositions covering SS-127, SS-125, SS-114, SS-113 and SS-062, including the last by design. See [record 19](19-REMAINING-IMPROVEMENTS.md). Historical counts stay separate from new findings.

**Blocked or unverified** — No candidate hosted Mac rerun, complete real-model transcription, actual external receiver or physical input endurance trial, VoiceOver session, minimum OS upgrade, or intended signed package and distribution clearance for SS-025.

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


All ten domain scores must reach 95, the weighted score and chair must each reach 97, and every mandatory safety and test gate must pass. The current domain minimum is 83. All ten scores are below 95. The weighted score misses by 8.20. The chair has independent veto power. No averaging or historical release can waive outstanding checks.

See [test coverage](14-TEST-MATRIX.md), [executions and omissions](16-REGRESSION-REPORT.md), [remaining checks](19-REMAINING-IMPROVEMENTS.md), [final decision](20-FINAL-RELEASE-DECISION.md) and [continuity](21-SESSION-CONTINUITY.md).

---

## Earlier board record

# Shadow Studio · Review Board dashboard

Updated on 23 December 2026, for `review/ss-shell` at a46d52a. The numbers come from `13-DEFECT-REGISTER.md`, `16-REGRESSION-REPORT.md` and the reviewers' reports `02` to `12`, and the Chief's decision, `20`. Nothing here is a result until it cites evidence.

| | |
|---|---|
| Phase | The Chief's decision is final |
| Round | 4 was the last full round. The CISO, QA and Performance checked again after it. QA and the Chief did a final review. The CISO, QA and Support then checked the last changes |
| Baseline | 7e8ded5 |
| Commit checked in Round 4 | 0ac90d2 |
| Last complete local check | e2528bf. Every step passed |
| Product version | e2528bf. After it, da980fc and a46d52a change only the GitHub workflow |
| GitHub's checks | bcfc1a0: rooms passed, and mac failed on one test (SS-126). 9c7859a: rooms passed, and mac reached its time limit while a test hung (SS-127). da980fc: **both jobs passed in every step**. a46d52a is not on GitHub yet |
| Open P0, P1 and P2 | One P2: SS-025. It is both a confirmed open P2 and an owner's decision. No other fault above P3 is known |
| Open P3 | SS-127 (a test hung once on GitHub, cause unknown), SS-125 (one path), SS-114 (macOS 27's design, which the app does not use) and SS-113 (housekeeping). SS-062 stays by design. The Chief ruled that all five may stay, with conditions. SS-127 stays open |
| Weighted score so far | 97.78 (97.775). The Chief's own score is 97.0. The gate asks for 97, so there is no margin |
| Gate | One row still fails: no open P2 (SS-025). The app may not be given to anyone but the owner |
| Verdict | **CONDITIONALLY APPROVED**, for the owner's own use on the owner's own Mac. Not approved for giving the app to anyone else. See `20-FINAL-RELEASE-DECISION.md` |

## Defects

The register holds 127 defects in 128 entries. SS-023 and SS-088 are one fault with two numbers, and it counts once. No defect is rated P0.

| State | P1 | P2 | P3 | P4 | Total |
|---|---:|---:|---:|---:|---:|
| Verified by running (14 of them with a part checked by reading) | 5 | 32 | 72 | 11 | 120 |
| Checked by reading only (SS-071) | 0 | 0 | 1 | 0 | 1 |
| Open, cause unknown (SS-127) | 0 | 0 | 1 | 0 | 1 |
| Verified for the app's present design only (SS-114) | 0 | 0 | 1 | 0 | 1 |
| Verified in part, one path open (SS-125) | 0 | 0 | 1 | 0 | 1 |
| Reopened: housekeeping of the review (SS-113) | 0 | 0 | 1 | 0 | 1 |
| Open: a confirmed P2 and an owner's decision (SS-025) | 0 | 1 | 0 | 0 | 1 |
| Partly done, by design (SS-062) | 0 | 0 | 1 | 0 | 1 |
| **Total** | **5** | **33** | **78** | **11** | **127** |

- **Verified:** 120 defects are verified by running the code, a test or a check, or by measuring. For SS-098, SS-123 and SS-126, GitHub ran the check and the Chief read the log.
- The Chief confirmed the severities of SS-005, SS-085 and SS-098 to SS-127. She lowered SS-128 from P3 to P4.
- Round 4 confirmed SS-107, SS-110, SS-111 and SS-112.

## Tests in the last complete check (e2528bf)

| Tests | Passed | Failed | Skipped |
|---|---:|---:|---:|
| Import engine (Python) | 197 | 0 | 0 |
| Scripts (Python), with and without GitHub's variable | 74 | 0 | 0 |
| Swift, without the two bitrate tests | 1,120 | 0 | 49 |
| The two bitrate tests, alone | 2 | 0 | 0 |
| Interface, at design version 15.0 | 104 | 0 | 4 |

- A skipped test is not a pass.
- The interface tests run some of the Swift tests a second time, so the rows must not be added.
- The release-mode build, the encoder, timeline, soak, quit and handoff checks, the packaged probe, the packaged engine and the release package passed too.
- The owner's settings, launch jobs and library folders did not change.

## Scores

The scores are out of 100. `17-BEFORE-AFTER-SCORES.md` explains them.

| Reviewer | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Final so far |
|---|---:|---:|---:|---:|---:|---|
| CTO | 10 | 63 | 85 | 91 | 95 | 95 |
| Principal Engineer | 15 | 89 | 96 | 99 | 99 | 99 |
| CISO | 15 | 76 | 92 | 97 | 99 | 99 |
| QA | 15 | 76 | 98 | 98 | 97 | 97.5 |
| UX | 10 | 76 | 94 | 97 | 99 | 99 |
| Performance | 10 | 76 | 93 | 96 | 94 | 96 |
| Reliability | 10 | 79 | 96 | 98 | 98.5 | 98.5 |
| Accessibility | 5 | 78 | 96 | 99 | 99 | 99 |
| Product | 5 | 70 | 93 | 94 | 95 | 95 |
| Support | 5 | 78 | 91 | 95 | 97 | 98 |
| **Weighted score** | **100** | **76.85** | **93.70** | **96.70** | **97.45** | **97.78** |
| Chief (scored separately) | None | 63 | Not scored | Not scored | Not scored | 97.0 |

## What remains

1. The owner keeps to the Chief's conditions for the owner's own use: keep a copy of the installed app, its libraries and its settings before replacing it; do not open leftover test copies; make a test recording before an important one; and stop and report if the app hangs or loses anything.
2. The owner decides on the x264, x265 and FFmpeg licences, with a qualified person (SS-025, an open P2). Until then, the app must not be given to anyone else.
3. The owner decides on merging this branch into main, and on private vulnerability reports (SS-039).
4. Someone finds out why StudioKit's tests hung once on GitHub (SS-127), or ten runs in a row pass.
5. `19-REMAINING-IMPROVEMENTS.md` lists everything that stays open, with the Chief's rulings and conditions.

## 26 December 2026 UTC · Engineering checkpoint through `16fc468f`

**VERIFICATION INCOMPLETE • PRODUCTION PAUSED**

`review/board97-ss` continues `5f2e0641` (reviewed source `caae47c0`). The 22 numbered records preserve both December 25 passes. The next Board v1.0 pass is 3. The last written Crucible report is R31 (`1f12e4b`), but commit `ac2999f` explicitly used R32 on December 25 at 06:17:45 EST. The next Crucible round is R33. No R32 certification report was found.

The historical 14/15 corrections and 1,150 passes with 49 skips belong to the prior scope. SS25-03 counts once. Independent rechecks on a frozen candidate stand at 0/15. No candidate is frozen. All eleven roles are pending, with 0/3 consecutive clean runs and 0/8 hours of qualifying endurance.

See [defects](13-DEFECT-REGISTER.md), [test evidence](16-REGRESSION-REPORT.md) and the [release decision](20-FINAL-RELEASE-DECISION.md). The separate campaign package indexes the earlier records in `registers/history/` under `HISTORY.md`, `CORRECTIONS.md` and `SKIPS.md`.

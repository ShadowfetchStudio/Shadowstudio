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
